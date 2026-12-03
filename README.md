# AWS Cloud Security Assessment

<p align="center">
  <img src="assets/aws-cloud-security-assessment.png" alt="AWS Cloud Security Assessment" width="100%">
</p>

<p align="center"><strong>Assess. Analyze. Improve. Secure.</strong></p>

<p align="center">
  AWS Security | IAM | S3 | CloudTrail | Bash | AWS CLI Mocking | jq
</p>

## Project Overview

This repository contains an independent, mock-based AWS cloud security assessment portfolio project built around a fictional company named **CloudNova**.

It demonstrates how selected cloud security configuration checks can be automated, how structured technical evidence can be collected, and how potential findings can be documented for security-team or audit-team review.

This is a personal portfolio project, not a freelance customer engagement. It does not represent a production AWS assessment, formal audit, or SOC 2 certification.

The assessment is organized around three AWS service areas:

- **IAM – Identity and Access Management:** identity inventory, MFA and access-key metadata, password policy, role trust relationships, and policy configuration.
- **S3 – Simple Storage Service:** public access restrictions, encryption, versioning, bucket policy status, and ownership controls.
- **CloudTrail:** trail configuration, logging status, management events, log validation, encryption configuration, S3 log destinations, and S3 object data-event coverage.

## Execution Model and Safety

The project is intentionally configured to use local Mock AWS CLI executables and synthetic JSON fixtures.

- No real AWS account is assessed.
- No real AWS API calls or AWS resource creation are part of the intended workflow.
- No Terraform apply is required or intended.
- Mock fixtures are test inputs; timestamped evidence directories are generated outputs.
- Findings from mock runs describe the supplied test scenarios only and must not be represented as production findings.

Use the service-specific mock path exactly as shown in each module's documentation. Do not run the scripts with real AWS credentials or a real AWS CLI executable.

## Assessment Methodology

```text
Synthetic Mock Configuration
            |
            v
   Automated Evidence Collection
            |
            v
      Configuration Review
            |
            v
  PASS / FINDING / INFO / ERROR
            |
            v
   Technical Findings Analysis
            |
            v
 Remediation Recommendations
            |
            v
      Documentation
```

## Technical Scope and Status

| Module | Assessment focus | Repository status |
|---|---|---|
| IAM | Users, groups, roles, MFA metadata, access keys, password policy, inline policies, attached policy references, trust policies | Implemented; managed policy document retrieval and effective-permissions analysis remain pending |
| S3 | Public Access Block, encryption, versioning, bucket policy public status, ownership controls | Implemented |
| CloudTrail | Multi-region configuration, logging state, management events, log validation, KMS configuration, S3 destination security, S3 data events, final summary | Implemented |

## Assessment Modules

### 1. IAM Security Assessment

The IAM module collects account identity and IAM account summary information, inventories users, groups, and roles, and gathers selected authentication and policy configuration evidence.

Current collection includes:

- Account identity and IAM account summary.
- Password policy.
- IAM users and groups.
- User group membership.
- MFA device metadata.
- Access-key metadata and last-used information.
- Attached user and role policy names and ARNs.
- Inline user and role policy documents.
- Role details and trust policies.
- Timestamped local evidence.

**Not yet included in the current GitHub implementation:** managed policy metadata and default-version policy documents, plus complete effective-permissions analysis.

- **Script:** `scripts/iam-assessment.sh`
- **Documentation:** [IAM Security Assessment](docs/iam-assessment.md)

### 2. S3 Security Assessment

The S3 module discovers buckets and collects selected configuration evidence:

- Bucket discovery.
- Public Access Block configuration.
- Default server-side encryption.
- Bucket versioning.
- Bucket policy public status.
- Object ownership controls.

- **Script:** `scripts/s3-assessment.sh`
- **Documentation:** [S3 Security Assessment](docs/s3-assessment.md)

### 3. CloudTrail Security Assessment

The CloudTrail module reviews trail configuration and selected logging and storage controls:

- Trail discovery and configuration.
- Multi-region trail setting.
- Logging status.
- Management event selectors.
- Log file validation.
- KMS encryption configuration.
- S3 destination configuration.
- Destination bucket Public Access Block.
- Destination bucket policy public status.
- S3 object data events.
- Consolidated PASS, FINDING, and INFO summary.

The documented mock run evaluated two synthetic trail configurations and reported 12 PASS, 6 FINDING, and 0 INFO results (18 checks total). These are demonstration results from mock fixtures, not findings from a real AWS account.

- **Script:** `scripts/cloudtrail-assessment.sh`
- **Documentation:** [CloudTrail Security Assessment](docs/cloudtrail-assessment.md)

## Tools and Technologies

| Technology | Purpose |
|---|---|
| Bash | Assessment automation |
| AWS CLI-compatible mocks | Reproducible synthetic API responses |
| jq | JSON parsing and evidence inspection |
| JSON | Structured evidence format |
| Git and GitHub | Version control and project documentation |
| SOC 2 Trust Services Criteria | Illustrative control-mapping reference only |

## Repository Structure

```text
aws-cloud-security-assessment/
├── assets/
├── docs/
│   ├── architecture.md
│   ├── control-matrix.md
│   ├── project-scope.md
│   ├── iam-assessment.md
│   ├── s3-assessment.md
│   └── cloudtrail-assessment.md
├── scripts/
│   ├── iam-assessment.sh
│   ├── s3-assessment.sh
│   └── cloudtrail-assessment.sh
├── tests/
│   ├── iam-mock-bin/
│   └── mock-bin/
├── evidence/
├── findings/
├── README.md
└── LICENSE
```

## Project Documentation

- [Architecture](docs/architecture.md)
- [Project Scope](docs/project-scope.md)
- [Security Control Matrix](docs/control-matrix.md)
- [IAM Assessment](docs/iam-assessment.md)
- [S3 Assessment](docs/s3-assessment.md)
- [CloudTrail Assessment](docs/cloudtrail-assessment.md)

## Implementation Status

- [x] Project scope and architecture documentation
- [x] IAM assessment automation (current collection scope documented)
- [x] S3 assessment automation
- [x] CloudTrail assessment automation
- [x] Service-specific technical documentation
- [x] Local mock fixtures for assessment testing
- [ ] IAM managed policy metadata and version-document collection
- [ ] Complete effective-permissions analysis
- [ ] Consolidated cross-service findings and remediation tracker
- [ ] Final portfolio assessment report

## Evidence and Reporting Principles

- Keep generated evidence local; do not commit sensitive or account-specific evidence.
- Clearly distinguish synthetic mock fixtures from generated evidence.
- Record the scope and timestamp of each assessment run.
- Treat AccessDenied and other collection errors as evidence limitations, not automatic security findings.
- Do not claim historical operating effectiveness from a single snapshot.
- Do not claim formal SOC 2 compliance, audit completion, or certification.

---

<p align="center"><strong>Build. Assess. Secure.</strong></p>
