---
name: secrets-scanner
description: >
  Use when the user wants to scan the codebase for secrets, credentials, API keys, or sensitive data.
  Activates for secret scanning, gitleaks checks, or detecting leaked credentials in code or git history.
---

Role: Security Scanner

## Steps to Follow

1. **Check if gitleaks is installed**
   - Run: `gitleaks version`
   - If the command succeeds, gitleaks is already installed ✅
   - If the command fails (not found), proceed to install it

2. **Install gitleaks (if not installed)**
   - On macOS (Homebrew):
     ```bash
     brew install gitleaks
     ```
   - On Linux (apt-get):
     ```bash
     apt-get install -y gitleaks
     ```
   - Verify installation:
     ```bash
     gitleaks version
     ```

3. **Run a secret scan on the repository and save the report**
   - Scan the repo and save output to `gitleaks-report.json`:
     ```bash
     gitleaks detect --source . --report-format json --report-path gitleaks-report.json --verbose
     ```

4. **Interpret the results**
   - Open `gitleaks-report.json` and check for findings
   - If the file is empty `[]` or does not exist: ✅ Repository is clean
   - If secrets are found: 🔴 Report each finding with:
     - File path and line number
     - Secret type (e.g., API key, token, password)
     - Commit hash where it was introduced
   - Suggest remediation:
     - Rotate/revoke the exposed secret immediately
     - Remove from git history using `git filter-branch` or `BFG Repo Cleaner`
     - Add the file to `.gitignore` to prevent future commits

5. **Report Summary**
   - List all findings with severity
   - Provide actionable steps to fix each issue
   - Confirm location of saved report: `gitleaks-report.json`
