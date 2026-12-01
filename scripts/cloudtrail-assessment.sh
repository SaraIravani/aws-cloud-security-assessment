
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

aws cloudtrail list-trails \
    --region "$REGION" \
    --output json \
    > "$OUTPUT_DIR/trails.json" || exit 1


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

aws cloudtrail describe-trails \
    --trail-name-list "${TRAIL_ARNS[@]}" \
    --region "$REGION" \
    --output json \
    > "$OUTPUT_DIR/trail-details.json" || exit 1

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

# Purpose:
# Check whether CloudTrail records S3 object data events.
#
# AWS API:
# cloudtrail get-event-selectors
#
# Evidence:
# Save event selectors for each trail.

jq -r '.trailList[] | [.Name, .HomeRegion] | @tsv' \
    "$OUTPUT_DIR/trail-details.json" |
while IFS=$'\t' read -r trail_name trail_region; do

    echo
    echo "Trail: $trail_name"

    evidence_file="${OUTPUT_DIR}/${trail_name}-data-events.json"

    if selectors=$(aws cloudtrail get-event-selectors \
        --trail-name "$trail_name" \
        --region "$trail_region" \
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

done

# ==================================================
# ASSESSMENT STATUS
# ==================================================

echo
echo "=========================================="
echo " CLOUDTRAIL STEPS 1-11 COMPLETED"
echo "=========================================="

echo "Evidence directory: $OUTPUT_DIR"
