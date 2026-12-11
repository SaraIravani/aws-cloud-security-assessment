#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

bash -n scripts/s3-assessment.sh
bash -n tests/mock-bin/aws
echo "Running S3 assessment against the local mock AWS CLI..."
OUTPUT="$(PATH="$REPO_ROOT/tests/mock-bin:$PATH" bash scripts/s3-assessment.sh)"
printf '%s\n' "$OUTPUT"

grep -Fq "Buckets discovered: 2" <<< "$OUTPUT"
grep -Fq "Passed checks:      5" <<< "$OUTPUT"
grep -Fq "Potential findings: 5" <<< "$OUTPUT"
grep -Fq "Informational:      0" <<< "$OUTPUT"
grep -Fq "Errors:             0" <<< "$OUTPUT"

echo "PASS: S3 mock assessment returned the expected deterministic summary."

# Negative tests: malformed JSON, incomplete JSON, and simulated API failures.
run_negative_case() {
    local scenario="$1"
    local expected_error="$2"
    local forbidden_pass="$3"
    local output
    local status

    echo
    echo "Running negative scenario: $scenario"

    if output="$(S3_MOCK_SCENARIO="$scenario" PATH="$REPO_ROOT/tests/mock-bin:$PATH" bash scripts/s3-assessment.sh 2>&1)"; then
        status=0
    else
        status=$?
    fi

    printf '%s\\n' "$output"

    if [[ "$status" -eq 0 ]]; then
        echo "FAIL: $scenario unexpectedly returned exit code 0." >&2
        return 1
    fi

    if ! grep -Fq "$expected_error" <<< "$output"; then
        echo "FAIL: $scenario did not report the expected error: $expected_error" >&2
        return 1
    fi

    if [[ -n "$forbidden_pass" ]] && grep -Fq "$forbidden_pass" <<< "$output"; then
        echo "FAIL: $scenario incorrectly reported a PASS: $forbidden_pass" >&2
        return 1
    fi

    echo "PASS: $scenario failed safely with exit code $status."
}

run_negative_case "malformed-inventory" "S3 bucket inventory returned malformed JSON" ""
run_negative_case "incomplete-inventory" "S3 bucket inventory returned malformed JSON" ""
run_negative_case "api-failure-inventory" "Unable to retrieve S3 buckets" ""
run_negative_case "malformed-encryption" "ERROR: Bucket Encryption - invalid JSON response" "PASS: Bucket Encryption"
run_negative_case "incomplete-encryption" "ERROR: Bucket Encryption - invalid JSON response" "PASS: Bucket Encryption"
run_negative_case "api-failure-encryption" "ERROR: Bucket Encryption - API request failed" "PASS: Bucket Encryption"

echo
echo "PASS: All S3 negative tests rejected invalid or failed API responses."

