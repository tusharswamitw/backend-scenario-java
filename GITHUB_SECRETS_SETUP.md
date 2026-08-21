# GitHub Secrets Setup for SonarQube & Snyk

Your workflow now has **parallel jobs** for SonarQube and Snyk scanning. Follow these steps to enable them.

## Workflow Structure

```
build (Maven verify)
  ├─→ sonarqube-scan (parallel)
  ├─→ snyk-scan (parallel)
  └─→ deploy (after all scans complete)
```

## Required GitHub Secrets

Add these to your repository: **Settings > Secrets and variables > Actions**

### 1. SonarQube Secrets

| Name | Value | Where to Find |
|------|-------|---------------|
| `SONAR_HOST_URL` | `https://sonarcloud.io` (or your server) | SonarQube instance URL |
| `SONAR_TOKEN` | Your authentication token | SonarQube > Account > Security > Tokens |

### 2. Snyk Secrets

| Name | Value | Where to Find |
|------|-------|---------------|
| `SNYK_TOKEN` | Your API token | Snyk > Settings > API Token |

---

## Step-by-Step Setup

### Option A: SonarQube Cloud (Recommended)

1. Go to https://sonarcloud.io and sign up
2. Create an organization (e.g., your GitHub org)
3. Create a new project → Select "PetClinic REST API"
4. Set Project Key to `petclinic`
5. Generate a token:
   - Account Menu (top right) → Security → Tokens
   - Enter name: `github-actions`
   - Click Generate
   - **Copy the token**

6. In your GitHub repo, add secrets:
   ```
   SONAR_HOST_URL = https://sonarcloud.io
   SONAR_TOKEN = <paste your token>
   ```

### Option B: SonarQube Self-Hosted

1. Deploy SonarQube:
   ```bash
   docker run -d -p 9000:9000 sonarqube:latest
   ```

2. Access at `http://localhost:9000`
3. Create project with key `petclinic`
4. Generate token:
   - Click profile (top right) → My Account → Security → Generate Tokens
   - Name: `github-actions`
   - **Copy the token**

5. In your GitHub repo, add secrets:
   ```
   SONAR_HOST_URL = http://your-sonar-server:9000
   SONAR_TOKEN = <paste your token>
   ```

### Snyk Setup

1. Go to https://app.snyk.io and sign up (free account)
2. Generate API token:
   - Settings (gear icon) → API Token
   - **Copy the token**
3. In your GitHub repo, add secret:
   ```
   SNYK_TOKEN = <paste your token>
   ```

---

## Add Secrets to GitHub

### Via GitHub UI

1. Go to your repository
2. Click **Settings** tab
3. Click **Secrets and variables** > **Actions**
4. Click **New repository secret**
5. Add each secret:
   - Name: `SONAR_HOST_URL`, Value: `https://sonarcloud.io`
   - Name: `SONAR_TOKEN`, Value: `<your-token>`
   - Name: `SNYK_TOKEN`, Value: `<your-token>`

### Via GitHub CLI

```bash
gh secret set SONAR_HOST_URL --body "https://sonarcloud.io"
gh secret set SONAR_TOKEN --body "YOUR_SONAR_TOKEN"
gh secret set SNYK_TOKEN --body "YOUR_SNYK_TOKEN"
```

---

## Test the Workflow

1. **Commit and push** any change to `main` branch:
   ```bash
   git add .
   git commit -m "Enable security scans"
   git push origin main
   ```

2. **Go to Actions tab** in GitHub
3. **Watch the workflow run**:
   - ✅ `build` job runs first
   - ✅ `sonarqube-scan` and `snyk-scan` run **in parallel**
   - ✅ `deploy` job runs after both scans complete

---

## Workflow Behavior

### If secrets are configured:
- ✅ Scans run and report results
- ✅ Failures block deployment (if severity threshold exceeded)

### If secrets are missing:
- ⏭️ Scans are skipped gracefully (no failure)
- ✅ Build and deploy continue normally

---

## View Results

### SonarQube Dashboard
- Visit: `https://sonarcloud.io` (or your server)
- Navigate to your project to see:
  - Code coverage %
  - Bugs and vulnerabilities
  - Code smells
  - Technical debt

### Snyk Dashboard
- Visit: `https://app.snyk.io`
- View:
  - Vulnerability reports
  - Remediation guidance
  - Dependency graphs
  - License compliance

### GitHub Actions Logs
- Go to Actions tab in your repo
- Click on the workflow run
- Expand `sonarqube-scan` or `snyk-scan` job
- View detailed logs and scan results

---

## Troubleshooting

### Scan skipped (not running)?
- Check that secrets are set correctly (no typos)
- Verify they're in the correct repository (not organization-level)

### Authentication failed?
- Verify token is not expired
- Re-generate token in SonarQube/Snyk and update GitHub secret

### High/critical vulnerabilities found?
- View detailed report in Snyk dashboard
- Update dependencies or suppress if intentional
- Snyk can auto-create pull requests for fixes

### SonarQube project not found?
- Ensure project key matches: `petclinic`
- Create project in SonarQube first

---

## Next Steps

✅ Add GitHub secrets  
✅ Push a commit  
✅ Check Actions tab to confirm scans run  
✅ Visit SonarQube/Snyk dashboards for detailed reports

**Need help?** Check `.github/workflows/deploy-petclinic.yml` for workflow details.
