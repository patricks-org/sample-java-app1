# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
#
# Built on the platform's base images (pipeline-lab ADR 0007): java-builder supplies the JDK and
# the build helpers; java-runtime supplies the hardened runtime (distroless, non-root UID 65532,
# root-owned /app, exec ENTRYPOINT, JVM defaults). Both are pinned by multi-arch index digest.

# Compile once on the build host's architecture; bytecode is platform-neutral.
FROM --platform=$BUILDPLATFORM ghcr.io/patricks-org/java-builder:21@sha256:d4f399cfd59742ea759ab9db0b532438203b65981751bb997a8df56315bf02e3 AS build
WORKDIR /src
COPY mvnw pom.xml ./
COPY .mvn/ .mvn/
RUN platform-deps
COPY src/ src/
# Tests run here unless SKIP_TESTS=true (the golden path ran them in its own job already).
ARG SKIP_TESTS=false
RUN platform-build

FROM ghcr.io/patricks-org/java-runtime:21@sha256:7bd336b57bb07677c82d59322adf890d11bf3c540796f88449ac7863085396ac
WORKDIR /app
# Least-volatile layer first, so a code change re-pushes only the last, small layer.
COPY --from=build /layers/dependencies/ ./
COPY --from=build /layers/spring-boot-loader/ ./
COPY --from=build /layers/snapshot-dependencies/ ./
COPY --from=build /layers/application/ ./
