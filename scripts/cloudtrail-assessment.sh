
#!/usr/bin/env bash

set -uo pipefail

# ==================================================
# AWS CLOUDTRAIL SECURITY ASSESSMENT
# ==================================================

REGION="${AWS_REGION:-ca-central-1}"

OUTPUT_DIR="evidence/cloudtrail/$(date -u +%Y%m%dT%H%M%SZ)"

mkdir -p "$OUTPUT_DIR"

echo "=========================================="
echo " AWS CLOUDTRAIL SECURITY ASSESSMENT"
echo "=========================================="

echo "AWS Region: $REGION"
echo "Assessment Time: $(date -u +"%Y-%m-%d %H:%M:%S UTC")"


# ==================================================
# STEP 1: TRAIL DISCOVERY
# CATEGORY: RESOURCE DISCOVERY
# PURPOSE: Identify CloudTrail trails.
# EVIDENCE: trails.json
# AWS API: cloudtrail list-trails
# ==================================================

echo
echo "[1] TRAIL DISCOVERY"
echo "Discovering CloudTrail trails..."

if ! aws cloudtrail list-trails \
    --region "$REGION" \
    --output json \
    > "$OUTPUT_DIR/trails.json"; then
    echo "ERROR: CloudTrail trail discovery API call failed."
    exit 1
fi

if ! jq -e . "$OUTPUT_DIR/trails.json" >/dev/null 2>&1; then
    echo "ERROR: CloudTrail trail discovery returned invalid JSON."
    exit 1
fi

if ! jq -e 'type == "object" and (.Trails | type == "array")' \
    "$OUTPUT_DIR/trails.json" >/dev/null 2>&1; then
    echo "ERROR: CloudTrail trail discovery returned incomplete JSON (expected Trails array)."
    exit 1
fi


# ==================================================
# STEP 2: TRAIL CONFIGURATION
# CATEGORY: CONFIGURATION COLLECTION
# PURPOSE: Retrieve trail configuration details.
# EVIDENCE: trail-details.json
# AWS API: cloudtrail describe-trails
# ==================================================

echo
echo "[2] TRAIL CONFIGURATION"
echo "Retrieving CloudTrail configuration details..."

mapfile -t TRAIL_ARNS < <(
    jq -r '.Trails[].TrailARN' "$OUTPUT_DIR/trails.json"
)

if [ "${#TRAIL_ARNS[@]}" -eq 0 ]; then
    echo "No CloudTrail trails found."
    exit 0
fi

if ! aws cloudtrail describe-trails \
    --trail-name-list "${TRAIL_ARNS[@]}" \
    --region "$REGION" \
    --output json \
    > "$OUTPUT_DIR/trail-details.json"; then
    echo "ERROR: CloudTrail describe-trails API call failed."
    exit 1
fi

if ! jq -e '
    type == "object" and
    (.trailList | type == "array") and
    all(.trailList[];
        (.Name | type == "string" and length > 0) and
        (.TrailARN | type == "string" and length > 0) and
        (.HomeRegion | type == "string" and length > 0) and
        (.IsMultiRegionTrail | type == "boolean")
    )
' "$OUTPUT_DIR/trail-details.json" >/dev/null 2>&1; then
    echo "ERROR: CloudTrail trail details returned invalid or incomplete JSON (required trailList fields are missing)."
    exit 1
fi

echo "Trail configuration saved."


# ==================================================
# STEP 3: CLOUDTRAIL INVENTORY REPORT
# CATEGORY: RESOURCE INVENTORY
# PURPOSE: Review trail names, home regions,
#          and multi-region configuration.
# EVIDENCE: trail-details.json
# ==================================================

echo
echo "[3] CLOUDTRAIL INVENTORY REPORT"

printf "%-28s %-18s %-15s\n" \
    "TRAIL NAME" "HOME REGION" "MULTI-REGION"

printf "%-28s %-18s %-15s\n" \
    "----------------------------" \
    "------------------" \
    "---------------"

