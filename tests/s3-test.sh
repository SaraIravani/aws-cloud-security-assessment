#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$REPO_ROOT"

bash -n scripts/s3-assessment.sh\nbash -n tests/mock-bin/aws\necho "Running S3 assessment against the local mock AWS CLI..."
OUTPUT="$(PATH="$REPO_ROOT/tests/mock-bin:$PATH" bash scripts/s3-assessment.sh)"
printf '%s\n' "$OUTPUT"

grep -Fq "Buckets discovered: 2" <<< "$OUTPUT"
grep -Fq "Passed checks:      5" <<< "$OUTPUT"
grep -Fq "Potential findings: 5" <<< "$OUTPUT"
grep -Fq "Informational:      0" <<< "$OUTPUT"
grep -Fq "Errors:             0" <<< "$OUTPUT"

echo "PASS: S3 mock assessment returned the expected deterministic summary."
