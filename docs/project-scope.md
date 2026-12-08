# Assessment Scope and Rules of Engagement

## 1. Engagement Information

**Engagement:** AWS Cloud Security Assessment & Evidence Collection  
**Assessment scenario:** CloudNova  
**Service areas:** AWS IAM, Amazon S3, AWS CloudTrail  
**Delivery role:** Cloud / DevOps Security Engineer  
**Assessment approach:** Configuration review, automated evidence collection, findings analysis, and remediation guidance

CloudNova is the fictional client scenario used to structure this engagement workflow. The repository currently implements the workflow in a local simulated environment using synthetic Mock AWS CLI responses. No live customer environment has been accessed.

## 2. Engagement Background

The assessment is organized as a focused security review for a software organization seeking visibility into selected AWS identity, storage, and audit-logging configurations.

The intended engineering responsibilities are to:

1. Confirm scope and assessment boundaries.
2. Identify the relevant AWS configuration areas.
3. Collect structured technical evidence.
4. Evaluate selected settings against explicit review criteria.
5. Document findings and their potential impact.
6. Recommend practical remediation steps.
7. Prepare technical documentation for stakeholder and audit-team review.

## 3. Engagement Objectives

- Review IAM identity inventory and selected authentication controls.
- Review IAM policy attachments, inline policies, and role trust relationships.
- Review S3 public access restrictions and data-protection configuration.
- Review CloudTrail coverage and selected log-destination protections.
- Generate timestamped, structured evidence.
- Maintain traceability between assessment criteria, evidence, findings, and recommendations.
- Clearly document limitations and items requiring further validation.

## 4. Assessment Scope

### In Scope

**Identity and Access Management**
- IAM users, groups, and roles.
- User-to-group membership.
- MFA device metadata.
- Access-key metadata and last-used information.
- Account password policy.
- Attached managed-policy references for users, groups, and roles.
- Group membership and group managed/inline policy documents.
- Managed policy metadata and default-version documents.
- Inline user and role policy documents.
- Role trust policies.

**Amazon S3**
- Bucket inventory.
- Bucket-level Public Access Block.
- Default encryption.
- Versioning configuration.
- Bucket policy public status.
- Object ownership controls.

**AWS CloudTrail**
- Trail inventory and configuration.
- Multi-region configuration.
- Logging status.
- Management event selectors.
- Log file validation setting.
- KMS encryption configuration.
- S3 destination configuration.
- Destination bucket public-access settings and policy status.
- S3 object data-event selectors.

### Out of Scope

- Production AWS account access or changes.
- Creation, modification, or deletion of AWS resources.
- Terraform apply or infrastructure provisioning.
- Amazon EKS and Kubernetes.
- Amazon RDS.
- Active Directory.
- Penetration testing or exploitation.
- Full effective-permissions analysis across all AWS policy layers.
- Formal SOC 2 audit, attestation, or certification.
- Multi-account AWS Organizations assessment.
- Historical operating-effectiveness testing over a six-month or other audit period.

## 5. Rules of Engagement and Execution Environment

The current implementation uses a local Mock AWS CLI executable and synthetic JSON fixtures. The relevant mock executable is placed first in `PATH` when running each assessment script.

This approach allows safe development and repeatable validation of the assessment procedures without connecting to a live AWS account or creating billable resources.

- Do not use real AWS credentials for the current workflow.
- Do not replace the mock executable with the real AWS CLI.
- Do not run Terraform apply or create cloud resources.
- Treat all mock account identifiers, users, roles, buckets, trails, and policy documents as synthetic.
- Treat generated evidence as evidence of the local test execution only.

A future live engagement would require separately approved access, written authorization, agreed account/region scope, change restrictions, evidence-handling requirements, and customer-approved collection procedures. Those activities are not represented as having occurred here.

## 6. Assessment Deliverables

The expected engagement deliverables are:

1. **Assessment scripts** — repeatable collection and configuration-check automation.
2. **Evidence package** — timestamped JSON outputs organized by service and resource.
3. **Control matrix** — traceability from control objective to technical check and evidence.
4. **Findings register** — issue description, evidence reference, risk rationale, and status.
5. **Remediation guidance** — recommended corrective actions and validation steps.
6. **Final assessment report** — executive summary, scope, methodology, results, limitations, and next steps.
7. **Technical handover** — implementation details and evidence locations for engineering or audit stakeholders.

## 7. Evidence Management

- Mock fixtures are test inputs maintained in the repository.
- Timestamped evidence folders are generated outputs from a particular run.
- Evidence should retain collection timestamps and resource context.
- Generated evidence should remain local and must not be committed if it contains account-like identifiers or configuration details.
- Findings must reference the evidence that supports them.
- A mock-derived result must be labelled as simulated and must not be represented as a production customer observation.

## 8. Assessment Status and Limitations

The current repository demonstrates the assessment workflow in a simulated environment. It does not establish the security posture of a real AWS account.

A point-in-time configuration snapshot cannot prove that controls operated consistently throughout a historical review period. Additional evidence, interviews, operational records, and customer-approved testing would be required for an actual operating-effectiveness assessment.

SOC 2 Trust Services Criteria may be used as an illustrative mapping reference. This project does not perform a SOC 2 audit and cannot determine whether an organization meets SOC 2 requirements.