jq -r '
    .trailList[] |
    [
        .Name,
        .HomeRegion,
        (if .IsMultiRegionTrail then "Yes" else "No" end)
    ] |
    @tsv
' "$OUTPUT_DIR/trail-details.json" |
while IFS=$'\t' read -r name region multi_region; do
    printf "%-28s %-18s %-15s\n" \
        "$name" "$region" "$multi_region"
done


# ==================================================
# STEP 4: CLOUDTRAIL LOGGING STATUS
# CATEGORY: LOGGING MONITORING
# PURPOSE: Verify whether each trail is logging
#          and review its latest delivery timestamp.
# EVIDENCE: <trail-name>-status.json
# AWS API: cloudtrail get-trail-status
# ==================================================

echo
echo "[4] CLOUDTRAIL LOGGING STATUS"
echo "Checking logging status for each trail..."

printf "%-28s %-18s %-25s\n" \
    "TRAIL NAME" "LOGGING STATUS" "LAST DELIVERY"

printf "%-28s %-18s %-25s\n" \
    "----------------------------" \
    "------------------" \
    "-------------------------"

while IFS=$'\t' read -r trail_arn trail_name; do

    STATUS_FILE="$OUTPUT_DIR/${trail_name}-status.json"

    aws cloudtrail get-trail-status \
        --name "$trail_arn" \
        --region "$REGION" \
        --output json \
        > "$STATUS_FILE" || exit 1

    IS_LOGGING=$(jq -r '.IsLogging' "$STATUS_FILE")

    LAST_DELIVERY=$(jq -r \
        '.LatestDeliveryTime // "Never"' "$STATUS_FILE")

    if [[ "$IS_LOGGING" == "true" ]]; then
        LOGGING_STATUS="Active"
    else
        LOGGING_STATUS="Inactive"
    fi

    printf "%-28s %-18s %-25s\n" \
        "$trail_name" "$LOGGING_STATUS" "$LAST_DELIVERY"

done < <(
    jq -r '.trailList[] | [.TrailARN, .Name] | @tsv' \
        "$OUTPUT_DIR/trail-details.json"
)


# ==================================================
# STEP 5: MANAGEMENT EVENTS ASSESSMENT
# CATEGORY: EVENT MONITORING
# PURPOSE: Verify whether management events
#          are enabled for each CloudTrail trail.
# EVIDENCE: <trail-name>-selectors.json
# AWS API: cloudtrail get-event-selectors
# ==================================================

echo
echo "[5] MANAGEMENT EVENTS ASSESSMENT"
echo "Checking Management Events configuration..."

printf "%-28s %-22s %-18s\n" \
    "TRAIL NAME" "MANAGEMENT EVENTS" "READ/WRITE"

printf "%-28s %-22s %-18s\n" \
    "----------------------------" \
    "----------------------" \
    "------------------"

