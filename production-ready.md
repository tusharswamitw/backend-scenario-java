# Production-Ready Pipeline — Spring PetClinic REST

> **Living document.** Updated as the pipeline evolves.
> Last updated: 2026-08-22

---

## Goal

Build, scan, and deploy every merged change **in under 5 minutes**, while guaranteeing:
- 🚫 No Critical or High CVE reaches production
- 🚫 No broken build ships
- 🚫 No security regression slips through
- ✅ Every deployment is verifiable via GitHub Summary

---

## Pipeline Architecture

```
┌─────────────────────────────────────────────────────────────────────┐
│  ON PULL REQUEST (PR Gate)                                          │
│                                                                     │
│  build ──┬── snyk-gate   (fail on Critical/High → PR blocked)      │
│  (test + │── sonarqube   (fail on Quality Gate → PR blocked)       │
│  JaCoCo) │                                                          │
│          └── (docker/deploy skipped on PRs)                        │
└─────────────────────────────────────────────────────────────────────┘

┌─────────────────────────────────────────────────────────────────────┐
│  ON MERGE TO MAIN (CD Pipeline)                                     │
│                                                                     │
│  build ──┬── snyk-gate ──┐                                         │
│          └── sonarqube ──┴── docker-build ── deploy-kind           │
│                               (push GHCR)      │                   │
│                                                 └── GitHub Summary  │
└─────────────────────────────────────────────────────────────────────┘
```

### Job Breakdown

| Job | Trigger | Purpose | Blocks if |
|-----|---------|---------|-----------|
| `build` | PR + push | Compile, test, JaCoCo coverage | Build fails / coverage < 85% line / < 66% branch |
| `snyk-gate` | PR + push | Dependency vulnerability scan | Critical or High CVE found |
| `sonarqube` | PR + push | Static analysis + Quality Gate | SonarCloud Quality Gate fails |
| `docker-build` | push only | Build & push image to GHCR | — |
| `deploy-kind` | push only | Deploy to kind, smoke test, write Summary | Rollout timeout / smoke test failure |

**Snyk and SonarQube run in parallel** (after build) to minimise wall-clock time.

---

## Security Gates (What Can't Get Through)

| Gate | Tool | Threshold | Action |
|------|------|-----------|--------|
| Critical/High CVEs | Snyk `--severity-threshold=high` | 0 allowed | Pipeline fails — no image built |
| Quality Gate | SonarQube `sonar.qualitygate.wait=true` | Must pass | Pipeline fails — no image built |
| Line coverage | JaCoCo | ≥ 85% | `mvn verify` fails — no JAR produced |
| Branch coverage | JaCoCo | ≥ 66% | `mvn verify` fails — no JAR produced |

> **Before this pipeline**, Snyk ran with `|| true` — vulnerabilities were logged but **never blocked anything**. That is now fixed.

---

## CVE Fixed — `mysql-connector-java` → `mysql-connector-j`

**Problem:** `pom.xml` used `mysql:mysql-connector-java:8.0.28` — the deprecated, unmaintained groupId/artifactId. Version 8.0.28 has multiple known CVEs (including CVSS High severity buffer overflow and authentication bypass vulnerabilities).

**Fix applied:**
```xml
<!-- Before (vulnerable) -->
<groupId>mysql</groupId>
<artifactId>mysql-connector-java</artifactId>
<version>8.0.28</version>

<!-- After (patched) -->
<groupId>com.mysql</groupId>
<artifactId>mysql-connector-j</artifactId>
<version>8.4.0</version>
```

The new `com.mysql:mysql-connector-j` coordinate is the officially supported successor (renamed in 8.0.31). Version 8.4.0 is the current stable release with no known Critical/High CVEs.

---

## Files Created / Modified

