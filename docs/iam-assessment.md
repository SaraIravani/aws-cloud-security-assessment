# IAM Security Assessment Procedure

## 1. Engagement Context

This procedure defines the IAM workstream for the CloudNova AWS Cloud Security Assessment. It is written in the format of a technical assessment procedure used by a Cloud / DevOps Security Engineer delivering an evidence-based security review.

CloudNova is a fictional client scenario. The current implementation is executed against local synthetic Mock AWS CLI fixtures, not a live customer account. The procedure and evidence structure are designed to model a controlled assessment workflow without representing simulated results as production observations.

## 2. Objectives

- Establish an inventory of IAM users, groups, and roles.
- Review user-to-group membership.
- Collect MFA device and access-key metadata.
- Retrieve account-level IAM information and password policy.
- Identify managed policies attached to users and roles.
- Collect inline user and role policy documents.
- Capture role trust-policy configuration.
- Preserve timestamped evidence for traceable technical review.
- Identify configuration conditions that may require remediation.

## 3. Assessment Criteria and Collection Scope

The current `scripts/iam-assessment.sh` implementation collects the following information:

| Assessment area | AWS CLI operation | Evidence / assessment purpose |
|---|---|---|
| Caller identity | `sts get-caller-identity` | Establish account and caller context represented by the test environment |
| Account summary | `iam get-account-summary` | Capture account-level IAM summary |
| Password policy | `iam get-account-password-policy` | Review account password-policy settings |
| Group inventory | `iam list-groups` | Identify configured IAM groups |
| User inventory | `iam list-users` | Identify IAM users |
| Group membership | `iam list-groups-for-user` | Identify groups associated with each user |
| MFA devices | `iam list-mfa-devices` | Review MFA device registration metadata |
| Access keys | `iam list-access-keys` | Inventory user access-key metadata |
| Access-key usage | `iam get-access-key-last-used` | Review last-used information for discovered keys |
| Attached user policies | `iam list-attached-user-policies` | Identify managed policy names and ARNs attached to users |
| Inline user policy names | `iam list-user-policies` | Inventory inline user policies |
| Inline user policy documents | `iam get-user-policy` | Retrieve inline user policy JSON |
| Role inventory | `iam list-roles` | Identify IAM roles |
| Role details and trust policy | `iam get-role` | Review role configuration and trust relationship |
| Attached role policies | `iam list-attached-role-policies` | Identify managed policy names and ARNs attached to roles |
| Inline role policy names | `iam list-role-policies` | Inventory inline role policies |
| Inline role policy documents | `iam get-role-policy` | Retrieve inline role policy JSON |

### Managed Policy Document Collection

In the current GitHub implementation, attached managed-policy names and ARNs are collected. The script does **not yet retrieve** managed-policy metadata using `iam get-policy` or policy-version documents using `iam get-policy-version`.

These are required follow-up implementation steps before the assessment can claim to have collected the full managed-policy documents. The control review must remain limited to the evidence actually available.

## 4. Evidence Structure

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

The exact files depend on the resources returned by the mock environment and whether individual collection calls succeed. Evidence is generated locally and is excluded from Git to avoid publishing account-like identifiers or configuration details.

## 5. Execution Procedure

Run commands from the repository root. The IAM module must use the repository's local mock executable:

```bash
bash -n scripts/iam-assessment.sh

PATH="$PWD/tests/iam-mock-bin:$PATH" \
  bash scripts/iam-assessment.sh
```

Prerequisites:

- Bash
- Local AWS CLI-compatible mock executable at `tests/iam-mock-bin/aws`
- `jq`

Do not remove the mock directory from the beginning of `PATH`. Do not run the current workflow against real AWS credentials or a live AWS account.

## 6. Review and Result Classification

| Status | Meaning | Reviewer action |
|---|---|---|
| PASS | The collection operation succeeded or the specific scripted criterion passed | Retain evidence and confirm that the criterion is appropriate |
| FINDING | The evidence indicates a condition requiring investigation or remediation | Record impact, owner, recommendation, and validation approach |
| INFO | Contextual information that is not automatically a security issue | Consider it during technical review |
| ERROR | The requested evidence could not be collected | Record the evidence gap and investigate the collection failure |

A successful API call does not prove that a configuration is secure. An API error such as AccessDenied is a collection limitation and must not automatically be reported as a security weakness.

## 7. Technical Analysis Guidance

The collected configuration is input to a technical review; it is not a complete effective-permissions analysis.

- Managed policy metadata and the default-version document are now collected for attached user and role policies. The collection is deduplicated by policy ARN and stored under `managed-policies/<sanitized-policy-arn>/`.
- The collected document is the default version at collection time; non-default historical versions are not collected by this step.
- Inline policy documents must be reviewed for broad permissions, unnecessary actions, and resource scope.
- Effective access can depend on identity policies, resource policies, permissions boundaries, session policies, service control policies, and explicit denies.
- A role trust policy describes who or what may assume a role; it does not describe the role's permissions.
- MFA device presence does not establish that all authentication paths are protected.
- Access-key last-used information should be considered alongside application ownership, operational need, rotation requirements, and credential-management practices.
- IAM account password policy applies to IAM users and does not govern IAM Identity Center authentication.

## 8. Findings and Remediation Record

For each confirmed issue, the assessment record should include:

1. Finding ID and title.
2. Affected identity, role, or account-level setting.
3. Assessment criterion.
4. Evidence file path and relevant JSON fields.
5. Observed condition.
6. Security impact and risk rationale.
7. Recommended remediation.
8. Validation procedure.
9. Status and responsible owner, when assigned.

Do not assign a production risk rating to synthetic fixture data as though it were a customer environment. In this simulation, severity is a training and workflow classification only.

## 9. Limitations

- The current workflow uses synthetic local mock responses and does not assess a live AWS account.
- Mock policy documents are test fixtures, not authoritative AWS-managed policy documents.
- A mock run demonstrates collection behavior; it is not evidence of a real organization's security posture.
- A timestamped snapshot cannot establish historical control operation over a six-month review period.
- Complete effective-permissions analysis is not implemented.
- No formal SOC 2 audit, attestation, certification, or legal compliance opinion is provided.

## 10. Implementation Status

Implemented in the current GitHub version:

- Account identity and IAM account summary collection.
- Password policy retrieval.
- IAM group and user inventories.
- User group membership.
- MFA device and access-key metadata collection.
- Access-key last-used information.
- Attached user and role policy name/ARN collection.
- Managed policy metadata retrieval, including the default version identifier.
- Default-version managed policy document retrieval, deduplicated by policy ARN.
- Inline user and role policy document collection.
- IAM role details and trust-policy collection.
- Timestamped local evidence output and collection metadata.

Remaining engineering work:

- Complete effective-permissions evaluation across identity policies, resource policies, permissions boundaries, session policies, SCPs, and explicit denies.
- Add automated policy-document review checks only after defining clear criteria and handling policy variables/conditions safely.

---

*This procedure should be updated whenever the corresponding assessment implementation changes.*
