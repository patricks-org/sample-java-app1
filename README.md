# sample-java-app1

Consumer app for the [pipeline-lab](https://github.com/patricks-org) golden path: a minimal Spring Boot 4 service on Java 21.

| Endpoint | Purpose |
|---|---|
| `GET /greeting?name=x` | Demo endpoint |
| `GET /actuator/health/liveness` | k8s liveness probe |
| `GET /actuator/health/readiness` | k8s readiness probe |
| `GET /actuator/info` | Build info and runtime JDK |

## Layout

A Maven multi-module build. The root `pom.xml` is the aggregator and shared parent (Spring Boot parent, `outputTimestamp`, Spotless).

| Module | What |
|---|---|
| `greeting/` | Plain-Java library: `Greeter` formats the greeting text |
| `app/` | The Spring Boot service; depends on `greeting`, builds the only runnable jar (`app/target/app.jar`) |

## Build and run

```bash
./mvnw verify                              # all modules: tests + jar (JDK from mise)
./mvnw -pl app -am verify                  # one module plus what it depends on
./mvnw spotless:apply                      # fix formatting (CI runs spotless:check)
docker build -t sample-java-app1:dev .     # tests run inside the image build too (CI passes SKIP_TESTS=true)
docker run --rm -p 8080:8080 sample-java-app1:dev
```

The image is built on the platform base images `java-builder` and `java-runtime` from [`platform-images`](https://github.com/patricks-org/platform-images), both pinned by digest. The builder supplies the JDK and the `platform-deps` / `platform-build` helpers; the Dockerfile copies every module's `pom.xml` before `platform-deps` and sets `PLATFORM_MODULE=app`. Adding a module means adding its `pom.xml` and `src/` `COPY` lines there. The runtime is distroless (no shell), runs as UID 65532 and keeps `/app` root-owned. Rationale is in pipeline-lab ADRs 0003, 0004, 0007 and 0008.

## CI

[`.github/workflows/ci.yml`](.github/workflows/ci.yml) calls the platform golden path [`java-service.yml@v2`](https://github.com/patricks-org/platform-pipelines). The CI JDK comes from `mise.toml` + `mise.lock`.

- The only required check is `golden-path / gate`, and `main` merges through the merge queue. Docs-only PRs skip lint, test and the image.
- Every pushed image is signed (cosign keyless) and carries SLSA provenance and an SBOM attestation, signed by the platform workflow's identity.
- Merging to `main` deploys to `dev` through [`gitops`](https://github.com/patricks-org/gitops). Stage and prod are promoted there by PR.
- Label a PR `preview` to get it deployed to `preview-pr-<n>` on the lab cluster; the namespace goes away when the PR closes.
