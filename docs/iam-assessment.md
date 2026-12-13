# IAM Security Assessment Procedure

## 1. Engagement Context

This procedure defines the IAM workstream for the CloudNova AWS Cloud Security Assessment. CloudNova is a fictional client scenario. The current workflow runs against local synthetic Mock AWS CLI fixtures, not a live customer account.

## 2. Objectives

- Inventory the account context, IAM users, groups, and roles.
- Review user-to-group membership and group policy assignments.
- Collect account password-policy settings and MFA device metadata.
- Inventory access keys and retrieve last-used metadata.
- Collect attached managed policies and their default-version documents.
- Collect inline user, group, and role policy documents.
- Capture role trust policies.
- Preserve timestamped evidence and report collection errors distinctly from security findings.

## 3. Assessment Criteria and Collection Scope

| Assessment area | AWS CLI operation | Evidence / purpose |
|---|---|---|
| Caller identity | `sts get-caller-identity` | Establish account and caller context represented by the mock |
| Account summary | `iam get-account-summary` | Capture account-level IAM summary |
| Password policy | `iam get-account-password-policy` | Review account password settings |
| Group inventory | `iam list-groups` | Identify configured IAM groups |
| Group managed policies | `iam list-attached-group-policies` | Identify managed policies attached to each group |
| Group inline policies | `iam list-group-policies`, `iam get-group-policy` | Collect group inline policy names and documents |
| User inventory | `iam list-users` | Identify IAM users |
| Group membership | `iam list-groups-for-user` | Identify groups associated with each user |
| MFA devices | `iam list-mfa-devices` | Review MFA device registration metadata |
| Access keys | `iam list-access-keys` | Inventory access-key metadata |
| Access-key usage | `iam get-access-key-last-used` | Review last-used information for discovered keys |
| Attached user policies | `iam list-attached-user-policies` | Identify managed policies attached to users |
| Inline user policies | `iam list-user-policies`, `iam get-user-policy` | Collect inline user policy names and documents |
| Managed policy metadata | `iam get-policy` | Capture policy metadata and default version ID |
| Managed policy document | `iam get-policy-version` | Retrieve the default-version permission document |
| Role inventory | `iam list-roles` | Identify IAM roles |
| Role details and trust | `iam get-role` | Review role configuration and trust relationship |
| Attached role policies | `iam list-attached-role-policies` | Identify managed policies attached to roles |
| Inline role policies | `iam list-role-policies`, `iam get-role-policy` | Collect inline role policy names and documents |

Managed policy metadata and default-version documents are collected once per unique policy ARN, even when the same policy is attached to multiple identities. Evidence directory names include a truncated sanitized ARN and a SHA-256 suffix to avoid path collisions. The workflow does not collect non-default historical policy versions.

## 4. Evidence Structure

Each execution creates a UTC timestamped directory:

```text
evidence/iam/<UTC-timestamp>/
├── account-identity.json
├── account-summary.json
├── password-policy.json
├── groups.json
├── users.json
├── roles.json
├── collection-metadata.json
├── groups/<group-name>/
│   ├── attached-policies.json
│   ├── inline-policy-names.json
│   └── inline-<policy-name>.json
├── users/<user-name>/
│   ├── groups.json
│   ├── mfa-devices.json
│   ├── access-keys.json
│   ├── access-key-<key-id>-last-used.json
│   ├── attached-policies.json
│   ├── inline-policy-names.json
│   └── inline-<policy-name>.json
├── roles/<role-name>/
│   ├── role.json
│   ├── attached-policies.json
│   ├── inline-policy-names.json
│   └── inline-<policy-name>.json
└── managed-policies/<sanitized-policy-arn>-<sha256>/
    ├── policy-metadata.json
    └── default-version.json
```

The exact files depend on resources returned by the mock and whether individual collection calls succeed. Evidence is generated locally and should not be committed when it contains account-like identifiers or configuration details.

## 5. Safe Execution

Run from the repository root. The mock executable must be first in `PATH`:

```bash
bash -n scripts/iam-assessment.sh
bash -n tests/iam-mock-bin/aws

PATH="$PWD/tests/iam-mock-bin:$PATH" \
  bash scripts/iam-assessment.sh
```

