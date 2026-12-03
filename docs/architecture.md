# AWS Cloud Security Assessment Architecture

## 1. Project Overview

This independent portfolio project simulates a technical security assessment for CloudNova, a fictional software company.

The goal is to demonstrate selected AWS configuration checks, structured evidence collection, result classification, and security documentation. The project is intentionally executed with local Mock AWS CLI fixtures; it does not connect to a real AWS account.

## 2. Architecture Scope

The assessment modules cover three AWS service areas:

- **IAM:** users, groups, roles, MFA metadata, access keys, password policy, and policy configuration.
- **S3:** bucket discovery, public access restrictions, encryption, versioning, policy public status, and ownership controls.
- **CloudTrail:** trail configuration, logging state, management events, log validation, encryption configuration, S3 destination settings, and S3 object data events.

## 3. Execution and Evidence Flow

```text
Synthetic Mock AWS CLI fixtures
              |
              v
      Service assessment scripts
        |       |       |
        v       v       v
       IAM     S3   CloudTrail
        |       |       |
        +-------+-------+
                |
                v
     Timestamped local JSON evidence
                |
                v
       Technical review and analysis
                |
                v
       Findings and remediation notes
                |
                v
        Portfolio assessment report
```

The mock executable is placed first in `PATH` for each run. The scripts write generated outputs under `evidence/<service>/<timestamp>/`.

## 4. Evidence Handling

- Mock fixtures are test inputs maintained in the repository.
- Timestamped evidence directories are generated outputs from a particular run.
- Documentation describes scope, collection methods, assessment criteria, and limitations.
- Generated evidence is kept local and excluded from Git where it may contain account-like identifiers or configuration details.

## 5. Tools

- Bash
- AWS CLI-compatible local mock executables
- jq
- JSON
- Git and GitHub
- Markdown

Terraform files, if present in the repository, are not part of the active mock-only execution workflow. No Terraform apply or AWS resource provisioning is required or intended.

## 6. Limitations

- The environment is simulated; findings apply only to the supplied fixtures.
- The project does not validate a real AWS account.
- The collected snapshot cannot prove historical control operation.
- The project does not perform a full effective-permissions analysis.
- SOC 2 references are illustrative and do not represent an audit, attestation, or certification.
