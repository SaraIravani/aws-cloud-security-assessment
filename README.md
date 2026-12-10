# AWS Cloud Security Assessment

<p align="center">
  <img src="assets/aws-cloud-security-assessment.png" alt="AWS Cloud Security Assessment" width="100%">
</p>

<p align="center"><strong>Assess. Analyze. Improve. Secure.</strong></p>

<p align="center">
  AWS Security | IAM | S3 | CloudTrail | Bash | AWS CLI | jq
</p>

## Engagement Overview

This project follows the delivery model of an AWS cloud security assessment engagement for **CloudNova**, a fictional software company. It is structured around the activities and deliverables expected from a freelance Cloud / DevOps Security Engineer: defining scope, reviewing security configuration, collecting technical evidence, identifying findings, prioritizing remediation, and preparing clear handover documentation.

The work covers three AWS security domains:

- **IAM – Identity and Access Management:** users, groups, roles, group membership and policies, MFA, access keys, password policy, trust relationships, and managed/inline policy documents.
- **S3 – Simple Storage Service:** public access restrictions, encryption, versioning, bucket policy status, and ownership controls.
- **CloudTrail:** trail configuration, logging status, management events, log validation, encryption configuration, S3 log destinations, and S3 object data-event coverage.

The repository currently uses a local simulated AWS environment with Mock AWS CLI fixtures. This allows the assessment workflow, scripts, evidence structure, and analysis process to be developed and tested without accessing a live customer account or incurring AWS resource costs. The CloudNova scenario and its findings are therefore simulated, not production customer results.

## Engagement Objectives

1. Establish the assessment scope and technical review criteria.
2. Collect configuration evidence for IAM, S3, and CloudTrail.
3. Evaluate selected security settings against documented criteria.
4. Record findings with supporting evidence and business/technical impact.
5. Provide actionable remediation recommendations.
6. Prepare assessment documentation suitable for technical and audit-team handover.

## Delivery Method

```text
Scope Definition and Assessment Planning
                  |
                  v
       Configuration Discovery
                  |
                  v
       Automated Evidence Collection
                  |
                  v
       Security Control Evaluation
                  |
                  v
       Findings and Risk Analysis
                  |
                  v
       Remediation Recommendations
                  |
                  v
       Technical Report and Handover
```

## Execution Model and Safety

The current implementation uses local Mock AWS CLI executables and synthetic JSON fixtures.

- No live customer AWS account is connected.
- No real AWS API calls or resource creation are part of the current workflow.
- No Terraform apply is required or intended. Terraform examples use `.tf.example` extensions and are not executable configuration files by default.
- Mock fixtures are test inputs; timestamped evidence directories are generated outputs.
- Results describe the supplied CloudNova simulation only and must not be represented as findings from a production customer environment.

Use the service-specific mock path exactly as shown in each module's documentation. Do not run the scripts with real AWS credentials or a real AWS CLI executable.

## Technical Scope and Status

| Module | Assessment focus | Current implementation |
|---|---|---|
| IAM | Users, groups, roles, group membership and policies, MFA metadata, access keys, password policy, inline and managed policies, trust policies | Evidence collection implemented and GitHub Mock CI passing; policy analysis is documented; complete effective-permissions analysis remains pending |
| S3 | Public Access Block, encryption, versioning, bucket policy public status, ownership controls | Implemented; successful API responses are checked for valid JSON and expected top-level structures |
| CloudTrail | Multi-region configuration, logging state, management events, log validation, KMS configuration, S3 destination security, S3 data events, final summary | Implemented |

## Assessment Workstreams

### 1. IAM Security Assessment

The IAM workstream inventories account identity and IAM configuration, reviews authentication-related metadata, and gathers policy and trust-relationship evidence.

Current collection includes:

- Account identity and IAM account summary.
- Password policy.
- IAM users and groups.
- User group membership.
- MFA device metadata.
- Access-key metadata and last-used information.
- User group membership and group managed/inline policy names and documents.
- Attached user and role policy names and ARNs.
- Managed policy metadata and default-version policy documents (deduplicated by ARN).
- Inline user and role policy documents.
- Role details and trust policies.
- JSON validation and a non-zero process exit when collection errors occur.
- Timestamped local evidence.

**Remaining analysis:** review collected policy documents and group-derived access, then document the limits of effective-permissions evaluation across identity/resource policies, permissions boundaries, session policies, SCPs, and explicit denies. The current workflow does not calculate complete effective permissions.

- **Script:** `scripts/iam-assessment.sh`
- **Technical procedure:** [IAM Security Assessment](docs/iam-assessment.md)

### 2. S3 Security Assessment

The S3 workstream reviews:

- Bucket inventory.
- Public Access Block configuration.
- Default server-side encryption.
- Bucket versioning.
- Bucket policy public status.
- Object ownership controls.

- **Script:** `scripts/s3-assessment.sh`
- **Technical procedure:** [S3 Security Assessment](docs/s3-assessment.md)

### 3. CloudTrail Security Assessment

The CloudTrail workstream reviews:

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

The current mock scenario includes two synthetic trail configurations and a recorded test summary of 12 PASS, 6 FINDING, and 0 INFO results (18 checks). These are simulated test results, not production customer findings.

- **Script:** `scripts/cloudtrail-assessment.sh`
- **Technical procedure:** [CloudTrail Security Assessment](docs/cloudtrail-assessment.md)

## Tools and Technologies

| Technology | Use in the engagement workflow |
|---|---|
| Bash | Repeatable assessment automation |
| AWS CLI-compatible mocks | Simulated AWS API responses for safe testing |
| jq | JSON parsing and evidence inspection |
| sha256sum | Collision-resistant managed-policy evidence directory names |
| JSON | Structured evidence records |
| Git and GitHub | Version control and change tracking |
| SOC 2 Trust Services Criteria | Illustrative control-mapping reference, not an audit opinion |

## Repository Structure

```text
aws-cloud-security-assessment/
├── .github/
│   └── workflows/
│       ├── iam-validation.yml
│       ├── s3-validation.yml
│       └── cloudtrail-validation.yml
├── assets/
├── docs/
│   ├── architecture.md
│   ├── control-matrix.md
│   ├── project-scope.md
│   ├── iam-assessment.md
│   ├── iam-control-mapping.md
│   ├── iam-remediation-plan.md
│   ├── consolidated-remediation-tracker.md
│   ├── final-assessment-report.md
│   ├── s3-assessment.md
│   └── cloudtrail-assessment.md
├── scripts/
│   ├── iam-assessment.sh
│   ├── s3-assessment.sh
│   └── cloudtrail-assessment.sh
├── tests/
│   ├── iam-mock-bin/
│   │   └── aws
│   ├── mock-bin/
│   │   └── aws
│   ├── iam-test.sh
│   ├── s3-test.sh
│   └── cloudtrail-test.sh
├── terraform/\n│   ├── README.md\n│   ├── main.tf.example\n│   ├── variables.tf.example\n│   └── outputs.tf.example
├── evidence/
├── findings/
│   ├── iam-findings.md
│   └── consolidated-findings-register.md
├── README.md
└── LICENSE
```

## Engagement Documentation

- [Assessment Architecture](docs/architecture.md)
- [Scope and Rules of Engagement](docs/project-scope.md)
- [Security Control Matrix](docs/control-matrix.md)
- [IAM Assessment Procedure](docs/iam-assessment.md)
- [IAM Control Mapping](docs/iam-control-mapping.md)
- [IAM Remediation Plan](docs/iam-remediation-plan.md)
- [Consolidated Findings Register](findings/consolidated-findings-register.md)
- [Consolidated Remediation Tracker](docs/consolidated-remediation-tracker.md)
- [Final Assessment Report](docs/final-assessment-report.md)
- [IAM Findings Register](findings/iam-findings.md)
- [S3 Assessment Procedure](docs/s3-assessment.md)
- [CloudTrail Assessment Procedure](docs/cloudtrail-assessment.md)

## Delivery Status

- [x] Assessment scope and architecture
- [x] IAM evidence collection (current implemented scope)
- [x] S3 assessment automation with JSON response validation
- [x] CloudTrail assessment automation
- [x] Service-specific technical procedures
- [x] Local mock fixtures for repeatable testing
- [x] IAM managed policy metadata and default-version document collection
- [x] IAM policy review and simulated findings register
- [x] IAM remediation guidance and illustrative control mapping
- [ ] Complete effective-permissions analysis (all AWS policy layers)
- [x] S3 and CloudTrail mock test scripts and GitHub Actions workflows added
- [x] Successful IAM, S3, and CloudTrail mock CI validation
- [x] Consolidated cross-service findings register
- [x] Consolidated cross-service remediation tracker
- [x] Final assessment report and handover package

## Evidence and Reporting Principles

- Keep generated evidence local; do not commit sensitive or account-specific evidence.
- Clearly distinguish synthetic mock fixtures from generated evidence.
- Record the scope and timestamp of each assessment run.
- Treat AccessDenied and other collection errors as evidence limitations, not automatic security findings.
- Do not claim historical operating effectiveness from a single snapshot.
- SOC 2 references are illustrative and do not constitute an audit, attestation, or certification.

---

<p align="center"><strong>Assess. Remediate. Deliver.</strong></p>
