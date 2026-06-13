#!/bin/bash

# Create GitHub Issue for Security Findings
# This script is called by Jenkins when security vulnerabilities are detected

set -e

GITHUB_TOKEN=${GITHUB_TOKEN:-""}
GITHUB_REPO=${GITHUB_REPO:-"yourusername/bookslib"}
VULNERABILITY_TYPE=$1
SEVERITY=$2
DESCRIPTION=$3

if [ -z "$GITHUB_TOKEN" ]; then
    echo "Warning: GITHUB_TOKEN not set. Issue creation skipped."
    exit 0
fi

# Create issue payload
ISSUE_TITLE="[Security] ${VULNERABILITY_TYPE} - ${SEVERITY} Severity"
ISSUE_BODY=$(cat <<EOF
## Security Vulnerability Detected

**Type:** ${VULNERABILITY_TYPE}
**Severity:** ${SEVERITY}
**Build:** #${BUILD_NUMBER:-"N/A"}
**Branch:** ${GIT_BRANCH:-"N/A"}

### Description
${DESCRIPTION}

### Detected by
DevSecOps Pipeline - Automated Security Scan

### Action Required
- [ ] Review vulnerability details
- [ ] Assess impact on application
- [ ] Apply security patch or mitigation
- [ ] Re-run security scan to verify fix

---
*This issue was automatically created by the DevSecOps pipeline*
EOF
)

# Create GitHub issue using API
curl -X POST \
    -H "Authorization: token ${GITHUB_TOKEN}" \
    -H "Accept: application/vnd.github.v3+json" \
    "https://api.github.com/repos/${GITHUB_REPO}/issues" \
    -d "{\"title\":\"${ISSUE_TITLE}\",\"body\":\"${ISSUE_BODY}\",\"labels\":[\"security\",\"automated\",\"${SEVERITY}\"]}"

echo "GitHub issue created successfully"
