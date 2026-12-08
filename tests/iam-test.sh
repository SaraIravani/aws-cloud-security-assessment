#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MOCK_AWS="$ROOT_DIR/tests/iam-mock-bin/aws"
ASSESSMENT_SCRIPT="$ROOT_DIR/scripts/iam-assessment.sh"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

for tool in bash jq; do
    command -v "$tool" >/dev/null 2>&1 || {
        echo "FAIL: required test dependency '$tool' is missing" >&2
        exit 1
    }
done

[[ -x "$MOCK_AWS" ]] || {
    echo "FAIL: mock AWS executable is not executable: $MOCK_AWS" >&2
    exit 1
}

bash -n "$ASSESSMENT_SCRIPT"
bash -n "$MOCK_AWS"

cd "$TEMP_DIR"
if ! PATH="$(dirname "$MOCK_AWS"):$PATH" bash "$ASSESSMENT_SCRIPT" > run.log 2>&1; then
    cat run.log
    echo "FAIL: IAM evidence collection returned a non-zero status" >&2
    exit 1
fi

grep -q '^ERROR:    0$' run.log || {
    cat run.log
    echo "FAIL: expected zero collection errors" >&2
    exit 1
}

grep -q '^FINDING:  1$' run.log || {
    cat run.log
    echo "FAIL: expected exactly one simulated finding (app-deployer MFA)" >&2
    exit 1
}

EVIDENCE_DIR="$(sed -n 's/^Evidence: //p' run.log | tail -n 1)"
[[ -n "$EVIDENCE_DIR" && -d "$EVIDENCE_DIR" ]] || {
    echo "FAIL: evidence directory was not created" >&2
    exit 1
}

required_files=(
    "account-identity.json"
    "account-summary.json"
    "password-policy.json"
    "groups.json"
    "users.json"
    "roles.json"
    "collection-metadata.json"
    "groups/ApplicationDeployers/attached-policies.json"
    "groups/ApplicationDeployers/inline-policy-names.json"
    "users/app-deployer/groups.json"
    "users/app-deployer/mfa-devices.json"
    "users/app-deployer/access-keys.json"
    "users/app-deployer/access-key-AKIAEXAMPLE123456-last-used.json"
    "users/app-deployer/inline-ApplicationS3Access.json"
    "roles/application-runtime/role.json"
    "managed-policies/arn_aws_iam__aws_policy_ReadOnlyAccess/policy-metadata.json"
    "managed-policies/arn_aws_iam__aws_policy_ReadOnlyAccess/default-version.json"
)

for relative_path in "${required_files[@]}"; do
    [[ -s "$EVIDENCE_DIR/$relative_path" ]] || {
        echo "FAIL: expected evidence file missing or empty: $relative_path" >&2
        exit 1
    }
done

while IFS= read -r -d '' json_file; do
    jq -e . "$json_file" >/dev/null || {
        echo "FAIL: invalid JSON evidence: $json_file" >&2
        exit 1
    }
done < <(find "$EVIDENCE_DIR" -type f -name '*.json' -print0)

set +e
"$MOCK_AWS" iam unsupported-test-command >/dev/null 2>&1
mock_status=$?
set -e

[[ "$mock_status" -eq 252 ]] || {
    echo "FAIL: unsupported mock command should exit 252, got $mock_status" >&2
    exit 1
}

echo "PASS: IAM syntax, mock collection, expected finding count, evidence files, JSON validity, and unsupported-command handling"
