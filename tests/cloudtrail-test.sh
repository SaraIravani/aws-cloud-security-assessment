#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

echo "Running CloudTrail assessment against the local mock AWS CLI..."
OUTPUT="$(PATH="$REPO_ROOT/tests/mock-bin:$PATH" bash scripts/cloudtrail-assessment.sh)"
printf '%s\n' "$OUTPUT"

grep -Fq "Discovered Trails: 2" <<< "$OUTPUT"
grep -Fq "PASS: 12" <<< "$OUTPUT"
grep -Fq "FINDING: 6" <<< "$OUTPUT"
grep -Fq "INFO: 0" <<< "$OUTPUT"
grep -Fq "TOTAL CONTROLS: 18" <<< "$OUTPUT"

echo "PASS: CloudTrail mock assessment returned the expected deterministic summary."
