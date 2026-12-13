#!/usr/bin/env bash

set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
MOCK_AWS="$ROOT_DIR/tests/iam-mock-bin/aws"
ASSESSMENT_SCRIPT="$ROOT_DIR/scripts/iam-assessment.sh"
TEMP_DIR="$(mktemp -d)"
trap 'rm -rf "$TEMP_DIR"' EXIT

for tool in bash jq sha256sum awk cut tr; do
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
    "groups/ApplicationDeployers/inline-ApplicationDeployersBucketLocation.json"
    "users/app-deployer/groups.json"
    "users/app-deployer/mfa-devices.json"
    "users/app-deployer/access-keys.json"
    "users/app-deployer/access-key-AKIAEXAMPLE123456-last-used.json"
    "users/app-deployer/inline-ApplicationS3Access.json"
    "roles/application-runtime/role.json"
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

# The same managed policy is attached to both app-deployer and its group.
# It must be collected once by ARN, while all three unique policies are retained.
managed_policy_count="$(find "$EVIDENCE_DIR/managed-policies" -mindepth 2 -maxdepth 2 -type f -name 'policy-metadata.json' | wc -l)"
[[ "$managed_policy_count" -eq 3 ]] || {
    echo "FAIL: expected three unique managed policies, got $managed_policy_count" >&2
    exit 1
}

for expected_arn in "arn:aws:iam::aws:policy/ReadOnlyAccess" "arn:aws:iam::123456789012:policy/ApplicationDeploymentPolicy" "arn:aws:iam::aws:policy/AmazonS3ReadOnlyAccess"; do
    matched_dir=""
    while IFS= read -r metadata_file; do
        if jq -e --arg arn "$expected_arn" '.Policy.Arn == $arn' "$metadata_file" >/dev/null; then
            matched_dir="$(dirname "$metadata_file")"
            break
        fi
    done < <(find "$EVIDENCE_DIR/managed-policies" -type f -name 'policy-metadata.json' -print)

    [[ -n "$matched_dir" && -s "$matched_dir/default-version.json" ]] || {
        echo "FAIL: metadata/default version missing for managed policy: $expected_arn" >&2
        exit 1
    }
done

jq -e '.collection_scope | index("Inline Group Policies") != null' "$EVIDENCE_DIR/collection-metadata.json" >/dev/null
[[ "$(jq '[.collection_scope[] | select(. == "Attached Group Managed Policies")] | length' "$EVIDENCE_DIR/collection-metadata.json")" -eq 1 ]] || {
    echo "FAIL: group managed policy scope must be listed exactly once" >&2
    exit 1
}

# Verify that a collection command failure is reflected in the process exit code.
mkdir -p "$TEMP_DIR/error-case"
cd "$TEMP_DIR/error-case"
if IAM_MOCK_FAIL_MATCH="iam get-account-summary" \
    PATH="$(dirname "$MOCK_AWS"):$PATH" \
    bash "$ASSESSMENT_SCRIPT" > error-run.log 2>&1; then
    cat error-run.log
    echo "FAIL: collection errors must produce a non-zero exit status" >&2
    exit 1
fi

grep -Fq "ERROR:    1" error-run.log || {
    cat error-run.log
    echo "FAIL: injected collection failure was not counted" >&2
    exit 1
}

grep -Fq "Collection completed with errors." error-run.log || {
    cat error-run.log
    echo "FAIL: collection error summary was not printed" >&2
    exit 1
}

run_negative_case() {
    local scenario="$1"
    local expected="$2"
    local case_dir="$TEMP_DIR/negative-$scenario"
    mkdir -p "$case_dir"
    (
        cd "$case_dir"
        if IAM_MOCK_SCENARIO="$scenario" \
            PATH="$(dirname "$MOCK_AWS"):$PATH" \
            bash "$ASSESSMENT_SCRIPT" > run.log 2>&1; then
            cat run.log
            echo "FAIL: IAM negative scenario '$scenario' unexpectedly succeeded" >&2
            exit 1
        fi
        grep -Fq "$expected" run.log || {
            cat run.log
            echo "FAIL: IAM negative scenario '$scenario' did not report expected error" >&2
            exit 1
        }
    )
    echo "PASS: IAM negative scenario - $scenario"
}

run_negative_case "malformed-users" "IAM Users Inventory returned invalid JSON"
run_negative_case "incomplete-users" "IAM Users Inventory returned incomplete JSON"
run_negative_case "api-failure-users" "ERROR: IAM Users Inventory"

echo "PASS: IAM syntax, baseline evidence, JSON validity, failure handling, and three negative scenarios"
