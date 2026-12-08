# IAM Control Mapping — CloudNova Simulation

## 1. Purpose and boundaries

This document links the IAM review objectives to evidence, simulated observations, and remediation guidance. The SOC 2 references are high-level and illustrative only. They do not establish that a Trust Services Criterion is satisfied and are not an audit opinion, attestation, or certification.

All observations in this workstream are based on local synthetic Mock AWS CLI fixtures. A point-in-time snapshot cannot demonstrate that a control operated throughout a six-month review period.

## 2. IAM control traceability

| Internal control | Control objective | Evidence collected | Simulated observation / finding | Remediation reference | Illustrative SOC 2 relevance |
|---|---|---|---|---|---|
| IAM-01 — MFA registration | Review MFA registration for in-scope IAM users and determine applicability by identity type | `users/<user>/mfa-devices.json` | IAM-F-001: `app-deployer` has no registered MFA device; identity type is unconfirmed | RM-IAM-001 | Logical access safeguards and authentication |
| IAM-02 — Password policy | Capture account password settings and compare them with an approved organizational baseline | `password-policy.json` | Settings are present in the fixture; no organization-specific baseline is supplied | No remediation concluded | Authentication and credential-management practices |
| IAM-03 — Identity inventory and membership | Identify users, groups, roles, and user-to-group membership | `users.json`, `groups.json`, `roles.json`, `users/<user>/groups.json` | `app-deployer` belongs to `ApplicationDeployers`, which has one managed policy and one inline policy | Validate membership with identity owner | Logical access authorization |
| IAM-04 — Access-key hygiene | Inventory long-lived keys and review status, age, and last-used metadata | `users/<user>/access-keys.json`, `access-key-*-last-used.json` | IAM-F-003: active `app-deployer` key was created 2026-01-15 and last used 2026-11-28; rotation standard is unknown | RM-IAM-003 | Credential lifecycle and logical access |
| IAM-05 — Managed policy review | Identify managed policies on users, groups, and roles and inspect default-version documents | Attached-policy evidence and `managed-policies/<policy-arn>/{policy-metadata,default-version}.json` | IAM-F-002: synthetic `sara-admin` policy uses S3 read/list actions with wildcard resources; IAM-F-004 includes a duplicate grant | RM-IAM-002, RM-IAM-004 | Least privilege and access authorization |
| IAM-06 — Inline policy review | Review inline user, group, and role policies for broad or unnecessary grants | `users/<user>/inline-*.json`, `groups/<group>/inline-*.json`, `roles/<role>/inline-*.json` | IAM-F-004: the same S3 object actions are granted through the user's inline policy and a managed policy attached directly and through the group | RM-IAM-004 | Least privilege and access authorization |
| IAM-07 — Role trust relationships | Review which principals and services may assume roles | `roles/<role>/role.json` | EC2 service principal is configured for `application-runtime`; workload intent requires owner confirmation | Validate against workload design | Logical access and authorization boundaries |
| IAM-08 — Effective permissions | Determine effective access across all applicable policy layers and explicit denies | Requires identity/resource policies, boundaries, session policies, SCPs, and applicable context | Not implemented; no effective-permissions conclusion is made | Out of current implementation scope | Logical access authorization |
| IAM-09 — Group policy and membership review | Review group membership and managed/inline policies assigned to each group | `users/<user>/groups.json`, `groups/<group>/attached-policies.json`, `groups/<group>/inline-policy-names.json`, `groups/<group>/inline-*.json` | The fixture has one group. It has the same managed policy attached to `app-deployer` and one inline `s3:GetBucketLocation` policy | Validate membership and group ownership | Logical access authorization |

## 3. Evidence-to-finding traceability

The detailed observations and their limitations are recorded in [the IAM findings register](../findings/iam-findings.md). Recommended actions and acceptance criteria are recorded in the [IAM remediation plan](iam-remediation-plan.md).

A collection result of PASS means the operation returned valid evidence or a defined scripted criterion passed. It does not, by itself, mean that the related control is effective or compliant.

## 4. SOC 2 mapping limitations

The internal IAM controls may provide technical evidence relevant to the broad SOC 2 Trust Services Criteria areas for logical access, authentication, authorization, and credential management. The exact applicability and mapping must be determined by the organization and its auditor based on the system description, control design, risk assessment, and period under review.

This workpaper does not:
- Assign formal SOC 2 criterion-level conclusions.
- Establish control design or operating effectiveness.
- Replace policy review, interviews, population completeness, or auditor procedures.
- Demonstrate historical operation over a review period.
- Represent synthetic fixture results as evidence from a production system.

---
*Illustrative technical control mapping only.*
