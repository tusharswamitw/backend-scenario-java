# Security Scanning Quick Start

## What Changed?

Your GitHub Actions workflow now includes:
- ✅ **SonarQube** scans for code quality issues
- ✅ **Snyk** scans for dependency vulnerabilities
- ✅ Both run **before** deployment to block bad code

---

## 3-Step Setup

### 1. Configure SonarQube (Pick One)

**Option A: SonarQube Cloud (Easiest)**
```
https://sonarcloud.io
→ Sign up → Create project → Generate token
→ Add SONAR_HOST_URL and SONAR_LOGIN to GitHub Secrets
```

**Option B: Self-Hosted**
```
Docker: docker run -d -p 9000:9000 sonarqube:latest
→ Create project with key "petclinic"
→ Generate token → Add to GitHub Secrets
```

### 2. Configure Snyk

```
https://app.snyk.io
→ Sign up → Generate API token
→ Add SNYK_TOKEN to GitHub Secrets
```

### 3. Add GitHub Secrets

Go to your repo → **Settings > Secrets and variables > Actions**

Add these:
- `SONAR_HOST_URL`: `https://sonarcloud.io` (or your server)
- `SONAR_LOGIN`: Your SonarQube token
- `SNYK_TOKEN`: Your Snyk API token

---

## Workflow Execution

```
On every push to main or PR:
  ↓
  Analyze Job
    ├─ SonarQube scan (code quality)
    └─ Snyk scan (vulnerabilities)
  ↓ (must pass)
  Deploy Job
    ├─ Build image
    ├─ Deploy to K8s
    └─ Smoke tests
```

---

## View Results

- **SonarQube Dashboard**: https://sonarcloud.io
- **Snyk Dashboard**: https://app.snyk.io
- **GitHub Actions**: Repository > Actions tab

---

## Customize (Optional)

### Change Severity Threshold

Edit `.github/workflows/deploy-petclinic.yml`:

```yaml
# Current: Only fail on high/critical
--severity-threshold=high

# Alternative: Fail on any vulnerability
--severity-threshold=low
```

### Exclude Paths

SonarQube (in workflow):
```yaml
-Dsonar.exclusions=**/test/**,**/generated/**
```

---

## Troubleshooting

| Problem | Solution |
|---------|----------|
| Scan won't run | Check GitHub Secrets are added |
| Auth failed | Verify token is valid and not expired |
| No dependencies found | Ensure pom.xml is present |
| Build hangs on Snyk | Increase timeout or use `--skip` flag |

---

## Next Steps

1. ✅ Add GitHub Secrets (see Step 3)
2. ✅ Push a commit to trigger the workflow
3. ✅ Check GitHub Actions logs for results
4. ✅ Visit SonarQube/Snyk dashboards to view detailed reports

For full setup details, see `SONARQUBE_SNYK_SETUP.md`.
