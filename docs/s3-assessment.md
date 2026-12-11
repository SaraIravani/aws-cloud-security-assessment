# S3 Security Assessment

## 1. Overview

The S3 Security Assessment is the second assessment module of the AWS Cloud Security Assessment project.

Its purpose is to evaluate Amazon S3 bucket security configurations, identify potential security misconfigurations, and collect technical evidence for further security analysis.

The assessment invokes AWS CLI-compatible commands through the repository's local Mock AWS CLI. It does not connect to AWS, create, modify, or delete cloud resources.

## 2. Assessment Scope

The assessment script evaluates the following security controls for each discovered S3 bucket:

| Security Check | AWS CLI Operation | Purpose |
|---|---|---|
| Bucket Discovery | `aws s3api list-buckets` | Identify S3 buckets in the AWS account |
| Public Access Block | `aws s3api get-public-access-block` | Review public access restriction settings |
| Server-Side Encryption | `aws s3api get-bucket-encryption` | Verify default encryption configuration |
| Bucket Versioning | `aws s3api get-bucket-versioning` | Check whether object versioning is enabled |
| Bucket Policy Status | `aws s3api get-bucket-policy-status` | Identify whether a bucket policy is classified as public |
| Ownership Controls | `aws s3api get-bucket-ownership-controls` | Review bucket ownership and ACL management settings |

## 3. Architecture and Execution Flow

```text
          AWS Account
               |
               v
       Verify AWS Identity
               |
               v
        Discover S3 Buckets
               |
               v
      S3 Assessment Script
      scripts/s3-assessment.sh
               |
               v
     Read-only AWS CLI Operations
               |
               v
      Analyze Bucket Configurations
               |
               v
       Assessment Results
               |
               v
          evidence/s3/
```

## 4. Running the Assessment

Run only with the repository's mock executable first in PATH:

```bash
bash -n scripts/s3-assessment.sh
bash -n tests/mock-bin/aws

PATH="$PWD/tests/mock-bin:$PATH" \\
  bash scripts/s3-assessment.sh
```

The script requires Bash and `jq`. The mock executable supplies synthetic responses for STS and S3 operations. Do not use a real AWS CLI executable, AWS credentials, or a configured live AWS profile for this project. Do not run this script against a real AWS account.

## 5. Evidence Collection

The script stores assessment outputs in a timestamped directory under:

```text
evidence/
└── s3/
    └── YYYYMMDDTHHMMSSZ/
        ├── account-identity.json
        ├── buckets.json
        └── bucket-name/
            ├── public-access-block.json
            ├── encryption.json
            ├── versioning.json
            ├── policy-status.json
            └── ownership-controls.json
```

Timestamped evidence directories help preserve separate assessment runs and make it easier to compare results over time.

Raw evidence is kept locally and excluded from Git commits to protect AWS account information and potentially sensitive configuration details.

## 6. Result Classification and Error Handling

Before a successful API response is classified, the script validates that it is valid JSON and checks required response structure for identity, bucket inventory, Public Access Block, versioning, encryption, and ownership-control responses. A malformed response or missing required field is recorded as an `ERROR`; it is not silently interpreted as a security finding or a passing control. Collection errors cause a non-zero process exit.\n\nThe assessment uses the following result categories:

| Status | Meaning |
|---|---|
| PASS | The requested configuration was retrieved and passed the specific check |
| FINDING | A potentially insecure or missing configuration requires investigation |
| INFO | Informational condition that is not automatically considered a security issue |
| ERROR | The assessment could not complete the requested API operation |

Important considerations:

- AccessDenied errors indicate insufficient permissions, not necessarily a security misconfiguration.
- Missing public access block configuration should be investigated as a potential security finding.
- Missing encryption configuration requires further investigation.
- Disabled or suspended versioning may represent a data protection gap, depending on workload requirements.
- A missing bucket policy is informational and does not automatically indicate a security issue.
- A bucket policy classified as public requires further review.
- Missing ownership controls should be investigated in the context of the bucket's access model.

## 7. Security and Cost Considerations

- The assessment runs against local synthetic Mock AWS CLI responses only.
- It does not upload, download, modify, or delete real S3 objects.
- It does not create or modify real S3 buckets.
- No Terraform apply operation is required or permitted for this workflow.
- Generated evidence represents the local mock execution, not a customer AWS account.

## 8. Current Status

**Implemented:**

- S3 bucket discovery.
- Public access block inspection.
- Server-side encryption inspection.
- Versioning configuration inspection.
- Bucket policy public status inspection.
- Ownership controls inspection.
- Local evidence collection with timestamped directories.
- Basic error handling and result classification.

**Next assessment module:**

CloudTrail Security Assessment, focusing on audit logging configuration, event visibility, and monitoring coverage.

---

*This document describes the mock-only implementation and assessment methodology of the S3 security assessment module. Results apply only to the committed synthetic fixtures and do not establish the security posture of a real AWS environment.*


## Negative-test coverage

The S3 mock test suite also runs opt-in failure scenarios against the local mock CLI.
The scenarios cover malformed JSON, valid JSON with required fields missing, and
simulated API failures for both bucket inventory and an individual bucket encryption
lookup. Each scenario must return a non-zero exit code, emit an error, and must not
classify the affected encryption check as PASS.

These scenarios are synthetic test fixtures. They do not call AWS and do not establish
the behavior of a live AWS account. Run them through:

```bash
bash tests/s3-test.sh
```
