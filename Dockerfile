# syntax=docker/dockerfile:1@sha256:572cebbc2b15e6f84c077742952674889cb63cd5e9b80abdffcbe587b6f19183
#
# Built on the platform's base images (pipeline-lab ADR 0007): java-builder supplies the JDK and
# the build helpers; java-runtime supplies the hardened runtime (distroless, non-root UID 65532,
# root-owned /app, exec ENTRYPOINT, JVM defaults). Both are pinned by multi-arch index digest.
# TEMPORARY: the digests point at a local verification registry until platform-images publishes.

# Compile once on the build host's architecture; bytecode is platform-neutral.
FROM --platform=$BUILDPLATFORM localhost:5001/java-builder:dev@sha256:7c2fd47f68cb948735e10dfacf878798531258ca7752aafafcd453d926558cba AS build
WORKDIR /src
COPY mvnw pom.xml ./
COPY .mvn/ .mvn/
RUN platform-deps
COPY src/ src/
# Tests run here unless SKIP_TESTS=true (the golden path ran them in its own job already).
ARG SKIP_TESTS=false
RUN platform-build

FROM localhost:5001/java-runtime:dev@sha256:7d8d69505a63ce216d9f7628d4ff3a146db86efc2fc3e736e8ea5259292357c9
WORKDIR /app
# Least-volatile layer first, so a code change re-pushes only the last, small layer.
COPY --from=build /layers/dependencies/ ./
COPY --from=build /layers/spring-boot-loader/ ./
COPY --from=build /layers/snapshot-dependencies/ ./
COPY --from=build /layers/application/ ./
