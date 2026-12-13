#!/usr/bin/env bash

set -uo pipefail

TIMESTAMP=$(date -u +%Y%m%dT%H%M%SZ)
OUTPUT_DIR="evidence/iam/$TIMESTAMP"

mkdir -p "$OUTPUT_DIR"

PASS_COUNT=0
FINDING_COUNT=0
INFO_COUNT=0
ERROR_COUNT=0

echo "=========================================="
echo " CloudNova IAM Evidence Collection"
echo "=========================================="
echo "Collection time (UTC): $TIMESTAMP"
echo "Output directory: $OUTPUT_DIR"
echo

for tool in aws jq sha256sum awk cut tr; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Required tool '$tool' is not installed."
        exit 1
    fi
done

capture() {
    local label="$1"
    local output_file="$2"
    shift 2

    local error_file="${output_file%.json}-error.txt"

    echo "[COLLECT] $label"

    if "$@" --output json > "$output_file" 2> "$error_file"; then
        # A successful CLI exit is not sufficient: retain evidence only when
        # the response is valid JSON that downstream jq checks can parse.
        if ! jq -e . "$output_file" >/dev/null 2>&1; then
            echo "ERROR: $label returned invalid JSON"
            printf '%s\n' "The command succeeded but its output was not valid JSON." > "$error_file"
            ((ERROR_COUNT+=1))
            return 1
        fi

        local shape_filter=""
        case "$label" in
            "AWS Account Identity") shape_filter='type == "object" and (.Account | type == "string" and length > 0) and (.Arn | type == "string" and length > 0)' ;;
            "IAM Account Summary") shape_filter='type == "object" and (.SummaryMap | type == "object")' ;;
            "IAM Groups Inventory") shape_filter='type == "object" and (.Groups | type == "array")' ;;
            "IAM Users Inventory") shape_filter='type == "object" and (.Users | type == "array")' ;;
            "IAM Roles Inventory") shape_filter='type == "object" and (.Roles | type == "array")' ;;
        esac

        if [[ -n "$shape_filter" ]] && ! jq -e "$shape_filter" "$output_file" >/dev/null 2>&1; then
            echo "ERROR: $label returned incomplete JSON (required response fields are missing)"
            printf '%s\n' "The command succeeded but required response fields were missing or had invalid types." > "$error_file"
            ((ERROR_COUNT+=1))
            return 1
        fi

        rm -f "$error_file"
        echo "PASS: $label"
        ((PASS_COUNT+=1))
        return 0
    else
        echo "ERROR: $label"
        ((ERROR_COUNT+=1))
        return 1
    fi
}

# Managed policies are collected once per unique ARN, even when attached
# to more than one IAM identity.
declare -A COLLECTED_MANAGED_POLICIES=()

collect_managed_policy() {
    local policy_arn="$1"
    local policy_dir safe_arn version_id

    [[ -n "$policy_arn" ]] || return 0

    if [[ -n "${COLLECTED_MANAGED_POLICIES[$policy_arn]:-}" ]]; then
        echo "INFO: Managed policy already collected: $policy_arn"
        return 0
    fi

    safe_arn="$(printf '%s' "$policy_arn" | tr -c 'A-Za-z0-9_.-' '_' | cut -c1-80)-$(printf '%s' "$policy_arn" | sha256sum | awk '{print $1}')"
    policy_dir="$OUTPUT_DIR/managed-policies/$safe_arn"
    mkdir -p "$policy_dir"

    echo
    echo "[POLICY] $policy_arn"

    if ! capture \
        "Managed Policy Metadata - $policy_arn" \
        "$policy_dir/policy-metadata.json" \
        aws iam get-policy --policy-arn "$policy_arn"; then
        return 1
    fi

    version_id=$(jq -r '.Policy.DefaultVersionId // empty' "$policy_dir/policy-metadata.json")

    if [[ -z "$version_id" ]]; then
        echo "ERROR: DefaultVersionId missing for managed policy: $policy_arn"
        ((ERROR_COUNT+=1))
        return 1
    fi

    if ! capture \
        "Managed Policy Default Version - $policy_arn ($version_id)" \
        "$policy_dir/default-version.json" \
        aws iam get-policy-version \
            --policy-arn "$policy_arn" \
            --version-id "$version_id"; then
        return 1
    fi

    COLLECTED_MANAGED_POLICIES["$policy_arn"]=1
    echo "INFO: Managed policy metadata and default version collected."
    return 0
}

