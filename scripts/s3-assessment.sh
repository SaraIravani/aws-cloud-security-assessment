
#!/usr/bin/env bash

set -uo pipefail

OUTPUT_DIR="evidence/s3/$(date -u +%Y%m%dT%H%M%SZ)"

mkdir -p "$OUTPUT_DIR"

PASS_COUNT=0
FINDING_COUNT=0
INFO_COUNT=0
ERROR_COUNT=0

echo "======================================"
echo "     S3 Security Assessment"
echo "======================================"

# Check required tools
for tool in aws jq; do
    if ! command -v "$tool" >/dev/null 2>&1; then
        echo "ERROR: Required tool '$tool' is not installed."
        exit 1
    fi
done

# Validate successful AWS CLI responses before interpreting their contents.
validate_json() {
    local file="$1" description="$2" jq_filter="$3"
    if ! jq -e "$jq_filter" "$file" >/dev/null 2>&1; then
        echo "ERROR: $description returned malformed JSON or an unexpected response structure."
        return 1
    fi
}

# Verify AWS identity
echo
echo "[1/2] Checking AWS identity..."

if ! aws sts get-caller-identity \
    --output json \
    > "$OUTPUT_DIR/account-identity.json" \
    2> "$OUTPUT_DIR/account-identity-error.txt"; then

    echo "ERROR: Unable to identify AWS caller."
    echo "Check AWS credentials and permissions."
    exit 1
fi

rm -f "$OUTPUT_DIR/account-identity-error.txt"
validate_json "$OUTPUT_DIR/account-identity.json" "STS identity" 'type == "object" and (.Account | type == "string" and length > 0) and (.Arn | type == "string" and length > 0) and (.UserId | type == "string" and length > 0)' || exit 1
echo "PASS: AWS identity retrieved."

# Retrieve S3 bucket list
echo
echo "[2/2] Retrieving S3 buckets..."

if ! aws s3api list-buckets \
    --output json \
    > "$OUTPUT_DIR/buckets.json" \
    2> "$OUTPUT_DIR/buckets-error.txt"; then

    echo "ERROR: Unable to retrieve S3 buckets."
    exit 1
fi

rm -f "$OUTPUT_DIR/buckets-error.txt"
validate_json "$OUTPUT_DIR/buckets.json" "S3 bucket inventory" 'type == "object" and (.Buckets | type == "array") and all(.Buckets[]; type == "object" and (.Name | type == "string" and length > 0))' || exit 1

mapfile -t BUCKETS < <(
    jq -r '.Buckets[].Name' "$OUTPUT_DIR/buckets.json"
)

echo "Discovered ${#BUCKETS[@]} bucket(s)."

# Run an individual bucket security check
run_check() {
    local label="$1"
    local output_file="$2"
    local missing_code="$3"
    local missing_status="$4"
    local response_filter="$5"
    shift 5

    local error_file="${output_file%.json}-error.txt"

    if "$@" --output json > "$output_file" 2> "$error_file"; then
        rm -f "$error_file"
        if ! validate_json "$output_file" "$label" "$response_filter"; then
            printf '%s\n' "Malformed JSON or unexpected API response structure." > "$error_file"
            echo "ERROR: $label - invalid JSON response"
            ((ERROR_COUNT+=1))
            return
        fi
        echo "PASS: $label"
        ((PASS_COUNT+=1))
        return
    fi

    if grep -Fq "$missing_code" "$error_file"; then
        echo "$missing_status: $label"
        if [[ "$missing_status" == "INFO" ]]; then
            ((INFO_COUNT+=1))
        else
            ((FINDING_COUNT+=1))
        fi
    elif grep -Eqi 'AccessDenied|AccessDeniedException|UnauthorizedOperation' "$error_file"; then
        echo "ERROR: $label - Access denied"
        ((ERROR_COUNT+=1))
    else
        echo "ERROR: $label - API request failed"
        ((ERROR_COUNT+=1))
    fi
}