| File | Change | Purpose |
|------|--------|---------|
| `pom.xml` | Modified | Fixed `mysql-connector-java` → `mysql-connector-j:8.4.0` |
| `Dockerfile` | **New** | Multi-stage build (JDK builder → JRE runtime, non-root user) |
| `k8s/namespace.yaml` | **New** | `petclinic` namespace |
| `k8s/configmap.yaml` | **New** | Spring profiles + app config |
| `k8s/deployment.yaml` | **New** | 1-replica deployment with liveness/readiness probes |
| `k8s/service.yaml` | **New** | NodePort service on port 9966 |
| `k8s/kind-cluster.yaml` | **New** | kind cluster config for CI |
| `.github/workflows/security-pipeline.yml` | Rewritten | Full production pipeline (5 jobs) |

---

## Dockerfile Design

```
Stage 1 — builder (eclipse-temurin:17-jdk-alpine)
  └── Downloads dependencies (layer cached on pom.xml changes only)
  └── Copies source + builds fat JAR with mvnw

Stage 2 — runtime (eclipse-temurin:17-jre-alpine)
  └── Non-root user (petclinic:petclinic)
  └── Copies only the JAR from builder (no source, no build tools)
  └── HEALTHCHECK via actuator/health endpoint
  └── JVM tuned for container (UseContainerSupport, MaxRAMPercentage=75)
```

**Why alpine?** ~80 MB smaller than the debian base, smaller attack surface (fewer packages to patch).

**Why multi-stage?** The final image contains zero build tooling. Maven, JDK, source code — none of it is in production. Only the JRE + JAR.

---

## Kubernetes Manifests (kind cluster)

```
k8s/
├── kind-cluster.yaml   — single-node cluster, port 30080 mapped to host
├── namespace.yaml      — petclinic namespace
├── configmap.yaml      — SPRING_PROFILES_ACTIVE=h2,spring-data-jpa (no external DB in CI)
├── deployment.yaml     — 1 replica, liveness + readiness probes, resource limits
└── service.yaml        — NodePort on 9966
```

### Probes
- **Liveness** (`/petclinic/actuator/health/liveness`): restarts pod if app hangs
- **Readiness** (`/petclinic/actuator/health/readiness`): holds traffic until app is ready
- Both use Spring Boot Actuator endpoints (already in the app via `spring-boot-starter-actuator`)

### Resource Limits
```yaml
requests: { cpu: 250m, memory: 256Mi }
limits:   { cpu: 500m, memory: 512Mi }
```
Sized conservatively for a single-node kind cluster on a GitHub Actions runner.

---

## GitHub Summary — What It Shows

After every successful deploy-kind run, the GitHub Actions Summary page displays:

- **Pipeline run details** — SHA, branch, actor, image name
- **Security gates** — confirmation all four gates passed
- **Docker image tags** — both SHA-tagged and `latest`
- **Pod status** (`kubectl get pods -n petclinic -o wide`)
- **Services** (`kubectl get svc -n petclinic`)
- **Recent k8s events** (last 20, sorted by timestamp)
- **Smoke test results**:
  - `/petclinic/actuator/health` — JSON response
  - `/petclinic/api/owners` — first 500 chars of API response
- **Application logs** — last 50 lines from the running pod
- **`kubectl describe deployment`** — collapsed in a `<details>` block

---

## PR Mechanism

PRs targeting `main` or `master` trigger the same `build → snyk-gate + sonarqube` jobs but **skip** `docker-build` and `deploy-kind`. This means:

- PRs are fast (no Docker push, no k8s spin-up) — typically **2–3 min**
- PRs are safe — a PR with a Critical/High CVE **cannot be merged** if branch protection requires the `snyk-gate` job to pass
- The full deploy only happens after merge, when the code has been reviewed and all gates cleared

### Recommended Branch Protection Rules (set in GitHub repo settings)

```
Require status checks to pass before merging:
  ✅ 🔨 Build & Test
  ✅ 🔒 Snyk Security Gate
  ✅ 📊 SonarQube Analysis

Require branches to be up to date before merging: ✅
```

---

## Speed Budget — Under 5 Minutes from Merge