# 1. AWS Account Identity
capture \
    "AWS Account Identity" \
    "$OUTPUT_DIR/account-identity.json" \
    aws sts get-caller-identity

# 2. IAM Account Summary
capture \
    "IAM Account Summary" \
    "$OUTPUT_DIR/account-summary.json" \
    aws iam get-account-summary

# 3. Account Password Policy
echo "[COLLECT] Account Password Policy"

if aws iam get-account-password-policy \
    --output json \
    > "$OUTPUT_DIR/password-policy.json" \
    2> "$OUTPUT_DIR/password-policy-error.txt"; then

    if jq -e . "$OUTPUT_DIR/password-policy.json" >/dev/null 2>&1; then
        rm -f "$OUTPUT_DIR/password-policy-error.txt"
        echo "PASS: Account Password Policy retrieved"
        ((PASS_COUNT+=1))
    else
        echo "ERROR: Account Password Policy returned invalid JSON"
        printf '%s\n' "The command succeeded but its output was not valid JSON." \
            > "$OUTPUT_DIR/password-policy-error.txt"
        ((ERROR_COUNT+=1))
    fi
else
    if grep -q "NoSuchEntity" "$OUTPUT_DIR/password-policy-error.txt"; then
        echo "FINDING: No account password policy configured"
        ((FINDING_COUNT+=1))
    else
        echo "ERROR: Could not retrieve Account Password Policy"
        ((ERROR_COUNT+=1))
    fi
fi


# 3.1 IAM Groups Inventory
IAM_GROUPS=()
if capture \
    "IAM Groups Inventory" \
    "$OUTPUT_DIR/groups.json" \
    aws iam list-groups; then

    mapfile -t IAM_GROUPS < <(
        jq -r '.Groups[]?.GroupName' "$OUTPUT_DIR/groups.json"
    )

    echo "Discovered IAM Groups: ${#IAM_GROUPS[@]}"
fi

# 3.2 IAM Group Policies
# Collect both managed and inline policies for every discovered group.
for group in "${IAM_GROUPS[@]}"; do

    GROUP_DIR="$OUTPUT_DIR/groups/$group"
    mkdir -p "$GROUP_DIR"

    echo
    echo "------------------------------------------"
    echo "Group: $group"
    echo "------------------------------------------"

    # 3.2.1 Attached Group Managed Policies
    if capture \
        "Attached Group Policies - $group" \
        "$GROUP_DIR/attached-policies.json" \
        aws iam list-attached-group-policies --group-name "$group"; then

        mapfile -t GROUP_MANAGED_POLICY_ARNS < <(
            jq -r '.AttachedPolicies[]?.PolicyArn' "$GROUP_DIR/attached-policies.json"
        )

        for policy_arn in "${GROUP_MANAGED_POLICY_ARNS[@]}"; do
            collect_managed_policy "$policy_arn"
        done
    fi

    # 3.2.2 Group Inline Policy Names and Documents
    if capture \
        "Group Inline Policy Names - $group" \
        "$GROUP_DIR/inline-policy-names.json" \
        aws iam list-group-policies --group-name "$group"; then

        mapfile -t GROUP_POLICIES < <(
            jq -r '.PolicyNames[]?' "$GROUP_DIR/inline-policy-names.json"
        )

        for policy in "${GROUP_POLICIES[@]}"; do
            capture \
                "Group Inline Policy - $policy" \
                "$GROUP_DIR/inline-$policy.json" \
                aws iam get-group-policy \
                    --group-name "$group" \
                    --policy-name "$policy"
        done
    fi
