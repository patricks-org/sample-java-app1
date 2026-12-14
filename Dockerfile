# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
#
# Built on the platform's base images (pipeline-lab ADR 0007): java-builder supplies the JDK and
# the build helpers; java-runtime supplies the hardened runtime (distroless, non-root UID 65532,
# root-owned /app, exec ENTRYPOINT, JVM defaults). Both are pinned by multi-arch index digest.

# Compile once on the build host's architecture; bytecode is platform-neutral.
FROM --platform=$BUILDPLATFORM ghcr.io/patricks-org/java-builder:21@sha256:c594c863dd56d2e62045766a5a4176d9e0be70b54f5d3324ceb11f74730e3075 AS build
WORKDIR /src
# Every pom.xml (root aggregator + one per module), no sources: the dependency layer stays
# cached until a pom changes. Add a COPY line here when a module is added.
COPY mvnw pom.xml ./
COPY .mvn/ .mvn/
COPY greeting/pom.xml greeting/
COPY app/pom.xml app/
RUN platform-deps
COPY greeting/src/ greeting/src/
COPY app/src/ app/src/
# app/ builds the Spring Boot jar; platform-build runs `mvn -pl app -am verify`, so the modules
# it depends on are built (and tested) too. Tests run unless SKIP_TESTS=true (the golden path
# ran them in its own job already).
ENV PLATFORM_MODULE=app
ARG SKIP_TESTS=false
RUN platform-build

FROM ghcr.io/patricks-org/java-runtime:21@sha256:0bab70d9eaa649a24c36f04a538aac036e7391f125771a329acc85dd30830d64
WORKDIR /app
# Least-volatile layer first, so a code change re-pushes only the last, small layer.
COPY --from=build /layers/dependencies/ ./
COPY --from=build /layers/spring-boot-loader/ ./
COPY --from=build /layers/snapshot-dependencies/ ./
COPY --from=build /layers/application/ ./
