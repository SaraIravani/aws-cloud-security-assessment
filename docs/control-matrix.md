# Security Control Assessment Matrix

## 1. Purpose

This matrix is the assessment workpaper used to connect each technical control objective to its review criteria, evidence source, and implementation status for the CloudNova AWS Cloud Security Assessment.

It supports traceability between collection activities, technical observations, findings, and remediation recommendations. It is not a formal audit program or a declaration of SOC 2 compliance.

The current assessment environment is simulated using local Mock AWS CLI fixtures. Results from these fixtures are for workflow validation and training; they are not observations from a live customer AWS account.

## 2. IAM Control Areas

| Control ID | Control area | Assessment criteria | Primary evidence | Implementation status |
|---|---|---|---|---|
| IAM-01 | MFA registration | Review whether each in-scope IAM user has an MFA device registered; determine applicability for service users separately | `users/<user>/mfa-devices.json` | Collection implemented |
| IAM-02 | Password policy | Review account password settings against documented organizational requirements | `password-policy.json` | Collection implemented |
| IAM-03 | User and group inventory | Identify IAM users, groups, and user-to-group memberships | `users.json`, `groups.json`, `users/<user>/groups.json` | Collection implemented |
| IAM-04 | Access-key hygiene | Review key inventory and last-used metadata for age, activity, and business need | `users/<user>/access-keys.json`, `access-key-*-last-used.json` | Collection implemented |
| IAM-05 | Managed policy review | Identify managed policies attached to users, groups, and roles; review their default-version permission documents | `attached-policies.json`, `groups/<group>/attached-policies.json`, `managed-policies/<policy-arn>/policy-metadata.json`, `default-version.json` | Metadata and default-version document collection implemented; technical policy analysis remains a reviewer task |
| IAM-09 | Group policy and membership review | Review group membership and managed/inline policies assigned to each IAM group | `users/<user>/groups.json`, `groups/<group>/attached-policies.json`, `groups/<group>/inline-policy-names.json`, `groups/<group>/inline-*.json` | Collection implemented; effective access analysis remains a reviewer task |
| IAM-06 | Inline policy review | Review inline user, group, and role policy documents for broad or unnecessary permissions | `users/<user>/inline-*.json`, `groups/<group>/inline-*.json`, `roles/<role>/inline-*.json` | Collection implemented |
| IAM-07 | Role trust relationships | Review trusted principals and conditions for role assumption | `roles/<role>/role.json` | Collection implemented |
| IAM-08 | Effective permissions | Evaluate effective permissions across identity/resource policies, boundaries, session policies, SCPs, and explicit denies | Multiple policy and account sources | Not implemented |

## 3. S3 Control Areas

| Control ID | Control area | Assessment criteria | Primary evidence | Implementation status |
|---|---|---|---|---|
| S3-01 | Public Access Block | Verify all four bucket-level Public Access Block settings | `<bucket>/public-access-block.json` | Collection and scripted evaluation implemented |
| S3-02 | Default encryption | Review the bucket's default server-side encryption configuration | `<bucket>/encryption.json` | Collection implemented |
| S3-03 | Versioning | Review whether versioning is enabled, suspended, or not configured | `<bucket>/versioning.json` | Collection and scripted evaluation implemented |
| S3-04 | Bucket policy public status | Review whether AWS classifies the bucket policy as public | `<bucket>/policy-status.json` | Collection and scripted evaluation implemented |
| S3-05 | Object ownership | Review bucket ownership controls and ACL-related configuration | `<bucket>/ownership-controls.json` | Collection implemented |

## 4. CloudTrail Control Areas

| Control ID | Control area | Assessment criteria | Primary evidence | Implementation status |
|---|---|---|---|---|
| CT-01 | Multi-Region trail | Review whether the trail covers multiple AWS regions | `trail-details.json` | Collection and scripted evaluation implemented |
| CT-02 | Logging status | Verify whether each trail is actively logging | `<trail>-status.json` | Collection and scripted evaluation implemented |
| CT-03 | Management events | Review management event selectors and read/write coverage | `<trail>-selectors.json` | Collection and scripted evaluation implemented |
| CT-04 | Log file validation | Review whether log file integrity validation is enabled | `trail-details.json` | Collection and scripted evaluation implemented |
| CT-05 | KMS encryption | Review whether a KMS key is configured for trail log encryption | `trail-details.json` | Configuration inspection implemented |
| CT-06 | S3 log destination | Verify that a destination bucket is configured | `trail-details.json` | Configuration inspection implemented |
| CT-07 | Destination bucket public access | Review all four Public Access Block settings on the destination bucket | `<bucket>-public-access.json` | Collection and scripted evaluation implemented |
| CT-08 | Destination bucket policy | Review the public status of the destination bucket policy | `<bucket>-policy-status.json` | Collection and scripted evaluation implemented |
| CT-09 | S3 object data events | Review whether S3 object-level data events are selected | `<trail>-data-events.json` | Collection and scripted evaluation implemented |

## 5. Assessment Result Classification

| Result | Interpretation | Workpaper treatment |
|---|---|---|
| PASS | The specific scripted criterion was met based on available evidence | Reference the supporting evidence and record the check result |
| FINDING | The evidence indicates a condition requiring investigation or remediation | Create a finding with impact, recommendation, and validation steps |
| INFO | Contextual information or evidence insufficient for a conclusion | Retain as reviewer context |
| ERROR | The evidence collection operation failed | Record an evidence limitation and investigate the collection failure |

An ERROR must not automatically be reported as a security finding. A missing configuration may be a finding when the evidence establishes that it is absent; an access or service error is generally a collection limitation.

## 6. Findings Traceability

Each finding should be traceable to:

- A control ID and assessment criterion.
- The affected resource or identity.
- The exact evidence file and relevant fields.
- The observed configuration.
- The potential security impact.
- A practical remediation recommendation.
- A validation step to confirm remediation.

The matrix describes review coverage; it does not mean that every control has passed. Implementation status and assessment result are separate concepts.

## 7. SOC 2 Reference and Limitations

The control areas may be used as technical inputs when discussing relevant SOC 2 Trust Services Criteria with an organization's audit or compliance team. This mapping is illustrative only.

- It does not establish that a SOC 2 criterion is satisfied.
- It does not replace organizational policies, risk assessment, control-owner interviews, or auditor procedures.
- A point-in-time snapshot cannot demonstrate that a control operated throughout a review period.
- Synthetic mock evidence cannot substantiate the security posture of a real AWS environment.

Control status should be populated from a specific assessment run and reviewed findings. Do not mark a control compliant solely because its collection script completed successfully.