done


# 4. IAM Users
if ! capture \
    "IAM Users Inventory" \
    "$OUTPUT_DIR/users.json" \
    aws iam list-users; then
    echo "ERROR: Cannot continue user-level evidence collection."
else

    mapfile -t USERS < <(
        jq -r '.Users[]?.UserName' "$OUTPUT_DIR/users.json"
    )

    for user in "${USERS[@]}"; do

        USER_DIR="$OUTPUT_DIR/users/$user"
        mkdir -p "$USER_DIR"

        echo
        echo "------------------------------------------"
        echo "User: $user"
        echo "------------------------------------------"


        # 4.0 User Group Membership
        if capture \
            "Group Membership - $user" \
            "$USER_DIR/groups.json" \
            aws iam list-groups-for-user --user-name "$user"; then

            GROUP_COUNT=$(jq '.Groups | length' "$USER_DIR/groups.json")

            if [[ "$GROUP_COUNT" -eq 0 ]]; then
                echo "INFO: User $user is not a member of any IAM Group"
                ((INFO_COUNT+=1))
            else
                echo "INFO: User $user belongs to $GROUP_COUNT IAM Group(s)"
            fi
        fi


        # 4.1 MFA Devices
        if capture \
            "MFA Devices - $user" \
            "$USER_DIR/mfa-devices.json" \
            aws iam list-mfa-devices --user-name "$user"; then

            MFA_COUNT=$(jq '.MFADevices | length' "$USER_DIR/mfa-devices.json")

            if [[ "$MFA_COUNT" -eq 0 ]]; then
                echo "FINDING: No MFA device registered for $user"
                ((FINDING_COUNT+=1))
            else
                echo "PASS: MFA device registered for $user"
            fi
        fi

        # 4.2 Access Keys
        if capture \
            "Access Keys - $user" \
            "$USER_DIR/access-keys.json" \
            aws iam list-access-keys --user-name "$user"; then

            mapfile -t ACCESS_KEYS < <(
                jq -r '.AccessKeyMetadata[]?.AccessKeyId' \
                    "$USER_DIR/access-keys.json"
            )

            if [[ "${#ACCESS_KEYS[@]}" -eq 0 ]]; then
                echo "INFO: No IAM access keys found for $user"
                ((INFO_COUNT+=1))
            fi

            for key in "${ACCESS_KEYS[@]}"; do
                capture \
                    "Access Key Last Used - $key" \
                    "$USER_DIR/access-key-${key}-last-used.json" \
                    aws iam get-access-key-last-used \
                    --access-key-id "$key"
            done
        fi

        # 4.3 Attached User Policies
        if capture \
            "Attached User Policies - $user" \
            "$USER_DIR/attached-policies.json" \
            aws iam list-attached-user-policies --user-name "$user"; then
            mapfile -t USER_MANAGED_POLICY_ARNS < <(
                jq -r '.AttachedPolicies[]?.PolicyArn' "$USER_DIR/attached-policies.json"
            )

            for policy_arn in "${USER_MANAGED_POLICY_ARNS[@]}"; do
                collect_managed_policy "$policy_arn"
            done
        fi

        # 4.4 Inline User Policies
        if capture \
            "Inline User Policy Names - $user" \
            "$USER_DIR/inline-policy-names.json" \
            aws iam list-user-policies --user-name "$user"; then

            mapfile -t USER_POLICIES < <(
                jq -r '.PolicyNames[]?' "$USER_DIR/inline-policy-names.json"
            )

            for policy in "${USER_POLICIES[@]}"; do
                capture \
                    "Inline User Policy - $policy" \
                    "$USER_DIR/inline-${policy}.json" \
                    aws iam get-user-policy \
                    --user-name "$user" \
                    --policy-name "$policy"
            done
        fi
    done
fi

