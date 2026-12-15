# Security Control Assessment Matrix — CloudNova Simulation

## 1. Purpose

This matrix is the central assessment workpaper connecting:

1. Proposed organizational security requirements.
2. Technical security references and control objectives.
3. AWS configuration evidence collected by the IAM, S3, and CloudTrail modules.
4. Assessment results and finding references.
5. Remediation work items, validation evidence, and closure criteria.

It is intended to support technical owners and an Audit/Compliance team during assessment planning, evidence review, and remediation tracking. It is **not** a formal audit program, a SOC 2 compliance determination, or an auditor's opinion.

**Environment:** Local Mock AWS CLI fixtures  
**Assessment basis:** Synthetic, point-in-time configuration snapshots  
**Production status:** No live customer AWS account has been assessed. No production changes or remediation have been performed.

## 2. How to use this matrix

### 2.1 Requirement sources and authority

The matrix distinguishes three different sources of criteria:

| Source | How it is used | Authority / current status |
|---|---|---|
| Company requirement | The organization's approved policies, standards, risk decisions, contractual obligations, and workload requirements | **Not supplied for this simulation.** All company requirements below are proposed baseline statements and must be confirmed by the real control owner. |
| Technical security reference | AWS security best practices and the CIS AWS Foundations Benchmark | Technical guidance, not automatically a contractual or company requirement. Select and record the exact CIS edition before claiming benchmark alignment. |
| SOC 2 Trust Services Criteria (TSC) | Potential mapping to relevant control objectives | Illustrative cross-reference only. Applicability depends on the service commitments, system description, selected TSC categories, and auditor interpretation. |

A technical reference or SOC 2 mapping does not, by itself, create a company policy requirement. Where a requirement is not approved or the workload context is unknown, the result must remain **Review / To be confirmed**, rather than being marked compliant or non-compliant.

### 2.2 Result definitions

| Result | Meaning | Required treatment |
|---|---|---|
| PASS | The specific scripted criterion was met for the available mock evidence | Retain the exact evidence and confirm that the criterion is the approved requirement. |
| FINDING | The mock evidence indicates a condition that needs investigation or remediation | Link the finding and remediation item; confirm scope and business context before production action. |
| REVIEW | Evidence is incomplete or the requirement/context is not established | Obtain the missing evidence or owner decision before assigning a final control conclusion. |
| NOT ASSESSED | The assessment capability or required evidence is not implemented/available | Record as a coverage gap; do not infer PASS. |
| ERROR | Evidence collection failed or the response was invalid | Treat as an evidence limitation, not automatically as a security finding. |

**Important:** Collection success, valid JSON, or a passing test suite does not mean that the underlying AWS security control passed. Implementation status and assessment result are separate dimensions.

The labels **PASS**, **FINDING**, **REVIEW**, **NOT ASSESSED**, and **ERROR** are workpaper-level results for an individual control based on the evidence and scope available at the assessment date. They are not SOC 2 opinions, attestations, certifications, or an overall statement that the organization is compliant or non-compliant.

### 2.3 Implementation-state definitions

- **Collected:** The workflow retrieves the relevant configuration/evidence.
- **Automated check:** The script evaluates a defined technical condition.
- **Reviewer analysis:** A person must interpret policy content, business context, exceptions, or operational evidence.
- **Not implemented:** The workflow does not yet collect or evaluate the required information.
- **Partially implemented:** Some inputs are collected, but the complete control objective is not evaluated.

## 3. IAM control matrix