while IFS=$'\t' read -r trail_arn trail_name; do

    SELECTORS_FILE="$OUTPUT_DIR/${trail_name}-selectors.json"

    aws cloudtrail get-event-selectors \
        --trail-name "$trail_arn" \
        --region "$REGION" \
        --output json \
        > "$SELECTORS_FILE" || exit 1

    MANAGEMENT_EVENTS=$(jq -r '
        if (.EventSelectors // []) | length == 0 then
            "Not configured"
        elif any(.EventSelectors[]; .IncludeManagementEvents == true) then
            "Enabled"
        else
            "Disabled"
        end
    ' "$SELECTORS_FILE")

    READ_WRITE=$(jq -r '
        [.EventSelectors[]?.ReadWriteType] |
        unique |
        if length == 0 then "Not configured"
        else join(", ")
        end
    ' "$SELECTORS_FILE")

    printf "%-28s %-22s %-18s\n" \
        "$trail_name" "$MANAGEMENT_EVENTS" "$READ_WRITE"

done < <(
    jq -r '.trailList[] | [.TrailARN, .Name] | @tsv' \
        "$OUTPUT_DIR/trail-details.json"
)


# ==================================================
# STEP 6: LOG FILE VALIDATION ASSESSMENT
# CATEGORY: LOG INTEGRITY
# PURPOSE: Verify whether CloudTrail log file
#          validation is enabled for each trail.
# EVIDENCE: trail-details.json
# AWS API: cloudtrail describe-trails
# ==================================================

echo
echo "[6] LOG FILE VALIDATION ASSESSMENT"
echo "Checking CloudTrail log file validation..."

printf "%-28s %-25s\n" \
    "TRAIL NAME" "LOG FILE VALIDATION"

printf "%-28s %-25s\n" \
    "----------------------------" \
    "-------------------------"

jq -r '
    .trailList[] |
    [
        .Name,
        (
            if .LogFileValidationEnabled == true then
                "Enabled"
            else
                "Disabled"
            end
        )
    ] |
    @tsv
' "$OUTPUT_DIR/trail-details.json" |
while IFS=$'\t' read -r trail_name validation_status; do

    printf "%-28s %-25s\n" \
        "$trail_name" "$validation_status"

done


# ==================================================
# STEP 7: KMS ENCRYPTION ASSESSMENT
# CATEGORY: ENCRYPTION AT REST
# PURPOSE: Verify whether a KMS key is configured
#          for CloudTrail log file encryption.
# EVIDENCE: trail-details.json
# AWS API: cloudtrail describe-trails
# ==================================================

echo
echo "[7] KMS ENCRYPTION ASSESSMENT"
echo "Checking CloudTrail KMS encryption configuration..."

printf "%-28s %-25s\n" \
    "TRAIL NAME" "KMS ENCRYPTION"

printf "%-28s %-25s\n" \
    "----------------------------" \
    "-------------------------"

jq -r '
    .trailList[] |
    [
        .Name,
        (
            if (.KmsKeyId // "") != "" then
                "Configured"
            else
                "Not configured"
            end
        )
    ] |
    @tsv
' "$OUTPUT_DIR/trail-details.json" |
while IFS=$'\t' read -r trail_name kms_status; do

    printf "%-28s %-25s\n" \
        "$trail_name" "$kms_status"

done


# ==================================================
# STEP 8: S3 DESTINATION BUCKET ASSESSMENT
# CATEGORY: LOG STORAGE CONFIGURATION
# PURPOSE: Verify whether an S3 destination bucket
#          is configured for each CloudTrail trail.
# EVIDENCE: trail-details.json
# AWS API: cloudtrail describe-trails
# ==================================================

echo
echo "[8] S3 DESTINATION BUCKET ASSESSMENT"
echo "Checking CloudTrail S3 destination..."

printf "%-28s %-35s %-20s\n" \
    "TRAIL NAME" "S3 BUCKET" "DESTINATION STATUS"

printf "%-28s %-35s %-20s\n" \
    "----------------------------" \
    "-----------------------------------" \
    "--------------------"

jq -r '
    .trailList[] |
    [
        .Name,
        (.S3BucketName // "Not configured"),
        (
            if (.S3BucketName // "") != "" then
                "Configured"
            else
                "Not configured"
            end
        )
    ] |
    @tsv
' "$OUTPUT_DIR/trail-details.json" |
while IFS=$'\t' read -r trail_name bucket_name destination_status; do

    printf "%-28s %-35s %-20s\n" \
        "$trail_name" "$bucket_name" "$destination_status"

done


# ==================================================
# STEP 9: S3 PUBLIC ACCESS BLOCK ASSESSMENT
# CATEGORY: S3 PUBLIC ACCESS SECURITY
# PURPOSE: Check whether all four S3 Public Access
#          Block settings are enabled for each
#          CloudTrail destination bucket.
# EVIDENCE: <bucket-name>-public-access.json
# AWS API: s3api get-public-access-block
# ==================================================

echo
echo "[9] S3 PUBLIC ACCESS BLOCK ASSESSMENT"
echo "Checking S3 Public Access Block settings..."

printf "%-28s %-25s %-18s\n" \
    "TRAIL NAME" "S3 BUCKET" "PUBLIC ACCESS"

printf "%-28s %-25s %-18s\n" \
    "----------------------------" \
    "-------------------------" \
    "------------------"

while IFS=$'\t' read -r trail_name bucket_name; do

    if [[ -z "$bucket_name" || "$bucket_name" == "null" ]]; then
        printf "%-28s %-25s %-18s\n" \
            "$trail_name" "Not configured" "Not configured"
        continue
    fi

    PUBLIC_ACCESS_FILE="$OUTPUT_DIR/${bucket_name}-public-access.json"

    if aws s3api get-public-access-block \
        --bucket "$bucket_name" \
        --region "$REGION" \
        --output json \
        > "$PUBLIC_ACCESS_FILE" 2>/dev/null; then

        PUBLIC_ACCESS_STATUS=$(jq -r '
            .PublicAccessBlockConfiguration as $p |
            if (
                $p.BlockPublicAcls == true and
                $p.IgnorePublicAcls == true and
                $p.BlockPublicPolicy == true and
                $p.RestrictPublicBuckets == true
            ) then
                "Protected"
            else
                "Finding"
            end
        ' "$PUBLIC_ACCESS_FILE")

    else
        PUBLIC_ACCESS_STATUS="Not configured"
        echo "Public Access Block not found for bucket: $bucket_name"
    fi

    printf "%-28s %-25s %-18s\n" \
        "$trail_name" "$bucket_name" "$PUBLIC_ACCESS_STATUS"

done < <(
    jq -r '
        .trailList[] |
        [.Name, (.S3BucketName // "Not configured")] |
        @tsv
    ' "$OUTPUT_DIR/trail-details.json"
)
# ==========================================
# STEP 10: S3 BUCKET POLICY PUBLIC ACCESS
# ==========================================

echo
echo "=========================================="
echo " STEP 10: S3 BUCKET POLICY"
echo "=========================================="

# Purpose:
# Check whether the S3 bucket policy allows public access.
#
# AWS API:
# s3api get-bucket-policy-status
#
# Evidence:
# Save the policy status for each bucket.

jq -r '.trailList[] | [.Name, .S3BucketName] | @tsv' \
    "$OUTPUT_DIR/trail-details.json" |
while IFS=$'\t' read -r trail_name bucket_name; do

    echo
    echo "Trail: $trail_name"
    echo "Bucket: $bucket_name"

    evidence_file="${OUTPUT_DIR}/${bucket_name}-policy-status.json"

    if policy_status=$(aws s3api get-bucket-policy-status \
        --bucket "$bucket_name" \
        --region "$REGION" \
        --output json 2>/dev/null); then

        echo "$policy_status" > "$evidence_file"

        is_public=$(echo "$policy_status" | jq -r \
            '.PolicyStatus.IsPublic // false')

        if [[ "$is_public" == "false" ]]; then
            echo "PASS: Bucket policy is not public."
        else
            echo "FINDING: Bucket policy allows public access."
        fi

    else
        echo "INFO: Bucket policy status is unavailable."
        echo "INFO: Bucket may not have a bucket policy."
    fi

done


# ==========================================
# STEP 11: CLOUDTRAIL DATA EVENTS
# ==========================================

echo
echo "=========================================="
echo " STEP 11: CLOUDTRAIL DATA EVENTS"
echo "=========================================="

# Check whether CloudTrail records S3 object data events.
# Save event selectors as local mock evidence.

while IFS= read -r trail_json; do

    trail_name=$(echo "$trail_json" | jq -r '.Name')
    home_region=$(echo "$trail_json" | jq -r '.HomeRegion')

    echo
    echo "Trail: $trail_name"
    echo "Region: $home_region"

    evidence_file="${OUTPUT_DIR}/${trail_name}-data-events.json"

    if selectors=$(aws cloudtrail get-event-selectors \
        --trail-name "$trail_name" \
        --region "$home_region" \
        --output json 2>/dev/null); then

        echo "$selectors" > "$evidence_file"

        s3_data_events=$(echo "$selectors" | jq -r '
            [
                (.EventSelectors[]?.DataResources[]?.Type),
                (
                    .AdvancedEventSelectors[]?.FieldSelectors[]?
                    | select(.Field == "resources.type")
                    | .Equals[]?
                )
            ]
            | map(select(. == "AWS::S3::Object"))
            | length
        ')

        if [[ "$s3_data_events" -gt 0 ]]; then
            echo "PASS: S3 Data Events are configured."
        else
            echo "FINDING: S3 Data Events are not configured."
        fi

    else
        echo "ERROR: Unable to retrieve event selectors."
    fi

done < <(
    jq -c '.trailList[]' "$OUTPUT_DIR/trail-details.json"
)


# ==================================================
# STEP 12: FINAL SECURITY SUMMARY
# ==================================================

echo
echo "=========================================="
echo " STEP 12: FINAL SECURITY SUMMARY"
echo "=========================================="

REPORT_FILE="${OUTPUT_DIR}/final-security-summary.md"

PASS_COUNT=0
FINDING_COUNT=0
INFO_COUNT=0

TRAIL_COUNT=$(jq '.trailList | length' "$OUTPUT_DIR/trail-details.json")

# ------------------------------------------
# Function: Record Control
# ------------------------------------------

record_control() {

    local trail_name="$1"
    local control_name="$2"
    local status="$3"
    local details="$4"

    case "$status" in
        PASS)
            PASS_COUNT=$((PASS_COUNT + 1))
            ;;
        FINDING)
            FINDING_COUNT=$((FINDING_COUNT + 1))
            ;;
        INFO)
            INFO_COUNT=$((INFO_COUNT + 1))
            ;;
    esac

    printf '| %s | %s | %s | %s |\n' \
        "$trail_name" "$control_name" "$status" "$details" \
        >> "$REPORT_FILE"
}

# ------------------------------------------
# Report Header
# ------------------------------------------

cat > "$REPORT_FILE" <<EOF
# AWS Cloud Security Assessment

## Final CloudTrail Security Report

Assessment Type: MOCK ASSESSMENT

Region: $REGION

Date: $(date -u +"%Y-%m-%d %H:%M:%S UTC")

Discovered Trails: $TRAIL_COUNT

This report is generated using local Mock AWS CLI responses.
It does not represent a real AWS security assessment.

## Assessment Scope

Steps 1 and 3 provide trail discovery and inventory information.
The following 9 security controls are evaluated for each trail.

## Detailed Security Results

| Trail | Security Control | Status | Details |
|---|---|---|---|
EOF

# ------------------------------------------
# Process Every Trail
# ------------------------------------------

while IFS= read -r trail_json; do

    trail_name=$(echo "$trail_json" | jq -r '.Name')
    home_region=$(echo "$trail_json" | jq -r '.HomeRegion')
    bucket_name=$(echo "$trail_json" | jq -r '.S3BucketName // empty')

    echo
    echo "------------------------------------------"
    echo "Trail: $trail_name"
    echo "------------------------------------------"

    # --------------------------------------
    # CONTROL 1: Multi-Region Configuration
    # --------------------------------------

    multi_region=$(echo "$trail_json" | jq -r '.IsMultiRegionTrail')

    if [[ "$multi_region" == "true" ]]; then
        record_control "$trail_name" \
            "Multi-Region Configuration" \
            "PASS" \
            "Multi-region trail enabled"
    else
        record_control "$trail_name" \
            "Multi-Region Configuration" \
            "FINDING" \
            "Multi-region trail is disabled"
    fi

    # --------------------------------------
    # CONTROL 2: Logging Status
    # --------------------------------------

    status_file="${OUTPUT_DIR}/${trail_name}-status.json"

    if [[ -f "$status_file" ]]; then

        is_logging=$(jq -r '.IsLogging // false' "$status_file")

        if [[ "$is_logging" == "true" ]]; then
            record_control "$trail_name" \
                "Logging Status" \
                "PASS" \
                "Trail logging is enabled"
        else
            record_control "$trail_name" \
                "Logging Status" \
                "FINDING" \
                "Trail logging is disabled"
        fi

    else
        record_control "$trail_name" \
            "Logging Status" \
            "INFO" \
            "Logging evidence unavailable"
    fi

    # --------------------------------------
    # CONTROL 3: Management Events
    # --------------------------------------

    selectors_file="${OUTPUT_DIR}/${trail_name}-selectors.json"

    if [[ -f "$selectors_file" ]]; then

        management_events=$(jq -r '
            (
                [
                    .EventSelectors[]?
                    | select(.IncludeManagementEvents == true)
                ] | length
            ) > 0
            or
            (
                [
                    .AdvancedEventSelectors[]?
                    | select(
                        any(
                            .FieldSelectors[]?;
                            .Field == "eventCategory"
                            and (.Equals | index("Management")) != null
                        )
                    )
                ] | length
            ) > 0
        ' "$selectors_file")

        if [[ "$management_events" == "true" ]]; then
            record_control "$trail_name" \
                "Management Events" \
                "PASS" \
                "Management events are enabled"
        else
            record_control "$trail_name" \
                "Management Events" \
                "FINDING" \
                "Management events are not enabled"
        fi

    else
        record_control "$trail_name" \
            "Management Events" \
            "INFO" \
            "Management events evidence unavailable"
    fi

    # --------------------------------------
    # CONTROL 4: Log File Validation
    # --------------------------------------

    log_validation=$(echo "$trail_json" | jq -r '.LogFileValidationEnabled')

    if [[ "$log_validation" == "true" ]]; then
        record_control "$trail_name" \
            "Log File Validation" \
            "PASS" \
            "Log file integrity validation enabled"
    elif [[ "$log_validation" == "false" ]]; then
        record_control "$trail_name" \
            "Log File Validation" \
            "FINDING" \
            "Log file integrity validation disabled"
    else
        record_control "$trail_name" \
            "Log File Validation" \
            "INFO" \
            "Log file validation evidence unavailable"
    fi

    # --------------------------------------
    # CONTROL 5: KMS Encryption
    # --------------------------------------

    kms_key=$(echo "$trail_json" | jq -r '.KmsKeyId // empty')

    if [[ -n "$kms_key" ]]; then
        record_control "$trail_name" \
            "KMS Encryption" \
            "PASS" \
            "KMS key configured"
    else
        record_control "$trail_name" \
            "KMS Encryption" \
            "FINDING" \
            "KMS encryption is not configured"
    fi

    # --------------------------------------
    # CONTROL 6: S3 Destination
    # --------------------------------------

    if [[ -n "$bucket_name" && "$bucket_name" != "null" ]]; then
        record_control "$trail_name" \
            "S3 Destination" \
            "PASS" \
            "S3 bucket configured: $bucket_name"
    else
        record_control "$trail_name" \
            "S3 Destination" \
            "FINDING" \
            "S3 destination bucket is not configured"
    fi

    # --------------------------------------
    # CONTROL 7: S3 Public Access Block
    # --------------------------------------

    public_file="${OUTPUT_DIR}/${bucket_name}-public-access.json"

    if [[ -f "$public_file" ]]; then

        public_status=$(jq -r '
            if (
                .PublicAccessBlockConfiguration.BlockPublicAcls == true and
                .PublicAccessBlockConfiguration.IgnorePublicAcls == true and
                .PublicAccessBlockConfiguration.BlockPublicPolicy == true and
                .PublicAccessBlockConfiguration.RestrictPublicBuckets == true
            )
            then "PASS"
            else "FINDING"
            end
        ' "$public_file")

        if [[ "$public_status" == "PASS" ]]; then
            record_control "$trail_name" \
                "S3 Public Access Block" \
                "PASS" \
                "All four public access block settings enabled"
        else
            record_control "$trail_name" \
                "S3 Public Access Block" \
                "FINDING" \
                "One or more public access block settings disabled"
        fi

    else
        record_control "$trail_name" \
            "S3 Public Access Block" \
            "INFO" \
            "Public access block evidence unavailable"
    fi

    # --------------------------------------
    # CONTROL 8: S3 Bucket Policy
    # --------------------------------------

    policy_file="${OUTPUT_DIR}/${bucket_name}-policy-status.json"

    if [[ -f "$policy_file" ]]; then

        policy_status=$(jq -r '
            if (.PolicyStatus | has("IsPublic")) then
                .PolicyStatus.IsPublic
            else
                "unknown"
            end
        ' "$policy_file")

        case "$policy_status" in
            false)
                record_control "$trail_name" \
                    "S3 Bucket Policy" \
                    "PASS" \
                    "Bucket policy is not public"
                ;;
            true)
                record_control "$trail_name" \
                    "S3 Bucket Policy" \
                    "FINDING" \
                    "Bucket policy allows public access"
                ;;
            *)
                record_control "$trail_name" \
                    "S3 Bucket Policy" \
                    "INFO" \
                    "Bucket policy status is unknown"
                ;;
        esac

    else
        record_control "$trail_name" \
            "S3 Bucket Policy" \
            "INFO" \
            "Bucket policy evidence unavailable"
    fi

    # --------------------------------------
    # CONTROL 9: S3 Data Events
    # --------------------------------------

    data_file="${OUTPUT_DIR}/${trail_name}-data-events.json"

    if [[ -f "$data_file" ]]; then

        data_count=$(jq -r '
            [
                (.EventSelectors[]?.DataResources[]?.Type),
                (
                    .AdvancedEventSelectors[]?.FieldSelectors[]?
                    | select(.Field == "resources.type")
                    | .Equals[]?
                )
            ]
            | map(select(. == "AWS::S3::Object"))
            | length
        ' "$data_file")

        if [[ "$data_count" -gt 0 ]]; then
            record_control "$trail_name" \
                "S3 Data Events" \
                "PASS" \
                "S3 object data events configured"
        else
            record_control "$trail_name" \
                "S3 Data Events" \
                "FINDING" \
                "S3 object data events not configured"
        fi

    else
        record_control "$trail_name" \
            "S3 Data Events" \
            "INFO" \
            "Data events evidence unavailable"
    fi

    echo "Completed summary for: $trail_name"

done < <(
    jq -c '.trailList[]' "$OUTPUT_DIR/trail-details.json"
)

# ------------------------------------------
# Final Control Summary
# ------------------------------------------

TOTAL_CONTROLS=$((PASS_COUNT + FINDING_COUNT + INFO_COUNT))

cat >> "$REPORT_FILE" <<EOF

## Final Control Summary

| Result | Count |
|---|---:|
| PASS | $PASS_COUNT |
| FINDING | $FINDING_COUNT |
| INFO | $INFO_COUNT |
| Total | $TOTAL_CONTROLS |

## Assessment Notes

- Steps 1 and 3 provide discovery and inventory information.
- Security control results are evaluated separately for each trail.
- FINDING identifies a control that did not meet the configured assessment criteria.
- INFO means evidence was unavailable or the result could not be determined.
- This is a mock-based assessment, not a real AWS audit.

## Evidence Location

$OUTPUT_DIR

EOF

echo
echo "=========================================="
echo " FINAL SECURITY SUMMARY"
echo "=========================================="
echo "Discovered Trails: $TRAIL_COUNT"
echo "PASS: $PASS_COUNT"
echo "FINDING: $FINDING_COUNT"
echo "INFO: $INFO_COUNT"
echo "TOTAL CONTROLS: $TOTAL_CONTROLS"
echo
echo "Report saved to:"
echo "$REPORT_FILE"

echo
echo "=========================================="
echo " CLOUDTRAIL STEPS 1-12 COMPLETED"
echo "=========================================="

echo "Evidence directory: $OUTPUT_DIR"