# 5. IAM Roles
if capture \
    "IAM Roles Inventory" \
    "$OUTPUT_DIR/roles.json" \
    aws iam list-roles; then

    mapfile -t ROLES < <(
        jq -r '.Roles[]?.RoleName' "$OUTPUT_DIR/roles.json"
    )

    for role in "${ROLES[@]}"; do

        ROLE_DIR="$OUTPUT_DIR/roles/$role"
        mkdir -p "$ROLE_DIR"

        echo
        echo "------------------------------------------"
        echo "Role: $role"
        echo "------------------------------------------"

        # 5.1 Role Details and Trust Policy
        capture \
            "Role Details and Trust Policy - $role" \
            "$ROLE_DIR/role.json" \
            aws iam get-role --role-name "$role"

        # 5.2 Attached Role Policies
        if capture \
            "Attached Role Policies - $role" \
            "$ROLE_DIR/attached-policies.json" \
            aws iam list-attached-role-policies --role-name "$role"; then
            mapfile -t ROLE_MANAGED_POLICY_ARNS < <(
                jq -r '.AttachedPolicies[]?.PolicyArn' "$ROLE_DIR/attached-policies.json"
            )

            for policy_arn in "${ROLE_MANAGED_POLICY_ARNS[@]}"; do
                collect_managed_policy "$policy_arn"
            done
        fi

        # 5.3 Inline Role Policies
        if capture \
            "Inline Role Policy Names - $role" \
            "$ROLE_DIR/inline-policy-names.json" \
            aws iam list-role-policies --role-name "$role"; then

            mapfile -t ROLE_POLICIES < <(
                jq -r '.PolicyNames[]?' "$ROLE_DIR/inline-policy-names.json"
            )

            for policy in "${ROLE_POLICIES[@]}"; do
                capture \
                    "Inline Role Policy - $policy" \
                    "$ROLE_DIR/inline-${policy}.json" \
                    aws iam get-role-policy \
                    --role-name "$role" \
                    --policy-name "$policy"
            done
        fi
    done
fi

# 6. Collection Metadata
cat > "$OUTPUT_DIR/collection-metadata.json" <<META
{
  "assessment": "CloudNova IAM Evidence Collection",
  "collection_timestamp_utc": "$TIMESTAMP",
  "evidence_type": "SIMULATED",
  "source": "Mock AWS CLI",
  "audit_period_months": 6,
  "collection_scope": [
    "AWS Account Identity",
    "IAM Account Summary",
    "Account Password Policy",
    "IAM Users",
    "IAM Groups",
    "User Group Membership",
    "Attached Group Managed Policies",
    "Group Inline Policy Names and Documents",
    "MFA Devices",
    "Access Keys",
    "Access Key Last Used",
    "Attached User Policies",
    "Attached Role Policies",
    "Managed Policy Metadata and Default-Version Documents",
    "Inline User Policies",
    "Inline Group Policies",
    "IAM Roles",
    "Role Trust Policies",
    "Inline Role Policies"
  ],
  "limitation": "This collection represents a simulated point-in-time snapshot. It does not establish historical control operation over the six-month audit period."
}
META

# 7. Summary
echo
echo "=========================================="
echo " IAM Evidence Collection Summary"
echo "=========================================="
echo "PASS:     $PASS_COUNT"
echo "FINDING:  $FINDING_COUNT"
echo "INFO:     $INFO_COUNT"
echo "ERROR:    $ERROR_COUNT"
echo "Evidence: $OUTPUT_DIR"
echo
if jq -e . "$OUTPUT_DIR/collection-metadata.json" >/dev/null 2>&1; then
    echo "Collection metadata: valid JSON"
else
    echo "ERROR: Collection metadata is invalid JSON"
    ((ERROR_COUNT+=1))
fi

if [[ "$ERROR_COUNT" -gt 0 ]]; then
    echo "Collection completed with errors."
    echo "Review the corresponding *-error.txt files before using this evidence."
    echo "Note: Collection success does not mean SOC 2 compliance."
    exit 1
fi

echo "Collection completed successfully."
echo "Note: Collection success does not mean SOC 2 compliance."
