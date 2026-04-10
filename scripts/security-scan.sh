#!/bin/bash
# Security scan script - runs all security checks locally

set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
PROJECT_ROOT="$(cd "$SCRIPT_DIR/.." && pwd)"
EXIT_CODE=0

echo "=========================================="
echo "   CI/CD SECURITY SCAN (LOCAL)           "
echo "=========================================="
echo "Project: $PROJECT_ROOT"
echo ""

cd "$PROJECT_ROOT"

# Step 1: Secrets scan
echo "[1/6] Secrets Scan (gitleaks) ..."
if command -v gitleaks &> /dev/null; then
    if gitleaks detect --source . --format json --exit-code 2>/dev/null; then
        echo "  PASS: No hardcoded secrets found"
    else
        echo "  FAIL: Hardcoded secrets detected"
        EXIT_CODE=1
    fi
else
    echo "  SKIP: gitleaks not installed"
fi

# Step 2: SAST with Semgrep
echo "[2/6] SAST Scan (semgrep) ..."
if command -v semgrep &> /dev/null; then
    SEMGREP_RESULTS=$(semgrep --config .semgrep.yml --json src/ 2>/dev/null || echo "{}")
    SEMGREP_ERRORS=$(echo "$SEMGREP_RESULTS" | jq -r '.results | length' 2>/dev/null || echo "0")

    if [[ "$SEMGREP_ERRORS" == "0" ]]; then
        echo "  PASS: No SAST vulnerabilities found"
    else
        echo "  FAIL: $SEMGREP_ERRORS SAST findings"
        EXIT_CODE=1
    fi
else
    echo "  SKIP: semgrep not installed"
fi

# Step 3: Dependency audit
echo "[3/6] Dependency Audit (pip-audit) ..."
if command -v pip-audit &> /dev/null; then
    PIP_AUDIT_RESULTS=$(pip-audit --format=json --exit-code 1 src/requirements.txt 2>/dev/null || echo "[]")
    if [[ $? -eq 0 ]]; then
        echo "  PASS: No known vulnerabilities in dependencies"
    else
        echo "  FAIL: Vulnerable dependencies found"
        EXIT_CODE=1
    fi
else
    echo "  SKIP: pip-audit not installed"
fi

# Step 4: Container build
echo "[4/6] Build Container Image ..."
if command -v docker &> /dev/null; then
    if docker build -t cicd-security-pipeline:test . > /dev/null 2>&1; then
        echo "  PASS: Image built successfully"
    else
        echo "  FAIL: Image build failed"
        EXIT_CODE=1
    fi
else
    echo "  SKIP: docker not installed"
fi

# Step 5: Container scan with Trivy
echo "[5/6] Container Scan (trivy) ..."
if command -v trivy &> /dev/null; then
    TRIVY_RESULTS=$(trivy image --format json --exit-code 1 --severity CRITICAL,HIGH cicd-security-pipeline:test 2>/dev/null || echo "{}")
    CRITICALS=$(echo "$TRIVY_RESULTS" | jq '[.Results[].Vulnerabilities[] | select(.Severity=="CRITICAL")] | length' 2>/dev/null || echo "0")
    HIGHS=$(echo "$TRIVY_RESULTS" | jq '[.Results[].Vulnerabilities[] | select(.Severity=="HIGH")] | length' 2>/dev/null || echo "0")

    if [[ "$CRITICALS" == "0" && "$HIGHS" == "0" ]]; then
        echo "  PASS: No critical/high vulnerabilities"
    else
        echo "  FAIL: CRITICAL: $CRITICALS, HIGH: $HIGHS"
        EXIT_CODE=1
    fi
else
    echo "  SKIP: trivy not installed"
fi

# Step 6: Dockerfile lint
echo "[6/6] Dockerfile Lint (hadolint) ..."
if command -v hadolint &> /dev/null; then
    HADOLINT_RESULTS=$(hadolint Dockerfile 2>/dev/null || echo "")
    if [[ -z "$HADOLINT_RESULTS" ]]; then
        echo "  PASS: Dockerfile passes linting"
    else
        ERRORS=$(echo "$HADOLINT_RESULTS" | grep -c "error" || echo "0")
        if [[ "$ERRORS" == "0" ]]; then
            echo "  PASS: Dockerfile passes linting (warnings only)"
        else
            echo "  FAIL: Dockerfile has errors"
            EXIT_CODE=1
        fi
    fi
else
    echo "  SKIP: hadolint not installed"
fi

echo ""
echo "=========================================="
echo "         SECURITY SCAN COMPLETE          "
echo "=========================================="

if [[ $EXIT_CODE -eq 0 ]]; then
    echo "STATUS: PASSED"
else
    echo "STATUS: FAILED"
fi

exit $EXIT_CODE