# Assess each bucket
for bucket in "${BUCKETS[@]}"; do

    echo
    echo "--------------------------------------"
    echo "Bucket: $bucket"
    echo "--------------------------------------"

    BUCKET_DIR="$OUTPUT_DIR/$bucket"
    mkdir -p "$BUCKET_DIR"

    # 1. Public Access Block
    PAB_FILE="$BUCKET_DIR/public-access-block.json"
    PAB_ERROR="$BUCKET_DIR/public-access-block-error.txt"

    if aws s3api get-public-access-block \
        --bucket "$bucket" \
        --output json \
        > "$PAB_FILE" \
        2> "$PAB_ERROR"; then

        rm -f "$PAB_ERROR"

        if ! validate_json "$PAB_FILE" "Bucket Public Access Block" 'type == "object" and (.PublicAccessBlockConfiguration | type == "object") and (.PublicAccessBlockConfiguration.BlockPublicAcls | type == "boolean") and (.PublicAccessBlockConfiguration.IgnorePublicAcls | type == "boolean") and (.PublicAccessBlockConfiguration.BlockPublicPolicy | type == "boolean") and (.PublicAccessBlockConfiguration.RestrictPublicBuckets | type == "boolean")'; then
            printf '%s\\n' "Response JSON failed validation." > "$PAB_ERROR"
            ((ERROR_COUNT+=1))
        elif jq -e '
            .PublicAccessBlockConfiguration as $c |
            ($c.BlockPublicAcls == true) and
            ($c.IgnorePublicAcls == true) and
            ($c.BlockPublicPolicy == true) and
            ($c.RestrictPublicBuckets == true)
        ' "$PAB_FILE" >/dev/null; then

            echo "PASS: Bucket Public Access Block"
            ((PASS_COUNT+=1))

        else

            echo "FINDING: Bucket Public Access Block is incomplete"
            ((FINDING_COUNT+=1))

        fi

    else

        if grep -Fq "NoSuchPublicAccessBlockConfiguration" "$PAB_ERROR"; then
            echo "FINDING: Bucket Public Access Block is not configured"
            ((FINDING_COUNT+=1))

        else
            echo "ERROR: Bucket Public Access Block - API request failed"
            ((ERROR_COUNT+=1))
        fi

    fi

    # 2. Server-side Encryption
    run_check \
        "Bucket Encryption" \
        "$BUCKET_DIR/encryption.json" \
        "ServerSideEncryptionConfigurationNotFoundError" \
        "FINDING" \
        'type == "object" and (.ServerSideEncryptionConfiguration.Rules | type == "array" and length > 0)' \
        aws s3api get-bucket-encryption --bucket "$bucket"

    # 3. Versioning
    VERSIONING_FILE="$BUCKET_DIR/versioning.json"

    if aws s3api get-bucket-versioning \
        --bucket "$bucket" \
        --output json \
        > "$VERSIONING_FILE" \
        2> "$BUCKET_DIR/versioning-error.txt"; then

        rm -f "$BUCKET_DIR/versioning-error.txt"

        if ! validate_json "$VERSIONING_FILE" "Bucket Versioning" 'type == "object" and ((has("Status") | not) or (.Status | type == "string"))'; then
            printf '%s\\n' "Response JSON failed validation." > "$BUCKET_DIR/versioning-error.txt"
            ((ERROR_COUNT+=1))
            continue
        fi
        VERSIONING_STATUS=$(jq -r '.Status // "NotEnabled"' "$VERSIONING_FILE")

        case "$VERSIONING_STATUS" in
            Enabled)
                echo "PASS: Bucket Versioning"
                ((PASS_COUNT+=1))
                ;;
            Suspended)
                echo "FINDING: Bucket Versioning is suspended"
                ((FINDING_COUNT+=1))
                ;;
            *)
                echo "FINDING: Bucket Versioning is not enabled"
                ((FINDING_COUNT+=1))
                ;;
        esac
    else
        echo "ERROR: Bucket Versioning - API request failed"
        ((ERROR_COUNT+=1))
    fi

    # 4. Bucket Policy Public Status
    POLICY_FILE="$BUCKET_DIR/policy-status.json"
    POLICY_ERROR="$BUCKET_DIR/policy-status-error.txt"

    if aws s3api get-bucket-policy-status \
        --bucket "$bucket" \
        --output json \
        > "$POLICY_FILE" \
        2> "$POLICY_ERROR"; then

        rm -f "$POLICY_ERROR"

        if jq -e '.PolicyStatus.IsPublic == true' "$POLICY_FILE" >/dev/null; then
            echo "FINDING: Bucket policy allows public access"
            ((FINDING_COUNT+=1))
        elif jq -e '.PolicyStatus.IsPublic == false' "$POLICY_FILE" >/dev/null; then
            echo "PASS: Bucket policy is not classified as public"
            ((PASS_COUNT+=1))
        else
            echo "ERROR: Bucket Policy Status returned an unexpected JSON structure"
            printf '%s\\n' "PolicyStatus.IsPublic was missing or invalid." > "$POLICY_ERROR"
            ((ERROR_COUNT+=1))
        fi

    elif grep -Fq "NoSuchBucketPolicy" "$POLICY_ERROR"; then
        rm -f "$POLICY_FILE"
        echo "INFO: Bucket has no bucket policy"
        ((INFO_COUNT+=1))
    elif grep -Eqi 'AccessDenied|AccessDeniedException|UnauthorizedOperation' "$POLICY_ERROR"; then
        echo "ERROR: Bucket Policy Status - Access denied"
        ((ERROR_COUNT+=1))
    else
        echo "ERROR: Bucket Policy Status - API request failed"
        ((ERROR_COUNT+=1))
    fi

    # 5. Object Ownership Controls
    run_check \
        "Bucket Ownership Controls" \
        "$BUCKET_DIR/ownership-controls.json" \
        "NoSuchOwnershipControls" \
        "FINDING" \
        'type == "object" and (.OwnershipControls.Rules | type == "array" and length > 0)' \
        aws s3api get-bucket-ownership-controls --bucket "$bucket"

done

# Final summary
echo
echo "======================================"
echo "       S3 Assessment Summary"
echo "======================================"
echo "Buckets discovered: ${#BUCKETS[@]}"
echo "Passed checks:      $PASS_COUNT"
echo "Potential findings: $FINDING_COUNT"
echo "Informational:      $INFO_COUNT"
echo "Errors:             $ERROR_COUNT"
echo
echo "Evidence directory: $OUTPUT_DIR"
echo "Assessment completed."

if [[ "$ERROR_COUNT" -gt 0 ]]; then
    echo "Collection completed with errors. Review the corresponding *-error.txt files."
    exit 1
fi

