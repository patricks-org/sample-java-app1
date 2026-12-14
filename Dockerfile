# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
#
# Multi-stage build: compile + test in a JDK stage, ship only a JRE-level distroless runtime.
# Every base is pinned by multi-arch index digest; the tag is a comment for humans/Renovate.
# Build JDK and runtime JDK are the same build: Temurin 21.0.13.1+2 (matches mise.toml).
# Multi-arch without emulation: the build stage always runs on the builder's native platform
# (bytecode is platform-neutral); the runtime stage has no RUN, so arm64/amd64 just COPY.

############################
# build: compile, run tests, split the Boot jar into layers
############################
FROM --platform=$BUILDPLATFORM eclipse-temurin:21.0.13.1_2-jdk-noble@sha256:43151467884a80872f6b3683c08969a8d07188ce3d0c357da52bb7e931c350c1 AS build

# Maven comes in as a checksum-verified tarball rather than via ./mvnw: mvnw silently swaps
# the pinned .zip for .tar.gz when `unzip` is absent (as in this image), so its single
# distributionSha256Sum can't match on both macOS and Linux. Version must equal the wrapper's.
ARG MAVEN_VERSION=3.9.16
ADD --checksum=sha256:80ffca22aed9e8b9713a232f3394fd81d7f20322df75efdb2b047dbd3e3a23bb \
    https://repo.maven.apache.org/maven2/org/apache/maven/apache-maven/${MAVEN_VERSION}/apache-maven-${MAVEN_VERSION}-bin.tar.gz /tmp/maven.tar.gz
RUN mkdir /opt/maven && tar -xzf /tmp/maven.tar.gz -C /opt/maven --strip-components=1 && rm /tmp/maven.tar.gz
ENV PATH=/opt/maven/bin:$PATH

WORKDIR /src
# Fail fast if this image's Maven drifts from the one developers get via ./mvnw.
COPY .mvn/wrapper/maven-wrapper.properties .mvn/wrapper/
RUN grep -q "apache-maven-${MAVEN_VERSION}-bin" .mvn/wrapper/maven-wrapper.properties \
 || { echo "MAVEN_VERSION ${MAVEN_VERSION} != .mvn/wrapper/maven-wrapper.properties" >&2; exit 1; }

# pom first: dependency resolution is cached until it changes. Dependencies land in a real
# image layer, not a BuildKit cache mount: CI layer caches (cache-to type=gha) export layers but
# never cache mounts, so a mount would start empty on every fresh runner.
COPY pom.xml ./
RUN mvn -B -ntp dependency:resolve dependency:resolve-plugins

COPY src/ src/
# Tests run here by default: a red test fails the image build, so a plain `docker build`
# never yields an image for untested code. The golden path runs the tests in its own job
# (reports, fast feedback) and gates this build on it, so CI passes SKIP_TESTS=true.
ARG SKIP_TESTS=false
RUN mvn -B -ntp verify -DskipTests="${SKIP_TESTS}" \
 && java -Djarmode=tools -jar target/app.jar extract --layers --destination /layers

############################
# runtime: no shell, no package manager, non-root
############################
FROM gcr.io/distroless/java21-debian13:nonroot@sha256:249e69f52732caa6fe4d316fbad209a624ca9652f9c3f61a0dfc91105bdee0e3

# Links the GHCR package to its repo (permissions + UI). revision/created come from CI build args.
LABEL org.opencontainers.image.source="https://github.com/patricks-org/sample-java-app1" \
      org.opencontainers.image.title="sample-java-app1" \
      org.opencontainers.image.licenses="Apache-2.0"

# The :nonroot base already sets USER 65532, so WORKDIR would create /app owned by 65532 and
# the app could delete/replace its own (root-owned) jars. Assemble as root; drop privileges last.
USER 0:0
WORKDIR /app
# Least-volatile layer first: a code change re-pushes only the last (small) layer.
# No --chown: app files stay root-owned and world-readable, so the process (UID 65532) can
# read its code but not modify it.
COPY --from=build /layers/dependencies/ ./
COPY --from=build /layers/spring-boot-loader/ ./
COPY --from=build /layers/snapshot-dependencies/ ./
COPY --from=build /layers/application/ ./

# Numeric UID so Kubernetes runAsNonRoot can verify it (a username like "nonroot" can't be checked).
USER 65532:65532
EXPOSE 8080
# Exec form: java is PID 1 and receives SIGTERM directly -> graceful shutdown.
ENTRYPOINT ["java", "-XX:MaxRAMPercentage=75", "-jar", "app.jar"]