| Phase | Estimated time | Optimisation |
|-------|---------------|--------------|
| Build & test | ~90s | Maven layer cache, `-q` flag |
| Snyk scan (parallel) | ~45s | Runs while SonarQube analyses |
| SonarQube (parallel) | ~90s | SonarQube cache, shares Maven cache |
| Docker build + push | ~60s | Buildx inline registry cache (`buildcache` tag) |
| kind cluster + deploy | ~60s | Single-node cluster, `--wait 60s`, image pre-loaded |
| **Total** | **~4m 30s** | All parallelism exploited |

**Cache levers:**
1. Maven `~/.m2/repository` cached on `pom.xml` hash — cache hit skips download
2. SonarQube `~/.sonar/cache` persisted across runs
3. Docker `buildcache` tag in GHCR — layer cache survives across runners

---

## Required GitHub Secrets

| Secret | Where to get it |
|--------|----------------|
| `SNYK_TOKEN` | https://app.snyk.io → Account Settings → API Token |
| `SONAR_TOKEN` | https://sonarcloud.io → My Account → Security |
| `SONAR_PROJECT_KEY` | SonarCloud project → Information tab |
| `SONAR_ORGANIZATION` | SonarCloud → My Organizations |
| `GITHUB_TOKEN` | Auto-provided by GitHub Actions (no setup needed) |

---

## Improvements & Suggestions

### Implemented

- ✅ Hard security gate — Snyk blocks on Critical/High (removed `|| true`)
- ✅ SonarQube Quality Gate enforcement (`sonar.qualitygate.wait=true`)
- ✅ Multi-stage Dockerfile (minimal JRE runtime image, non-root)
- ✅ kind cluster deployment with readiness gating
- ✅ Rich GitHub Summary with pod status, logs, events, smoke test
- ✅ PR gate (build+scan only, no deploy)
- ✅ Concurrency cancellation (no duplicate runs)
- ✅ Docker layer caching via inline registry cache
- ✅ Artifact sharing between jobs (JAR uploaded once, reused)
- ✅ CVE remediation: `mysql-connector-j:8.4.0`

### Future Improvements (not yet implemented)

| Improvement | Rationale |
|-------------|-----------|
| **Trivy container image scan** | Scan the built Docker image for OS-layer CVEs (not just Maven deps). Add after `docker-build`, before `deploy-kind`. |
| **SBOM generation** (`syft` / `cyclonedx-maven-plugin`) | Produce a Software Bill of Materials per release for supply-chain compliance. |
| **Cosign image signing** | Sign the GHCR image with a keyless Sigstore signature. Verifiable by deploy step. |
| **`kubectl diff` on PRs** | Show what k8s resources would change in the PR body before merge. |
| **Helm chart** | Replace raw YAML manifests with a parameterised Helm chart for multi-env deployments. |
| **Rollback step** | If smoke test fails, automatically re-apply the previous manifest revision. |
| **Dependabot / Renovate** | Automated PRs when dependencies have new versions — keeps the CVE surface small. |
| **Separate staging environment** | Deploy to staging on merge, promote to prod only after a manual approval gate. |

---

## Local Verification

```sh
# Build the Docker image locally
docker build -t petclinic:local .

# Run it
docker run -p 9966:9966 
  -e SPRING_PROFILES_ACTIVE=h2,spring-data-jpa 
  -e PETCLINIC_SECURITY_ENABLE=false 
  petclinic:local

# Smoke test
curl http://localhost:9966/petclinic/actuator/health
curl http://localhost:9966/petclinic/api/owners

# kind cluster (requires kind + kubectl installed locally)
kind create cluster --config k8s/kind-cluster.yaml
kind load docker-image petclinic:local --name petclinic-ci
kubectl apply -f k8s/
kubectl rollout status deployment/petclinic -n petclinic
kubectl port-forward svc/petclinic 9966:9966 -n petclinic
curl http://localhost:9966/petclinic/actuator/health

# Cleanup
kind delete cluster --name petclinic-ci
```
