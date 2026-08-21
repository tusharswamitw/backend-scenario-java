# GitHub Actions Workflows

This directory contains CI/CD workflows for the Spring PetClinic REST API project.

## Workflows Overview

### `build-and-test.yml`

Comprehensive CI/CD pipeline that runs on every push and pull request to the `main`, `master`, and `develop` branches.

#### Jobs

1. **build** (Required)
   - Runs on Ubuntu latest
   - Tests against Java 21 and 22
   - Steps:
     - Checkout code
     - Set up JDK with Maven caching
     - Clean build with Maven
     - Run unit tests
     - Generate JaCoCo code coverage reports
     - Upload coverage to Codecov
     - Verify coverage meets thresholds (85% line, 66% branch)
     - Build Docker image (only on main branch)

2. **sonarqube** (Optional, requires secrets)
   - Runs only on pushes to main branch
   - Requires: `SONAR_TOKEN` and `SONAR_HOST_URL` secrets
   - Performs static code analysis via SonarQube/SonarCloud
   - Skipped if secrets are not configured

3. **integration-tests**
   - Runs after build job completes
   - Sets up MySQL 8.4 and PostgreSQL 16.3 services
   - Tests against three database configurations:
     - H2 (in-memory, default)
     - MySQL (via service container)
     - PostgreSQL (via service container)
   - Ensures API works across different database backends

4. **quality-gates**
   - Runs after build and integration-tests
   - Non-blocking quality checks:
     - SpotBugs static analysis
     - Checkstyle code style validation
     - Dependency vulnerability scanning

5. **postman-tests**
   - Runs after build job
   - Builds application JAR
   - Starts application in background
   - Runs Postman/Newman API tests
   - Uploads test results as artifacts

6. **build-report**
   - Generates comprehensive reports
   - Creates Maven site documentation
   - Publishes test results to GitHub checks
   - Uploads artifacts for download

7. **success-notification**
   - Final job that runs only if all checks pass
   - Provides success confirmation

## Setup Instructions

### 1. Enable GitHub Actions

1. Go to your repository on GitHub
2. Navigate to **Settings** → **Actions** → **General**
3. Ensure "Allow all actions and reusable workflows" is selected

### 2. Configure Required Secrets (Optional)

For SonarQube/SonarCloud integration:

1. Go to **Settings** → **Secrets and variables** → **Actions**
2. Click **New repository secret**
3. Add secrets:
   - `SONAR_TOKEN`: Your SonarQube/SonarCloud token
   - `SONAR_HOST_URL`: Your SonarQube server URL (e.g., `https://sonarcloud.io`)

### 3. Configure Codecov (Optional)

Codecov provides free code coverage tracking:

1. Visit [codecov.io](https://codecov.io)
2. Sign in with GitHub
3. Authorize Codecov to access your repositories
4. No additional configuration needed — the workflow automatically uploads coverage

### 4. Database Services

The `integration-tests` job includes containerized services:
- **MySQL 8.4**: Accessible at `localhost:3306`
- **PostgreSQL 16.3**: Accessible at `localhost:5432`

Services are configured with health checks to ensure they're ready before tests run.

## Customization

### Change Trigger Branches

Edit the `on:` section in `build-and-test.yml`:

```yaml
on:
  push:
    branches: [ main, staging, production ]  # Add/remove branches
  pull_request:
    branches: [ main, staging, production ]
```

### Modify Java Versions

Edit the `build` job's matrix:

```yaml
strategy:
  matrix:
    java-version: [ '21', '22', '23' ]  # Add/remove versions
```

### Adjust Code Coverage Thresholds

In the `build` job, modify the JaCoCo configuration in `pom.xml`:

```xml
<limit>
  <counter>LINE</counter>
  <value>COVEREDRATIO</value>
  <minimum>0.85</minimum>  <!-- Change this value -->
</limit>
```

### Skip Specific Jobs

To skip a job conditionally, use the `if:` condition. Example (skip sonarqube on forks):

```yaml
sonarqube:
  if: github.event_name == 'push' && github.ref == 'refs/heads/main' && !github.event.repository.fork
```

## Monitoring Workflows

### View Workflow Status

1. Go to **Actions** tab in your GitHub repository
2. Click on a workflow run to see detailed logs
3. Expand individual job steps to debug failures

### View Test Results

1. Go to **Checks** tab on a pull request
2. Scroll down to see:
   - Individual test results
   - Code coverage metrics
   - Style violations

### Download Artifacts

1. Navigate to a completed workflow run
2. Scroll down to **Artifacts**
3. Download:
   - `maven-site-report`: Full Maven site documentation
   - `postman-results`: Postman/Newman test reports

## Troubleshooting

### Build Fails on Java Version

Ensure your code is compatible with the specified Java versions. Check in `pom.xml`:

```xml
<maven.compiler.release>21</maven.compiler.release>
```

### SonarQube Job Skipped

This is expected if `SONAR_TOKEN` and `SONAR_HOST_URL` secrets are not configured. The workflow includes `if: env.SONAR_TOKEN != ''` to gracefully skip the job.

### Integration Tests Fail

Check if services are healthy:
1. Verify database containers start successfully
2. Check database credentials match in the workflow (user: `petclinic`, password: `petclinic`)
3. Review logs in the specific `Run Integration Tests (Database)` step

### Postman Tests Fail

1. Ensure the application starts successfully (check logs in `Start Application in Background`)
2. Verify Postman collection and environment files exist in `src/test/postman/`
3. Check that the application health endpoint is accessible

### Coverage Check Fails

If the workflow fails at `Verify Code Coverage Thresholds`:
1. Review the JaCoCo report in the `maven-site-report` artifact
2. Increase test coverage or adjust thresholds in `pom.xml`
3. Add unit tests for uncovered code

## Best Practices

1. **Keep Builds Fast**: Cache Maven dependencies and use parallel job execution
2. **Clear Naming**: Use descriptive step names for easy log navigation
3. **Fail Fast**: Order jobs to fail early on critical issues
4. **Artifact Retention**: GitHub retains artifacts for 90 days by default
5. **Secret Management**: Never commit secrets; always use GitHub Secrets

## Additional Resources

- [GitHub Actions Documentation](https://docs.github.com/en/actions)
- [Maven GitHub Actions Guide](https://github.com/actions/setup-java)
- [SonarQube GitHub Actions](https://docs.sonarqube.org/latest/analysis/github-integration/)
- [Codecov Documentation](https://docs.codecov.io/)
- [Spring Boot Testing Guide](https://spring.io/guides/gs/testing-web/)