Prerequisites: Bash, `jq`, `sha256sum`, `awk`, `cut`, and `tr` (the latter utilities are standard on the GitHub-hosted Ubuntu runner). Do not run this workflow with real AWS credentials or a real AWS CLI executable. The script validates command output as JSON, validates the collection metadata, and exits non-zero if one or more collection errors occur.

## 6. Result Classification

| Status | Meaning | Reviewer action |
|---|---|---|
| PASS | Collection succeeded and returned valid JSON, or a scripted criterion passed | Retain evidence and review the criterion |
| FINDING | Available evidence indicates a condition requiring investigation or remediation | Record evidence, impact, recommendation, and validation |
| INFO | Contextual information that is not automatically a security issue | Retain as reviewer context |
| ERROR | Evidence could not be collected or was invalid | Treat as an evidence limitation and investigate |

A successful API call does not prove that a configuration is secure. AccessDenied and other collection errors are not automatically security findings. A missing account password policy is treated separately from a collection failure.

## 7. Technical Analysis Guidance

- Review managed policy default-version documents and inline policy documents for broad actions, broad resources, conditions, and unnecessary permissions.
- Group policies contribute to the permissions available to group members; assess group membership and attached/inline group policies together.
- A role trust policy describes who or what may assume a role; it does not describe the role's permissions.
- Effective access may also depend on resource policies, permissions boundaries, session policies, service control policies, and explicit denies. These layers are not comprehensively collected or evaluated by this workflow.
- MFA device presence does not prove that every authentication path is protected. Consider whether a human or service identity should use long-term credentials.
- Access-key last-used information should be reviewed with key age, application ownership, rotation requirements, and credential-management practices.
- IAM account password policy applies to IAM users and does not govern IAM Identity Center authentication.

## 8. Finding Record Requirements

Each confirmed issue should include a finding ID, affected identity or setting, control criterion, exact evidence path and JSON fields, observed condition, security impact, risk rationale, remediation, validation procedure, and status/owner when assigned.

For this simulated environment, severity is a workflow classification only. Do not represent mock-derived findings as production customer risk.

## 9. Limitations

- The workflow uses synthetic local mock responses and does not assess a live AWS account.
- Mock policy documents are test fixtures, not authoritative AWS-managed policy documents.
- The default managed-policy version is collected; non-default historical versions are not.
- The workflow does not calculate complete effective permissions across all AWS policy layers.
- A timestamped snapshot cannot establish historical control operation over a six-month review period.
- No formal SOC 2 audit, attestation, certification, or compliance opinion is provided.

## 10. Implementation Status

Implemented:
- Account identity, account summary, and password-policy collection.
- IAM group, user, and role inventories.
- Group membership and group managed/inline policy collection.
- MFA device and access-key metadata, including last-used information.
- Attached user and role managed-policy references.
- Managed policy metadata and default-version documents, deduplicated by ARN.
- Inline user and role policy documents.
- Role details and trust-policy collection.
- Timestamped local evidence, JSON validation, error counting, and non-zero exit on collection errors.

Not implemented:
- Complete effective-permissions evaluation across identity/resource policies, permissions boundaries, session policies, SCPs, and explicit denies.
- Historical policy-version review.
- Live AWS collection or production validation.

---
*Update this procedure whenever the assessment implementation changes.*


## Negative Testing

The IAM test suite includes opt-in deterministic mock failure scenarios for the user inventory API:

| Scenario | Simulated response | Expected behavior |
|---|---|---|
| `malformed-users` | Successful CLI exit with malformed JSON | Collection reports an error and exits non-zero |
| `incomplete-users` | Valid JSON without the required `Users` array | Collection reports an incomplete response and exits non-zero |
| `api-failure-users` | Simulated API `AccessDenied` failure | Collection reports an API error and exits non-zero |

The mock scenarios are enabled only by `IAM_MOCK_SCENARIO` during tests. Normal baseline responses remain unchanged. The baseline and negative tests use the local mock AWS CLI; no real AWS API calls are made.