| Control ID | Control objective and proposed company requirement* | Technical reference (edition / applicability to confirm) | Potential SOC 2 TSC mapping** | AWS evidence and assessment method | Mock result / finding traceability | Implementation state and remediation |
|---|---|---|---|---|---|---|
| IAM-01 | **MFA and authentication:** Require MFA for human interactive access to AWS; use an approved workload identity pattern for automation. | AWS IAM Best Practices: MFA, federation, temporary credentials. CIS AWS Foundations: IAM authentication controls; exact edition/control ID to be pinned. | CC6.1, CC6.2 | `users/<user>/mfa-devices.json`; correlate identity purpose and console access with approved identity design. | **REVIEW / conditional finding:** IAM-F-001 — app-deployer has no registered MFA device; identity type and interactive access are unknown. | Device collection implemented; applicability review required. **RM-IAM-001**. |
| IAM-02 | **Password policy:** Define minimum password length, reuse, and other password requirements for IAM users where IAM-user passwords are permitted; prefer federation for workforce access. | AWS IAM password-policy guidance; CIS password-policy requirements (edition to confirm). | CC6.1 | `password-policy.json`; compare each returned setting to the approved password standard. | **REVIEW:** no finding currently mapped; approved company values and complete control evaluation must be confirmed. | Collection implemented; comparison to an approved baseline/reviewer sign-off remains required. No remediation item currently assigned. |
| IAM-03 | **Identity inventory and ownership:** Maintain an approved inventory of IAM users, groups, roles, owners, purposes, and membership; remove or govern identities no longer required. | AWS IAM Best Practices: review and remove unused identities and permissions. CIS identity/credential hygiene controls; edition to confirm. | CC6.1, CC6.2 | `users.json`, `groups.json`, `roles.json`, `users/<user>/groups.json`; compare inventory with an authoritative owner/application register. | **REVIEW:** inventory collection exists; no complete owner register or deprovisioning evidence is present. | Inventory collection implemented; business ownership and lifecycle analysis are reviewer tasks. |
| IAM-04 | **Access-key governance:** Prefer temporary credentials; any long-lived key must have a documented owner, business need, secure storage, monitoring, and approved rotation/review lifecycle. | AWS IAM Best Practices: temporary credentials and access-key management. CIS credential hygiene requirements; edition to confirm. | CC6.1, CC6.2 | `users/<user>/access-keys.json`, `access-key-*-last-used.json`; assess key status, age, last use, owner, storage, and approved lifecycle. | **REVIEW:** IAM-F-003 — active app-deployer key; age/last-use alone do not prove a violation. | Metadata collection implemented; secret-storage and business-need review are not collected. **RM-IAM-003**. |
| IAM-05 | **Managed-policy least privilege:** Review managed policies attached to users, groups, and roles; require permissions and resource scope to be justified by job/workload need. | AWS IAM Best Practices: least privilege and policy validation. CIS IAM policy controls; edition to confirm. | CC6.1, CC6.3 | `attached-policies.json`, group/role attachment files, `policy-metadata.json`, `default-version.json`; inspect actions, resources, conditions, and policy ownership. | **FINDING (synthetic):** IAM-F-002 — sara-admin fixture contains S3 read/list permissions on wildcard resources. Also see IAM-F-004 for overlapping grants. | Policy documents collected; semantic policy review is manual and effective permissions are not calculated. **RM-IAM-002**, **RM-IAM-004**. |
| IAM-06 | **Inline-policy review:** Inline policies must have a documented purpose, owner, least-privilege scope, and review history; avoid unnecessary duplicate or broad grants. | AWS IAM Best Practices: least privilege, policy validation, regular review. | CC6.1, CC6.3 | `users/<user>/inline-*.json`, `groups/<group>/inline-*.json`, `roles/<role>/inline-*.json`; inspect actions/resources/conditions and compare with managed/group grants. | **FINDING (hygiene):** IAM-F-004 — overlapping S3 object permissions across policy sources in the synthetic fixture. | Inline document collection implemented; reviewer analysis required. **RM-IAM-004**. |
| IAM-07 | **Role trust relationships:** Restrict role assumption to approved principals and required conditions; review cross-account and service trust relationships. | AWS IAM role and trust-policy best practices; exact AWS guidance to be selected for the target architecture. | CC6.1, CC6.3 | `roles/<role>/role.json`; inspect trusted principals, actions, conditions, external IDs where applicable, and owner approval. | **REVIEW:** trust documents are collected; no finding currently mapped and no complete trust-policy analysis is automated. | Trust-policy collection implemented; manual review required. |
| IAM-08 | **Effective permissions:** Determine effective access by evaluating identity/resource policies, group membership, permissions boundaries, session policies, SCPs, resource policies, and explicit denies. | AWS IAM policy evaluation and permissions-boundary / Organizations guidance. | CC6.1, CC6.3 | Requires multiple identity, resource, session, boundary, and Organizations policy sources plus policy evaluation. | **NOT ASSESSED:** complete effective-permissions analysis is outside the current implementation. | Not implemented. Treat as a material assessment coverage gap; do not claim least privilege has been fully verified. No remediation work item assigned yet. |
| IAM-09 | **Group membership and group grants:** Ensure group membership is approved and group policies are appropriate for the group's function; review direct and inherited access together. | AWS IAM Best Practices: least privilege and access review. | CC6.1, CC6.2, CC6.3 | `users/<user>/groups.json`, `groups/<group>/attached-policies.json`, `inline-policy-names.json`, and inline policy documents; correlate members and grants. | **FINDING (hygiene):** IAM-F-004 — overlapping direct/group/inline S3 grants in the fixture. | Group membership and policy collection implemented; effective access remains reviewer work. **RM-IAM-004**. |

