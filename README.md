# sample-java-app1

Consumer app for the [pipeline-lab](https://github.com/patricks-org) golden path: a minimal Spring Boot 4 service on Java 21.

| Endpoint | Purpose |
|---|---|
| `GET /greeting?name=x` | Demo endpoint |
| `GET /actuator/health/liveness` | k8s liveness probe |
| `GET /actuator/health/readiness` | k8s readiness probe |
| `GET /actuator/info` | Build info and runtime JDK |

## Build and run

```bash
./mvnw verify                              # tests + jar (JDK from mise)
./mvnw spotless:apply                      # fix formatting (CI runs spotless:check)
docker build -t sample-java-app1:dev .     # tests run inside the image build too (CI passes SKIP_TESTS=true)
docker run --rm -p 8080:8080 sample-java-app1:dev
```

The image is multi-stage. Every base image is pinned by digest. The runtime is distroless (no shell) and runs as UID 65532. Rationale is in pipeline-lab ADRs 0003 and 0004.

## CI

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) calls the platform golden path [`java-service.yml@v1`](https://github.com/patricks-org/platform-pipelines). The CI JDK comes from `mise.toml` + `mise.lock`.
