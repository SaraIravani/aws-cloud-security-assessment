# Project Scope

## 1. Project Name

AWS Cloud Security Assessment & Evidence Collection

## 2. Business Scenario

CloudNova is a fictional software company used as the scenario for this independent portfolio project.

The project demonstrates how selected AWS security configuration checks can be automated, how technical evidence can be organized, and how potential findings can be documented for review by a security or audit team.

This is not a real customer engagement.

## 3. Project Objectives

1. Demonstrate technical assessment workflows for selected AWS services.
2. Inventory identity, storage, and audit-logging configurations represented by test fixtures.
3. Identify potential security gaps using explicit assessment criteria.
4. Collect structured JSON evidence in timestamped local directories.
5. Map technical observations to an illustrative security control matrix.
6. Document limitations and provide remediation-oriented analysis.

## 4. Assessment Scope

### In Scope

- AWS IAM users, groups, roles, and policy configuration.
- IAM MFA device and access-key metadata.
- IAM password policy.
- Amazon S3 bucket security configuration.
- S3 Public Access Block, encryption, versioning, bucket policy status, and ownership controls.
- AWS CloudTrail trail configuration, logging, event selectors, and selected S3 destination-bucket settings.
- Local mock-based evidence collection and technical reporting.

### Out of Scope

- Real AWS account assessment or production deployment.
- Creation, modification, or deletion of AWS resources.
- Terraform apply or other infrastructure provisioning.
- Amazon EKS and Kubernetes.
- Amazon RDS.
- Active Directory.
- Penetration testing and exploitation.
- Full effective-permissions analysis.
- Formal SOC 2 audit, attestation, or certification.
- Multi-account AWS organization assessment.
- Historical operating-effectiveness testing over a six-month or other audit period.

## 5. Environment and Execution Model

The project uses a local Mock AWS CLI executable and synthetic JSON fixtures. Assessment scripts are directed to the relevant mock executable through `PATH`.

No real AWS account credentials are required. No real AWS API calls or resource creation are part of the intended workflow.

The repository includes different mock locations for the service modules. Use the exact command documented for each module and keep the mock directory at the beginning of `PATH`.

## 6. Deliverables

- Bash-based assessment scripts.
- Local mock CLI fixtures for reproducible testing.
- Timestamped JSON evidence generated during local runs.
- Service-specific technical documentation.
- Security control matrix.
- Findings and remediation documentation as analysis is completed.
- Final portfolio assessment report.

Generated evidence is intended to remain local and should not be committed if it contains account-like identifiers or configuration data. Mock fixtures in the repository are synthetic test inputs, not collected evidence.

## 7. Evidence and Reporting Principles

- Distinguish test fixtures from generated evidence.
- Preserve the timestamp and collection context for each run.
- Distinguish PASS, FINDING, INFO, and ERROR.
- Do not treat collection success as proof of security or compliance.
- Do not invent historical evidence or claim continuous control operation from a point-in-time snapshot.
- Clearly identify mock-derived findings as demonstration results, not production findings.

## 8. Compliance Reference

Relevant SOC 2 Trust Services Criteria may be used as an illustrative mapping reference for technical control areas. This project does not perform a SOC 2 audit and cannot determine whether an organization meets SOC 2 requirements.
