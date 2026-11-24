#!/usr/bin/env bash

set -uo pipefail

# ==========================================
# AWS CloudTrail Security Assessment
# ==========================================

REGION="${AWS_REGION:-ca-central-1}"

OUTPUT_DIR="evidence/cloudtrail/$(date -u +%Y%m%dT%H%M%SZ)"

mkdir -p "$OUTPUT_DIR"

echo "=========================================="
echo " AWS CLOUDTRAIL SECURITY ASSESSMENT"
echo "=========================================="

echo "AWS Region: $REGION"
echo "Assessment Time: $(date -u +"%Y-%m-%d %H:%M:%S UTC")"

echo
echo "[1] TRAIL DISCOVERY"
echo "Discovering CloudTrail trails..."

aws cloudtrail list-trails \
    --region "$REGION" \
    --output json \
    > "$OUTPUT_DIR/trails.json"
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
    > "$OUTPUT_DIR/trail-details.json"

echo "Trail configuration saved."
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
echo
echo "[4] CLOUDTRAIL LOGGING STATUS"
echo "Checking logging status for each trail..."

printf "%-28s %-18s %-15s\n" \
    "TRAIL NAME" "LOGGING STATUS" "LAST DELIVERY"

printf "%-28s %-18s %-15s\n" \
    "----------------------------" \
    "------------------" \
    "---------------"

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

    printf "%-28s %-18s %-15s\n" \
        "$trail_name" "$LOGGING_STATUS" "$LAST_DELIVERY"

done < <(
    jq -r '.trailList[] | [.TrailARN, .Name] | @tsv' \
        "$OUTPUT_DIR/trail-details.json"
)