## 4. Amazon S3 control matrix

| Control ID | Control objective and proposed company requirement* | Technical reference (edition / applicability to confirm) | Potential SOC 2 TSC mapping** | AWS evidence and assessment method | Mock result / finding traceability | Implementation state and remediation |
|---|---|---|---|---|---|---|
| S3-01 | **Public Access Block:** Block public bucket access by default; deviations require documented business justification, approval, scope, and review date. | CIS AWS Foundations Benchmark S3 public-access safeguards (edition to confirm); AWS S3 Block Public Access guidance. | CC6.1, CC6.3 | `<bucket>/public-access-block.json`; evaluate all four bucket-level settings and separately review account-level settings and policy/ACL paths. | **FINDING:** S3-F-001 — mock-application-logs has two settings false. The second mock bucket passed. Shared CloudTrail reference: CT-F-004. | Collection and scripted evaluation implemented. **RM-S3-001**. |
| S3-02 | **Encryption at rest:** Require encryption for stored objects according to data classification; specify when SSE-S3 or customer-managed KMS keys are required. | AWS S3 default encryption guidance; CIS S3 encryption controls where present in selected edition. | CC6.1; CC6.7 only where transmission protection is in scope (not a direct at-rest mapping). | `<bucket>/encryption.json` or the associated error record; inspect bucket default encryption and representative object encryption metadata. | **REVIEW:** S3-F-002 — no default-encryption configuration was returned by the mock API. This does not prove existing objects are unencrypted. | Bucket configuration collection implemented; object-level validation is not included. **RM-S3-002**. |
| S3-03 | **Versioning and recovery:** Set versioning, retention, and lifecycle according to approved recovery objectives, data-retention requirements, and cost constraints. | AWS S3 Versioning and data-protection guidance. CIS S3 versioning/MFA Delete controls only if applicable to selected edition and workload. | Potential Availability TSC mapping only if Availability is in scope; confirm with compliance owner. | `<bucket>/versioning.json`; compare state with approved recovery/retention design and review lifecycle configuration. | **FINDING / context-dependent:** S3-F-003 — mock-application-logs versioning is Suspended. | Versioning collection and scripted evaluation implemented; recovery and lifecycle validation are not. **RM-S3-003**. |
| S3-04 | **Bucket policy exposure:** Permit access only to approved principals/actions/resources; any public access must be explicitly approved and narrowly scoped. | CIS AWS Foundations S3 public-access safeguards (edition to confirm); AWS S3 policy and Block Public Access guidance. | CC6.1, CC6.3 | `<bucket>/policy-status.json`; inspect the full bucket policy, principals, actions, resource ARNs, conditions, and actual access paths. | **FINDING:** S3-F-004 — IsPublic is true for mock-application-logs. Shared CloudTrail reference: CT-F-005. Public status alone does not prove object readability. | Public-status collection and scripted classification implemented; full policy and access-path analysis are not. **RM-S3-004**. |
| S3-05 | **Object ownership and ACL governance:** Define the bucket/object ownership model and restrict ACL use according to approved cross-account upload requirements. | AWS S3 Object Ownership and ACL best practices. | CC6.1, CC6.3 | `<bucket>/ownership-controls.json` or error record; inspect ownership mode, ACL dependencies, writers, and cross-account integrations. | **REVIEW:** S3-F-005 — no ownership-controls configuration returned for mock-application-logs; absence alone is not proof of a vulnerability. | Configuration collection implemented; workload/ACL compatibility review required. **RM-S3-005**. |

## 5. AWS CloudTrail control matrix

