# IAM Remediation Plan — CloudNova Simulation

## 1. Purpose

This plan translates the simulated observations in [the IAM findings register](../findings/iam-findings.md) into owner-led corrective actions and validation criteria. It is guidance for a fictional scenario only. No AWS changes have been made or are authorized by this document.

## 2. Remediation work items

| Finding | Recommended action | Suggested owner | Priority | Completion evidence |
|---|---|---|---|---|
| IAM-F-001 | Confirm whether `app-deployer` is human or workload identity; enforce MFA for human interactive access or migrate workload use to role/federation | IAM / platform owner | Medium | Approved identity purpose, MFA enforcement evidence or role-based workload configuration |
| IAM-F-002 | Review the wildcard S3 resource scope on `sara-admin`'s synthetic managed policy; replace with required bucket/object ARNs where operationally possible | IAM policy owner | Medium | Reviewed policy document and positive/negative access test results |
| IAM-F-003 | Identify owner and consumers of the active key; migrate to short-lived role credentials where possible; rotate/revoke only after migration is verified | Application / platform owner | Review | Workload migration record, secret-storage review, old-key deactivation evidence |
| IAM-F-004 | Select one intended policy source for the duplicate S3 object grant and remove redundant permissions after dependency review | Application / IAM owner | Low | Final policy set and deployment regression test |

## 3. Action details and acceptance criteria

### RM-IAM-001 — Resolve app-deployer authentication model

1. Confirm whether `app-deployer` is used by a person, a CI/CD system, or another workload.
2. If a person can sign in interactively, enforce MFA through the approved authentication path.
3. If it is a workload identity, design a role-based or federated short-lived credential flow and remove the dependency on a long-lived IAM user where feasible.
4. Confirm that the new access path works before disabling any existing credential.

**Accept when:** the identity purpose is documented, the selected authentication control is evidenced, and the old access path is no longer unnecessarily available.

### RM-IAM-002 — Reduce wildcard S3 read scope

1. Identify the buckets and objects required by the administrator's duties.
2. Replace `Resource: "*"` with the narrowest required resource ARNs where the selected S3 actions support resource-level permissions.
3. Preserve necessary administrative access through separately scoped roles or policies.
4. Test both required operations and access that should be denied.

**Accept when:** the policy has an approved owner, the resource scope is justified, and access tests support the least-privilege design.

### RM-IAM-003 — Replace or govern the active access key

1. Identify the application, deployment process, and secret store that consume the active key.
2. Prefer an IAM role and short-lived credentials for supported workloads.
3. If a key must remain temporarily, document the exception, owner, storage location, monitoring, and rotation schedule.
4. Rotate and deactivate the old key only after successful migration and validation.

**Accept when:** no unmanaged key dependency remains, or a time-bound approved exception and its controls are documented.

### RM-IAM-004 — Consolidate duplicate policy grants

1. Compare the managed and inline policy statements and confirm that the duplicate grant is not intentional separation of ownership.
2. Select the policy source that best fits the access lifecycle and reuse requirements.
3. Remove the duplicate statement only after change approval.
4. Run the deployment regression test and inspect the final policy set.

**Accept when:** one clear policy source grants the required S3 object actions and the workload continues to function.

## 4. Safe implementation boundary

This repository currently uses local synthetic Mock AWS CLI responses. The plan does not instruct the assessment script to modify AWS configuration, and no live remediation commands are provided.

For a real engagement, implementation would require an approved change request, identity/application owner confirmation, rollback planning, and authorized access to the relevant account. Those prerequisites are outside this simulated workflow.

## 5. Closure tracking

A remediation item should not be marked complete solely because a recommendation was documented. Closure requires:

- A named accountable owner.
- Approved implementation and change record.
- Evidence of the resulting configuration.
- Validation of both required and prohibited access.
- A recorded reviewer decision and closure date.

Until those items exist, retain the status as **Open** or **Pending validation**.

---
*This plan is illustrative remediation guidance. It is not evidence that any change has been applied.*
