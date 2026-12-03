# IAM Security Assessment

## 1. Overview

The IAM module is part of the CloudNova AWS Cloud Security Assessment portfolio project. CloudNova is a fictional organization used to demonstrate a repeatable technical assessment workflow.

The module collects IAM configuration evidence and performs a limited set of configuration checks. The current repository implementation is designed to run against the project's local Mock AWS CLI fixtures. It does not connect to an AWS account or create, modify, or delete AWS resources.

This is a technical assessment demonstration, not a formal audit or a statement of SOC 2 compliance.

## 2. Objectives

- Inventory IAM users, groups, and roles.
- Review user-to-group membership.
- collect MFA device and access-key metadata for IAM users.
- Retrieve account-level IAM information and password policy.
- Collect attached-policy references and inline policy documents.
- Capture role trust-policy configuration.
- Preserve timestamped JSON evidence for repeatable analysis.
- Identify potential configuration concerns without treating every collection error as a security finding.

## 3. Current Collection Scope

The current `scripts/iam-assessment.sh` implementation collects the following information:

| Area | AWS CLI operation | Evidence / purpose |
|---|---|---|
| Caller identity | `sts get-caller-identity` | Account and caller context |
| Account summary | `iam get-account-summary` | Account-level IAM summary |
| Password policy | `iam get-account-password-policy` | Account password-policy settings |
| Group inventory | `iam list-groups` | IAM group inventory |
| User inventory | `iam list-users` | IAM user inventory |
| Group membership | `iam list-groups-for-user` | Groups associated with each user |
| MFA devices | `iam list-mfa-devices` | MFA devices registered to each user |
| Access keys | `iam list-access-keys` | Access-key metadata |
| Access-key usage | `iam get-access-key-last-used` | Last-used information for discovered keys |
| Attached user policies | `iam list-attached-user-policies` | Attached policy names and ARNs |
| Inline user policy names | `iam list-user-policies` | Inline policy inventory |
| Inline user policy documents | `iam get-user-policy` | Inline user policy JSON |
| Role inventory | `iam list-roles` | IAM role inventory |
| Role details and trust policy | `iam get-role` | Role configuration and trust relationship |
| Attached role policies | `iam list-attached-role-policies` | Attached policy names and ARNs |
| Inline role policy names | `iam list-role-policies` | Inline role policy inventory |
| Inline role policy documents | `iam get-role-policy` | Inline role policy JSON |

### Managed policy document collection

The current version of the script on GitHub collects attached managed-policy names and ARNs. It does **not yet retrieve** managed-policy metadata with `iam get-policy` or policy-version documents with `iam get-policy-version`.

Those API operations are the next implementation step. Until that code is merged into the repository, managed-policy documents must not be described as collected evidence.

## 4. Evidence Layout

Each execution creates a UTC timestamped directory:

```text
evidence/
└── iam/
    └── YYYYMMDDTHHMMSSZ/
        ├── account-identity.json
        ├── account-summary.json
        ├── password-policy.json
        ├── groups.json
        ├── users.json
        ├── roles.json
        ├── collection-metadata.json
        ├── users/
        │   └── <user-name>/
        │       ├── groups.json
        │       ├── mfa-devices.json
        │       ├── access-keys.json
        │       ├── access-key-<key-id>-last-used.json
        │       ├── attached-policies.json
        │       ├── inline-policy-names.json
        │       └── inline-<policy-name>.json
        └── roles/
            └── <role-name>/
                ├── role.json
                ├── attached-policies.json
                ├── inline-policy-names.json
                └── inline-<policy-name>.json
```

The exact files depend on the resources returned by the Mock AWS CLI and on whether individual API calls succeed. Evidence output is generated locally and is excluded from Git to avoid publishing account or configuration data.

## 5. Execution

Run commands from the repository root. The IAM module must use the repository's local mock executable:

```bash
bash -n scripts/iam-assessment.sh

PATH="$PWD/tests/iam-mock-bin:$PATH" \
  bash scripts/iam-assessment.sh
```

Prerequisites:

- Bash
- AWS CLI-compatible local mock executable at `tests/iam-mock-bin/aws`
- `jq`

Do not remove the mock directory from the front of `PATH`. Do not run this project against real AWS credentials or a real AWS account. The mock fixtures are synthetic test data.

## 6. Result Categories

| Status | Meaning |
|---|---|
| PASS | The collection operation succeeded or the specific scripted check passed |
| FINDING | A condition identified by the script requires review |
| INFO | Contextual information that is not automatically treated as a security issue |
| ERROR | The requested evidence could not be collected |

A successful API call is not proof that the underlying configuration is secure. Likewise, an API error such as AccessDenied is a collection limitation and does not, by itself, prove a security weakness.

## 7. Analysis Considerations

Collected configuration is input to a technical review; it is not a complete effective-permissions analysis.

In particular:

- Attached policy names and ARNs do not reveal the full permission document.
- Inline policies are collected as documents, but their effective permissions must still be evaluated in context.
- Effective access can depend on identity policies, resource policies, permissions boundaries, session policies, service control policies, and explicit denies.
- A role trust policy describes who or what may assume a role; it does not describe the role's permissions.
- MFA device presence is not a complete assessment of all authentication paths or console access.
- Access-key metadata and last-used data should be interpreted with workload context and organizational requirements.
- A password policy applies to IAM users and does not govern IAM Identity Center authentication.

Managed policy document retrieval and deeper permission analysis remain follow-up work.

## 8. Security, Cost, and Scope Limitations

- The repository workflow is mock-only and does not make real AWS API requests.
- No AWS resources are created, changed, or deleted.
- No Terraform apply is required or permitted for this portfolio demonstration.
- Mock responses are synthetic fixtures and are not authoritative representations of actual AWS account state or AWS-managed policy documents.
- A mock run demonstrates script behavior; it is not evidence about a production environment.
- A timestamped snapshot cannot establish that a control operated consistently over a historical period such as six months.
- This project does not constitute a formal SOC 2 audit, attestation, certification, or legal compliance opinion.

## 9. Implementation Status

Implemented in the current GitHub version:

- Account identity and IAM account summary collection.
- Password policy retrieval.
- IAM group and user inventories.
- User group membership.
- MFA device and access-key metadata collection.
- Access-key last-used information.
- Attached user and role policy name/ARN collection.
- Inline user and role policy document collection.
- IAM role details and trust-policy collection.
- Timestamped local evidence output and collection metadata.

Not yet implemented in the current GitHub version:

- Managed policy metadata retrieval through `iam get-policy`.
- Default managed policy version document retrieval through `iam get-policy-version`.
- Complete effective-permissions evaluation.

---

*This document describes the implementation present in the repository. Update it when the corresponding code changes are merged.*