| Control ID | Control objective and proposed company requirement* | Technical reference (edition / applicability to confirm) | Potential SOC 2 TSC mapping** | AWS evidence and assessment method | Mock result / finding traceability | Implementation state and remediation |
|---|---|---|---|---|---|---|
| CT-01 | **Regional coverage:** Maintain CloudTrail coverage across all required AWS Regions; document approved exclusions. | CIS AWS Foundations Benchmark CloudTrail multi-Region trail safeguard (edition to confirm); AWS CloudTrail security best practices. | CC7.2, CC7.3 | `trail-details.json`; inspect IsMultiRegionTrail and compare with approved account/Region coverage. | **FINDING:** CT-F-001 — mock-security-trail is not multi-Region. | Collection and scripted evaluation implemented. **RM-CT-001**. |
| CT-02 | **Logging operation:** Required trails must remain enabled; failures or unexpected stops must be detected and investigated. | CIS AWS Foundations CloudTrail enabled-trail safeguard (edition to confirm); AWS CloudTrail security best practices. | CC7.2, CC7.3 | `<trail>-status.json`; inspect IsLogging and, in a live engagement, corroborate with delivered log files and monitoring. | **FINDING:** CT-F-002 — mock-application-trail logging is disabled. | Status collection and scripted evaluation implemented; historical uptime and delivery monitoring are not assessed. **RM-CT-002**. |
| CT-03 | **Management-event coverage:** Capture required read and write management events; exclusions must be approved and documented. | CIS AWS Foundations CloudTrail management-event safeguard (edition to confirm); AWS CloudTrail event selector guidance. | CC7.2, CC7.3 | `<trail>-selectors.json`; inspect IncludeManagementEvents, read/write types, exclusions, and selector scope. | **FINDING:** CT-F-003 — mock-application-trail does not include management events. | Selector collection and scripted evaluation implemented; event-delivery verification is not. **RM-CT-003**. |
| CT-04 | **Log integrity validation:** Enable CloudTrail log-file integrity validation and retain sufficient evidence to verify log integrity where required. | CIS AWS Foundations CloudTrail log-file validation safeguard (edition to confirm); AWS CloudTrail log-file integrity validation guidance. | CC7.2, CC7.3 | `trail-details.json`; inspect LogFileValidationEnabled; a live assessment should also verify delivered digest files and validation procedure. | **PASS in recorded mock checks** for the configured fixtures; this is configuration-only evidence, not proof of ongoing integrity validation. | Configuration inspection implemented; digest verification and historical operation are not. |
| CT-05 | **Log encryption:** Protect CloudTrail log files at rest according to the approved encryption baseline; govern KMS key access and lifecycle if a customer-managed key is required. | CIS AWS Foundations CloudTrail encryption safeguard (edition to confirm); AWS CloudTrail encryption guidance. | CC6.1; CC6.7 only where transmission protection is in scope. | `trail-details.json`; inspect KmsKeyId and destination bucket encryption; validate KMS key policy/rotation separately where required. | **PASS in recorded mock checks** for the configured fixtures; the check is limited to the collected configuration attributes. | Configuration inspection implemented; KMS key-policy and key-lifecycle analysis are not. |
| CT-06 | **Log destination:** Send trail logs to an approved, durable, access-restricted S3 destination; validate delivery and ownership. | AWS CloudTrail security best practices: dedicated/centralized log bucket and least-privilege bucket access. | CC6.1, CC7.2 | `trail-details.json`; inspect S3BucketName and, in a live assessment, confirm delivery, bucket ownership, retention, and access segregation. | **PASS in recorded mock checks** for destination configuration; successful historical delivery is not established by destination name alone. | Destination configuration inspection implemented; delivery/retention/segregation validation is incomplete. |
| CT-07 | **Log-bucket public access safeguards:** Apply S3 Public Access Block to the CloudTrail destination bucket unless an approved exception exists. | CIS AWS Foundations S3 public-access safeguards (edition to confirm); AWS CloudTrail log-bucket security guidance. | CC6.1, CC6.3 | `<bucket>-public-access.json`; evaluate all four settings on the actual destination bucket and corroborate with S3 evidence. | **FINDING:** CT-F-004 — same underlying bucket condition as S3-F-001. | Collection and scripted evaluation implemented. Shared remediation: **RM-S3-001**. |
| CT-08 | **Log-bucket policy restrictions:** Restrict CloudTrail destination bucket access to approved delivery and audit principals; prohibit unintended public access. | AWS CloudTrail security best practices: least-privilege S3 bucket policy; CIS S3 public-access safeguard (edition to confirm). | CC6.1, CC6.3 | `<bucket>-policy-status.json`; inspect full policy, CloudTrail delivery permissions, principals, conditions, and actual read access. | **FINDING:** CT-F-005 — same underlying bucket policy classification as S3-F-004; actual object readability is not established. | Public-status collection implemented; full policy review is not. Shared remediation: **RM-S3-004**. |
| CT-09 | **S3 object data-event coverage:** Define which buckets and object-level read/write actions require monitoring based on data sensitivity, threat model, and investigation needs. | CIS AWS Foundations S3 object-level event safeguards (edition to confirm); AWS CloudTrail data-event selector guidance. | CC7.2, CC7.3 | `<trail>-data-events.json` and selector evidence; compare selected resources and read/write event types with approved monitoring requirements. | **REVIEW:** CT-F-006 — mock-application-trail does not select S3 object data events; applicability and scope must be confirmed. | Selector collection and scripted evaluation implemented; business/data classification and cost/coverage decisions remain open. **RM-CT-004**. |

