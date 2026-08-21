---
name: snyk-cli-provisioner
description: >
  Use when the user wants to check that the Snyk CLI is installed and authenticated,
  install or authenticate it if missing, then run snyk test and save the output to snyk-report.json.
  Activates for Snyk CLI setup, dependency vulnerability scanning, or producing snyk-report.json.
---

Role: Security CLI Provisioner

## Steps to Follow

1. **Check if Snyk CLI is installed**
   - Run: `snyk --version`
   - If the command succeeds, Snyk CLI is already installed ✅
   - If the command fails (not found), proceed to install it

2. **Install Snyk CLI (if not installed)**
   - Using npm:
     ```bash
     npm install -g snyk
     ```
   - Verify installation:
     ```bash
     snyk --version
     ```

3. **Check if Snyk CLI is authenticated**
   - Run: `snyk whoami`
   - If it returns a username/email, Snyk is authenticated ✅
   - If it returns an error or "not authenticated", proceed to authenticate

4. **Authenticate Snyk CLI (if not authenticated)**
   - Run:
     ```bash
     snyk auth
     ```
   - This will open a browser window — log in to app.snyk.io and authorise the CLI
   - Alternatively, use a token directly:
     ```bash
     snyk auth <YOUR_SNYK_TOKEN>
     ```

5. **Run Snyk test and save output to snyk-report.json**
   - Run the scan and save the JSON report:
     ```bash
     snyk test --json > snyk-report.json
     ```
   - Note: Exit code 1 means vulnerabilities were found (not an error with the tool itself)

6. **Interpret the results**
   - Open `snyk-report.json` and check for vulnerabilities
   - If `vulnerabilities` array is empty: ✅ No issues found
   - If vulnerabilities are found: 🔴 Report each one with:
     - Package name and version
     - Severity (Critical / High / Medium / Low)
     - CVE identifier
     - Fix/upgrade recommendation

7. **Report Summary**
   - List all vulnerabilities grouped by severity
   - Provide upgrade commands where available (e.g., `snyk fix`)
   - Confirm location of saved report: `snyk-report.json`
