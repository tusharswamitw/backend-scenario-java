# SonarQube & Snyk Integration Guide

This document provides step-by-step instructions to set up SonarQube and Snyk for the PetClinic API project.

## Overview

The updated GitHub Actions workflow includes:
- **SonarQube**: Code quality analysis (coverage, bugs, code smells, security hotspots)
- **Snyk**: Dependency vulnerability scanning and container security

Both tools run in the `analyze` job before deployment, ensuring security and quality gates.

---

## Prerequisites

1. **GitHub Repository**: Must be public or have GitHub Actions enabled
2. **SonarQube Instance**: Community or Cloud version
3. **Snyk Account**: Free tier available at https://snyk.io

---

## Setup Instructions

### 1. SonarQube Configuration

#### Option A: SonarQube Cloud (Recommended for Quick Setup)

1. **Sign up** at https://sonarcloud.io
2. **Create an Organization** (e.g., your-org)
3. **Authorize GitHub**: Follow the OAuth flow to connect your GitHub account
4. **Create a Project** for `spring-petclinic-rest`:
   - Project Key: `petclinic`
   - Project Name: `PetClinic API`
   - Visibility: Public (for free tier)

5. **Generate a Token**:
   - Go to **Account > Security > Tokens**
   - Create a new token (e.g., `github-actions-token`)
   - Copy the token

6. **Add GitHub Secrets** (Repository Settings > Secrets and variables > Actions):
   ```
   SONAR_HOST_URL = https://sonarcloud.io
   SONAR_LOGIN = <your-generated-token>
   ```

#### Option B: Self-Hosted SonarQube

1. **Deploy SonarQube** (Docker/VM):
   ```bash
   docker run -d --name sonarqube -p 9000:9000 sonarqube:latest
   ```

2. **Access** at `http://your-sonar-server:9000`
   - Default credentials: `admin/admin` (change on first login)

3. **Create Project**:
   - Go to **Administration > Projects**
   - Click **Create Project**
   - Set Project Key: `petclinic`, Name: `PetClinic API`

4. **Generate Token**:
   - Profile > My Account > Security > Generate Tokens
   - Name: `github-actions-token`

5. **Add GitHub Secrets**:
   ```
   SONAR_HOST_URL = http://your-sonar-server:9000
   SONAR_LOGIN = <your-generated-token>
   ```

---

### 2. Snyk Configuration

1. **Sign up** at https://app.snyk.io
   - Free tier includes: 100 test runs/month, dependency scanning, container scanning

2. **Connect GitHub**:
   - Go to **Settings > Integrations > GitHub**
   - Authorize Snyk to access your repositories

3. **Generate API Token**:
   - Go to **Settings > API Token**
   - Copy the token

4. **Add GitHub Secret**:
   - Go to your repository **Settings > Secrets and variables > Actions**
   - Add secret: `SNYK_TOKEN = <your-api-token>`

5. **Optional - Set Snyk Organization**:
   - Create or select organization in Snyk dashboard
   - Update the workflow with organization flag if needed

---

## GitHub Actions Secrets Summary

Add these secrets to your GitHub repository (Settings > Secrets and variables > Actions):

| Secret Name | Value | Source |
|---|---|---|
| `SONAR_HOST_URL` | `https://sonarcloud.io` (or your self-hosted URL) | SonarQube instance |
| `SONAR_LOGIN` | Your SonarQube token | SonarQube > Account > Security |
| `SNYK_TOKEN` | Your Snyk API token | Snyk > Settings > API Token |

---

## Workflow Behavior

### On Push to `main` branch:
1. **Analyze Job** runs first:
   - SonarQube scans code for quality issues
   - Snyk scans dependencies for vulnerabilities
   
2. **Deploy Job** (requires Analyze to pass):
   - Builds container image
   - Deploys to Kubernetes
   - Runs smoke tests

### Pull Requests:
- Both `analyze` and `deploy` jobs run
- Allows validation before merge

### Conditional Execution:
- Scans only run if secrets are configured
- If credentials are missing, jobs skip gracefully (do not fail)

---

## Configuration Options

### SonarQube Parameters

Modify in workflow (`.github/workflows/deploy-petclinic.yml`):

```yaml
-Dsonar.projectKey=petclinic                    # Unique project identifier
-Dsonar.projectName="PetClinic API"             # Display name
-Dsonar.sources=src/main                        # Source directory
-Dsonar.exclusions=**/*.test.ts                 # Exclude patterns
-Dsonar.coverage.exclusions=**/test/**          # Exclude from coverage
```

### Snyk Parameters

Current configuration:
```yaml
--severity-threshold=high    # Only fail on high/critical issues
--all-projects               # Scan all Maven modules
```

Additional options:
```
--fail-on=all                # Fail on any vulnerabilities
--severity-threshold=medium  # Include medium severity
--monitor                    # Upload results to Snyk dashboard
```

---

## Troubleshooting

### SonarQube Scan Fails

**Issue**: "Authentication failed"
- **Solution**: Verify `SONAR_LOGIN` token is valid and has project access

**Issue**: "Project does not exist"
- **Solution**: Create project in SonarQube first with matching project key (`petclinic`)

**Issue**: "Coverage not calculated"
- **Solution**: Ensure JaCoCo plugin is configured in pom.xml (already included)

### Snyk Scan Fails

**Issue**: "SNYK_TOKEN not provided"
- **Solution**: Add `SNYK_TOKEN` to GitHub secrets

**Issue**: "No dependencies found"
- **Solution**: Ensure pom.xml dependencies are present; Snyk requires valid Maven structure

---

## Monitoring & Reports

### SonarQube Dashboard
- Access your project at: `https://sonarcloud.io/projects/<org>/<project-key>`
- View: Code coverage, bugs, vulnerabilities, code smells, technical debt

### Snyk Dashboard
- Access at: https://app.snyk.io
- View: Vulnerability reports, remediation advice, license compliance

### GitHub Actions Logs
- View workflow runs: Repository > Actions > Select workflow
- Debug failed scans in job logs

---

## Best Practices

1. **Set Quality Gates**:
   - Configure SonarQube Quality Gate to block PRs with too many issues
   - Use Snyk severity thresholds to enforce security policies

2. **Regular Updates**:
   - Keep SonarQube and Snyk plugins updated
   - Review vulnerability reports weekly

3. **Exclude Test Files**:
   - Configure SonarQube exclusions for test code
   - Focus analysis on production code

4. **Automate Fixes**:
   - Use Snyk auto-remediation for dependency updates
   - Review and merge dependency upgrade PRs

5. **Team Communication**:
   - Share SonarQube project dashboard with team
   - Set organization policies in Snyk for consistent standards

---

## References

- [SonarQube Maven Plugin](https://docs.sonarqube.org/latest/analyzing-source-code/scanners/sonarscanner-for-maven/)
- [Snyk Maven Documentation](https://docs.snyk.io/scan-with-snyk/snyk-cli/install-the-snyk-cli)
- [GitHub Actions: Using Secrets](https://docs.github.com/en/actions/security-guides/using-secrets-in-github-actions)
