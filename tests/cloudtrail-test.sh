#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MOCK_DIR="$ROOT_DIR/tests/mock-bin"
ASSESSMENT_SCRIPT="$ROOT_DIR/scripts/cloudtrail-assessment.sh"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

bash -n "$ASSESSMENT_SCRIPT"
bash -n "$MOCK_DIR/aws"

echo "Running CloudTrail assessment against the local mock AWS CLI..."
if ! (cd "$TEMP_DIR" && PATH="$MOCK_DIR:$PATH" bash "$ASSESSMENT_SCRIPT") > "$TEMP_DIR/baseline.log" 2>&1; then
    cat "$TEMP_DIR/baseline.log"
    echo "FAIL: CloudTrail baseline assessment failed" >&2
    exit 1
fi
cat "$TEMP_DIR/baseline.log"

grep -Fq "Discovered Trails: 2" "$TEMP_DIR/baseline.log"
grep -Fq "PASS: 12" "$TEMP_DIR/baseline.log"
grep -Fq "FINDING: 6" "$TEMP_DIR/baseline.log"
grep -Fq "INFO: 0" "$TEMP_DIR/baseline.log"
grep -Fq "TOTAL CONTROLS: 18" "$TEMP_DIR/baseline.log"

run_negative_case() {
    local scenario="$1"
    local expected="$2"
    local case_dir="$TEMP_DIR/negative-$scenario"
    mkdir -p "$case_dir"

    if (cd "$case_dir" && CT_MOCK_SCENARIO="$scenario" PATH="$MOCK_DIR:$PATH" \
        bash "$ASSESSMENT_SCRIPT") > "$case_dir/run.log" 2>&1; then
        cat "$case_dir/run.log"
        echo "FAIL: CloudTrail negative scenario '$scenario' unexpectedly succeeded" >&2
        exit 1
    fi

    grep -Fq "$expected" "$case_dir/run.log" || {
        cat "$case_dir/run.log"
        echo "FAIL: CloudTrail negative scenario '$scenario' did not report expected error" >&2
        exit 1
    }

    echo "PASS: CloudTrail negative scenario - $scenario"
}

run_negative_case "malformed-trails" "returned invalid or incomplete JSON"
run_negative_case "incomplete-trails" "returned invalid or incomplete JSON"
run_negative_case "api-failure-trails" "trail discovery API call failed"

echo "PASS: CloudTrail baseline and three negative scenarios"