## 6. Cross-service finding and remediation traceability

The consolidated register contains **15 service-level finding references representing 13 distinct themes**. The two S3/CloudTrail pairs below describe the same underlying bucket conditions and must not be counted as separate bucket risks or duplicate change requests.

| Underlying issue | Control references | Finding references | Remediation work item | Closure evidence expected |
|---|---|---|---|---|
| app-deployer MFA / identity type | IAM-01 | IAM-F-001 | RM-IAM-001 | Approved identity-purpose record and MFA enforcement evidence, or approved workload-role/federation design and successful test |
| sara-admin broad S3 resource scope | IAM-05 | IAM-F-002 | RM-IAM-002 | Reviewed policy, approval, positive and negative access tests |
| app-deployer active key | IAM-04 | IAM-F-003 | RM-IAM-003 | Key owner/storage review, tested replacement or approved exception, and old-key deactivation evidence if applicable |
| Overlapping direct/group/inline grants | IAM-05, IAM-06, IAM-09 | IAM-F-004 | RM-IAM-004 | Final policy inventory and successful deployment regression test |
| Incomplete bucket Public Access Block | S3-01, CT-07 | S3-F-001, CT-F-004 | RM-S3-001 | Fresh evidence for all four settings, policy review, and approved exception if applicable |
| Missing default-encryption configuration response | S3-02 | S3-F-002 | RM-S3-002 | Approved encryption baseline, representative object metadata, and fresh bucket configuration |
| Suspended bucket versioning | S3-03 | S3-F-003 | RM-S3-003 | Approved recovery/retention decision, fresh status, and recovery test or exception |
| Bucket policy classified as public | S3-04, CT-08 | S3-F-004, CT-F-005 | RM-S3-004 | Reviewed policy, approved change, fresh policy status, and authorized/unauthorized access tests |
| Ownership controls not returned | S3-05 | S3-F-005 | RM-S3-005 | Approved ownership/ACL design, fresh configuration, and representative upload/read tests |
| Trail not multi-Region | CT-01 | CT-F-001 | RM-CT-001 | Approved Region coverage decision and fresh trail configuration |
| Trail logging disabled | CT-02 | CT-F-002 | RM-CT-002 | Active status plus evidence of subsequent log delivery and monitoring |
| Management events not selected | CT-03 | CT-F-003 | RM-CT-003 | Approved selectors and sample delivered management events |
| S3 object data events not selected | CT-09 | CT-F-006 | RM-CT-004 | Approved data-event scope, selector evidence, and sample event delivery or documented exception |

## 7. Evidence and audit handover requirements

For each assessed control, the final evidence package should include, where applicable:

1. **Scope:** AWS account identifier, Regions, in-scope resources, collection date/time (UTC), and authorization reference. Do not publish sensitive identifiers in public artifacts.
2. **Source evidence:** Original JSON/API output, collection tool/version, command or API operation, and evidence path.
3. **Integrity:** Evidence hash or other approved integrity mechanism and a record of who collected/transferred the evidence.
4. **Requirement:** Approved company policy/control ID, applicable standard and exact edition, and any approved exception.
5. **Assessment workpaper:** Expected state, observed state, test procedure, result, reviewer, and rationale.
6. **Finding:** Finding ID, affected resource, risk/impact, severity rationale, evidence references, and qualification/limitation.
7. **Remediation:** Work-item ID, accountable owner, approval/change reference, implementation evidence, validation result, and closure reviewer.
8. **Operating effectiveness:** For a defined review period, obtain repeated evidence, monitoring records, access reviews, change tickets, and samples. A single point-in-time snapshot is not evidence that a control operated throughout a six-month period.

