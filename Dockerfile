# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
#
# Built on the platform's base images (pipeline-lab ADR 0007): java-builder supplies the JDK and
# the build helpers; java-runtime supplies the hardened runtime (distroless, non-root UID 65532,
# root-owned /app, exec ENTRYPOINT, JVM defaults). Both are pinned by multi-arch index digest.

# Compile once on the build host's architecture; bytecode is platform-neutral.
FROM --platform=$BUILDPLATFORM ghcr.io/patricks-org/java-builder:21@sha256:79a08728ee57391aeec3898975743fab61eb97404d1e0a9eb258e60c51d1f1e2 AS build
WORKDIR /src
COPY mvnw pom.xml ./
COPY .mvn/ .mvn/
RUN platform-deps
COPY src/ src/
# Tests run here unless SKIP_TESTS=true (the golden path ran them in its own job already).
ARG SKIP_TESTS=false
RUN platform-build

FROM ghcr.io/patricks-org/java-runtime:21@sha256:70ecda99373f10f2628e77001e38062552da7aae0a1a7c7fdadabf8a2015214a
WORKDIR /app
# Least-volatile layer first, so a code change re-pushes only the last, small layer.
COPY --from=build /layers/dependencies/ ./
COPY --from=build /layers/spring-boot-loader/ ./
COPY --from=build /layers/snapshot-dependencies/ ./
COPY --from=build /layers/application/ ./