The current repository uses placeholders such as `<IAM_RUN>`, `<S3_RUN>`, and `<CLOUDTRAIL_RUN>` in consolidated documents. Replace these with actual timestamped run-directory names only when assembling a specific evidence package. Current mock evidence is generated locally and is not production/customer evidence.

## 8. Known coverage gaps and required follow-up

| Gap ID | Gap | Why it matters | Required next step |
|---|---|---|---|
| GAP-01 | No approved company security requirements were supplied | The assessment cannot make a customer-specific compliance determination without approved criteria. | Obtain security policies, IAM standard, encryption/data classification standard, logging/retention standard, exception process, and risk acceptance authority. |
| GAP-02 | CIS Benchmark edition is not pinned | Control identifiers and requirements can change between editions. | Agree the benchmark product, version, level, and applicability with the organization; then add exact control IDs and test mappings. |
| GAP-03 | SOC 2 mappings are illustrative | SOC 2 applicability depends on the system description, commitments, selected categories, and auditor interpretation. | Have the compliance owner/auditor confirm applicable Trust Services Criteria and evidence expectations. |
| GAP-04 | IAM effective permissions are not evaluated | Collected identity policies alone do not represent effective access. | Extend collection/review to resource policies, permissions boundaries, session policies, SCPs, and explicit denies; document limitations. |
| GAP-05 | S3 policy and object access are not fully inspected | Public-status classification alone does not prove that objects are readable publicly. | Collect and review the complete policy and relevant ACL/access paths; perform approved access tests. |
| GAP-06 | S3 object encryption, versioning, lifecycle, and ownership context are incomplete | Bucket-level configuration alone may not establish the state or recovery of existing data. | Inspect representative objects, lifecycle rules, data classification, ownership, and recovery requirements. |
| GAP-07 | CloudTrail historical delivery and retention are not validated | Configuration snapshots do not prove continuous log collection, integrity, or retention. | Validate delivered logs/digests, destination permissions, retention, monitoring, and historical operating evidence. |
| GAP-08 | No six-month operating-effectiveness evidence | A single mock or live snapshot cannot demonstrate operation over a historical period. | Define the review period and obtain recurring samples, change records, monitoring alerts, and control-owner attestations. |

## 9. Standards and reference register

The following references inform technical review. Record the exact version and access date in a real engagement's assessment workpapers.

- **AWS IAM Best Practices:** <https://docs.aws.amazon.com/IAM/latest/UserGuide/best-practices.html>
- **AWS CloudTrail Security Best Practices:** <https://docs.aws.amazon.com/awscloudtrail/latest/userguide/best-practices-security.html>
- **CIS AWS Foundations Benchmark:** <https://www.cisecurity.org/benchmark/amazon-web-services> — select the exact edition and level before assigning definitive CIS control IDs.
- **AWS Security Hub CIS Benchmark mapping:** <https://docs.aws.amazon.com/securityhub/latest/userguide/cis-aws-foundations-benchmark.html> — useful for understanding version-specific mappings; do not treat the Security Hub mapping as a substitute for selecting the organization's adopted benchmark.
- **AICPA Trust Services Criteria:** use the applicable AICPA-issued TSC version and the organization's SOC 2 scope. The CC references in this matrix are candidate mappings, not an assertion that any criterion is met.

## 10. Important limitations

- All results in this repository are generated from synthetic local Mock AWS CLI fixtures. No live customer AWS account was assessed.
- The findings and severity labels are simulation work items, not verified production vulnerabilities or customer-approved risk ratings.
- The `sara-admin` policy is a synthetic fixture, not the authoritative AWS-managed ReadOnlyAccess policy.
- A public bucket-policy classification does not prove that objects are publicly readable without reviewing the policy and validating access.
- Absence of a bucket default-encryption configuration response does not prove existing objects are unencrypted.
- Missing ownership controls or suspended versioning must be evaluated against the actual workload and approved requirements.
- Complete IAM effective-permissions analysis is not implemented.
- A point-in-time configuration snapshot cannot establish six months of operating effectiveness.
- SOC 2 mappings are illustrative only; this document is not an audit, attestation, certification, or compliance opinion.
- No remediation item is closed and no live AWS configuration has been changed. All remediation work items remain Open in the consolidated tracker.

---

*Document owner: Cloud Security Assessment workstream (role to be assigned in a real engagement).*  
*Review this matrix whenever scope, collection logic, benchmark edition, company requirements, findings, or remediation status changes.*
