# Consolidated Security Findings Register — CloudNova Simulation

## 1. Purpose and assessment status

This register consolidates the simulated IAM, S3, and CloudTrail observations into one traceable workpaper.

**Environment:** Local Mock AWS CLI fixtures  
**Assessment basis:** Synthetic, point-in-time configuration snapshots  
**Status:** Simulated findings only; no production AWS account was assessed and no remediation has been applied or independently validated.

Evidence paths are relative to the timestamped directory created by the corresponding assessment run. Replace `<IAM_RUN>`, `<S3_RUN>`, and `<CLOUDTRAIL_RUN>` with the actual UTC run directory names when assembling a specific evidence package.

### Severity and priority interpretation

- **High / High:** A potentially material exposure or loss of a critical security capability. Validate scope promptly in a real environment.
- **Medium / Medium:** A meaningful control gap that should be addressed according to workload and organizational requirements.
- **Low / Low:** A hygiene or maintainability issue with comparatively limited direct impact.
- **Review / Review:** Evidence indicates a condition worth investigating, but the available evidence is insufficient to conclude that a security requirement has been violated.

Severity and priority are qualitative labels for this simulation, not a customer risk rating. Priority also considers the need to validate context before remediation.

## 2. Consolidated summary

| ID | Service | Finding / observation | Severity | Priority | Disposition |
|---|---|---|---|---|---|
| IAM-F-001 | IAM | app-deployer has no registered MFA device | Medium | Medium | Conditional; identity purpose and interactive access must be confirmed |
| IAM-F-002 | IAM | sara-admin synthetic policy grants S3 read/list actions on wildcard resources | Medium | Medium | Simulated finding |
| IAM-F-003 | IAM | app-deployer has an active long-lived access key | Review | Review | Validation required; age alone is not proof of a violation |
| IAM-F-004 | IAM | Duplicate S3 object permissions exist across direct, group, and inline policy sources | Low | Low | Simulated hygiene finding |
| S3-F-001 | S3 | mock-application-logs has incomplete Public Access Block settings | Medium | Medium | Simulated configuration gap |
| S3-F-002 | S3 | mock-application-logs has no bucket default-encryption configuration returned | Review | Review | Verify actual object encryption and organizational baseline |
| S3-F-003 | S3 | mock-application-logs versioning is Suspended | Medium | Medium | Confirm recovery and retention requirements |
| S3-F-004 | S3 | mock-application-logs policy is classified as public | High | High | Inspect the policy and validate intended exposure |
| S3-F-005 | S3 | mock-application-logs has no ownership-controls configuration returned | Review | Review | Confirm intended ownership and ACL model |
| CT-F-001 | CloudTrail | mock-security-trail is not configured as a multi-Region trail | Medium | Medium | Simulated finding; validate logging coverage requirement |
| CT-F-002 | CloudTrail | mock-application-trail logging is disabled | High | High | Simulated finding |
| CT-F-003 | CloudTrail | mock-application-trail does not include management events | High | High | Simulated finding |
| CT-F-004 | CloudTrail | mock-application-logs has incomplete Public Access Block settings | Medium | Medium | Shared underlying bucket with S3-F-001 |
| CT-F-005 | CloudTrail | mock-application-logs policy is classified as public | High | High | Shared underlying bucket with S3-F-004 |
| CT-F-006 | CloudTrail | mock-application-trail does not select S3 object data events | Review | Review | Confirm whether object-level data-event monitoring is required |

## 3. IAM findings

The following four findings are carried forward from `findings/iam-findings.md`. Their detailed observations, caveats, validation steps, and synthetic-fixture limitations remain authoritative in that service register.

### IAM-F-001 — app-deployer has no registered MFA device

- **Severity / Priority:** Medium / Medium
- **Control:** IAM-01
- **Evidence:** `evidence/iam/<IAM_RUN>/users/app-deployer/mfa-devices.json`
- **Impact:** If the identity is used for interactive authentication, the absence of a registered MFA device removes an additional authentication factor from that path.
- **Remediation:** Confirm identity ownership and purpose. Require MFA for human interactive access; for automation, prefer a workload role or federation with short-lived credentials.
- **Validation:** Verify the approved identity design and the applicable MFA enforcement or workload-identity replacement.
- **Qualification:** Device inventory alone does not prove console access is enabled or that MFA enforcement is absent.

### IAM-F-002 — sara-admin synthetic policy grants S3 read/list actions on wildcard resources

- **Severity / Priority:** Medium / Medium
- **Control:** IAM-05
- **Evidence:** `evidence/iam/<IAM_RUN>/users/sara-admin/attached-policies.json`; corresponding `managed-policies/<policy-id>/policy-metadata.json` and `default-version.json`
- **Impact:** Broad resource scope may permit S3 read/list access beyond the specific buckets required by the administrator's duties.
- **Remediation:** Confirm operational responsibilities and scope permissions to the minimum required bucket and object ARNs where feasible.
- **Validation:** Review the revised policy and test both required and prohibited access paths.
- **Qualification:** The policy is a synthetic fixture, not the authoritative AWS-managed ReadOnlyAccess policy.

### IAM-F-003 — app-deployer has an active long-lived access key

- **Severity / Priority:** Review / Review
- **Control:** IAM-04
- **Evidence:** `evidence/iam/<IAM_RUN>/users/app-deployer/access-keys.json`; `users/app-deployer/access-key-AKIAEXAMPLE123456-last-used.json`
- **Impact:** Long-lived credentials can be exposed through build systems, source repositories, workstations, or logs if not securely managed.
- **Remediation:** Identify the workload and owner, inspect secret storage, and assess migration to a workload role or short-lived credentials. Apply approved rotation and revocation procedures if a key remains necessary.
- **Validation:** Confirm ownership and storage, test the replacement credential path, and revoke the old key only after migration is confirmed.
- **Qualification:** The fixture shows an active key created 2026-01-15 and last used 2026-11-28, but contains no rotation standard or secret-storage evidence. Key age alone is not proof of a policy violation.

### IAM-F-004 — duplicate S3 object permissions across policy sources

- **Severity / Priority:** Low / Low
- **Control:** IAM-05 / IAM-06 / IAM-09
- **Evidence:** `evidence/iam/<IAM_RUN>/users/app-deployer/inline-ApplicationS3Access.json`; `users/app-deployer/attached-policies.json`; `groups/ApplicationDeployers/attached-policies.json`; corresponding managed-policy default-version document
- **Impact:** Duplicate grants do not necessarily increase the union of permissions, but create policy overlap and make future access reviews and changes harder.
- **Remediation:** Confirm the intended policy owner and consolidate overlapping grants after checking deployment dependencies.
- **Validation:** Review the final direct, group, and inline policy set and test the deployment workflow.
- **Qualification:** The duplicate attachment is deliberately present in the mock fixture to test evidence deduplication.

## 4. S3 findings

The S3 mock contains two buckets. The five observations below relate to `mock-application-logs`; the mock security bucket is configured differently. Evidence paths are relative to `evidence/s3/<S3_RUN>/`.

### S3-F-001 — Public Access Block settings are incomplete

- **Severity / Priority:** Medium / Medium
- **Control:** S3-01
- **Evidence:** `mock-application-logs/public-access-block.json`
- **Observed condition:** `IgnorePublicAcls` and `RestrictPublicBuckets` are false; the other two settings are true.
- **Impact:** Incomplete account/bucket public-access safeguards may allow public ACL or policy exposure paths that the disabled settings would otherwise restrict.
- **Remediation:** Confirm the bucket's intended access model and enable all four bucket-level Public Access Block settings unless a documented exception is approved.
- **Validation:** Re-collect the configuration and verify all four values are true; separately review account-level settings and the bucket policy.
- **Qualification:** This is a mock configuration result, not evidence of a production exposure.

### S3-F-002 — No bucket default-encryption configuration was returned

- **Severity / Priority:** Review / Review
- **Control:** S3-02
- **Evidence:** `mock-application-logs/encryption-error.txt` (expected API error: `ServerSideEncryptionConfigurationNotFoundError`); the assessment script does not produce `encryption.json` for this response.
- **Observed condition:** The mock API reports that no bucket default-encryption configuration is present.
- **Impact:** Depending on the environment and applicable baseline, the absence of an explicit bucket default-encryption configuration may indicate a configuration-governance gap.
- **Remediation:** Verify the encryption state of existing objects and the applicable AWS/default encryption behavior and organizational requirements. Configure an explicit bucket default-encryption policy if required by the approved baseline.
- **Validation:** Inspect representative object encryption metadata and re-run the bucket encryption check after any approved configuration change.
- **Qualification:** This response does not prove that stored objects are unencrypted. Do not state that data is stored in plaintext based on this evidence alone.

### S3-F-003 — Bucket versioning is Suspended

- **Severity / Priority:** Medium / Medium
- **Control:** S3-03
- **Evidence:** `mock-application-logs/versioning.json`
- **Observed condition:** The mock response reports `Status: Suspended`.
- **Impact:** New object versions may not be retained as expected, potentially reducing recovery options from accidental overwrite or deletion.
- **Remediation:** Confirm data-recovery, retention, and lifecycle requirements with the bucket owner; enable versioning if required by the approved data-protection design.
- **Validation:** Re-collect versioning status and test the expected recovery process in an approved non-production environment.
- **Qualification:** Versioning requirements depend on workload and retention design; suspension alone does not prove a policy violation.

### S3-F-004 — Bucket policy is classified as public

- **Severity / Priority:** High / High
- **Control:** S3-04
- **Evidence:** `mock-application-logs/policy-status.json`
- **Observed condition:** `PolicyStatus.IsPublic` is true.
- **Impact:** A public bucket policy can expose data if the policy grants access to objects or bucket operations that should not be public.
- **Remediation:** Inspect the actual bucket policy, identify the public principal and affected actions/resources, and remove or constrain unintended public access. Preserve only explicitly approved public access.
- **Validation:** Re-check policy status and test access from an unauthenticated context where appropriate.
- **Qualification:** The mock provides the public-status result, not the policy document or proof that sensitive objects are readable. Validate the exact policy scope before asserting data exposure.

### S3-F-005 — Bucket ownership controls are not configured

- **Severity / Priority:** Review / Review
- **Control:** S3-05
- **Evidence:** `mock-application-logs/ownership-controls-error.txt` (expected API error: `NoSuchOwnershipControls`); no `ownership-controls.json` is produced for this response.
- **Observed condition:** The mock API reports no bucket ownership-controls configuration.
- **Impact:** Depending on the bucket's ACL and cross-account upload model, ownership ambiguity can complicate access governance and object ownership.
- **Remediation:** Review the bucket's ACL usage, object writers, and cross-account requirements. Adopt the intended Object Ownership setting, such as Bucket owner enforced, where compatible.
- **Validation:** Re-collect ownership controls and verify the intended ACL/ownership behavior.
- **Qualification:** Missing ownership controls are not automatically a security vulnerability; the required setting depends on the bucket's access model.

## 5. CloudTrail findings

The CloudTrail mock evaluates nine controls for each of two trails. The six findings below are the six FINDING results described by the mock assessment. Evidence paths are relative to `evidence/cloudtrail/<CLOUDTRAIL_RUN>/`.

### CT-F-001 — mock-security-trail is not a multi-Region trail

- **Severity / Priority:** Medium / Medium
- **Control:** CT-01
- **Evidence:** `trail-details.json`
- **Observed condition:** `mock-security-trail.IsMultiRegionTrail` is false.
- **Impact:** Events occurring in regions outside the trail's configured coverage may not be captured by this trail.
- **Remediation:** Confirm the required regional coverage and configure a multi-Region trail if the security logging design requires centralized coverage across regions.
- **Validation:** Re-collect trail details and verify the multi-Region setting and expected regional event coverage.
- **Qualification:** The assessment's criterion expects multi-Region logging; confirm that this matches the intended architecture.

### CT-F-002 — mock-application-trail logging is disabled

- **Severity / Priority:** High / High
- **Control:** CT-02
- **Evidence:** `mock-application-trail-status.json`
- **Observed condition:** `IsLogging` is false; the mock status also reports that logging is stopped.
- **Impact:** The trail is not currently recording the events in its configured scope, reducing investigation and audit-trail visibility.
- **Remediation:** Confirm trail ownership and intended operational status, then enable logging and investigate why it was stopped.
- **Validation:** Re-collect trail status and confirm `IsLogging: true`; verify subsequent delivery through the approved monitoring process.

### CT-F-003 — mock-application-trail does not include management events

- **Severity / Priority:** High / High
- **Control:** CT-03
- **Evidence:** `mock-application-trail-selectors.json`
- **Observed condition:** The mock event selector has `IncludeManagementEvents: false`.
- **Impact:** Relevant control-plane activity may not be recorded by this trail, limiting visibility into changes to AWS resources and account configuration.
- **Remediation:** Confirm required read/write management-event coverage and configure selectors to capture the approved event categories.
- **Validation:** Re-collect event selectors and verify management events and the intended read/write scope are enabled.
- **Qualification:** This is a configuration finding in the mock. It is distinct from CT-F-002: enabling selectors does not itself restart a stopped trail.

### CT-F-004 — CloudTrail destination bucket has incomplete Public Access Block settings

- **Severity / Priority:** Medium / Medium
- **Control:** CT-07
- **Evidence:** `mock-application-logs-public-access.json`
- **Observed condition:** `IgnorePublicAcls` and `RestrictPublicBuckets` are false.
- **Impact:** Incomplete public-access safeguards on a CloudTrail log destination may increase the risk of unintended exposure, depending on the bucket policy and other access controls.
- **Remediation:** Review the destination bucket access model and enable all four Public Access Block settings unless a documented exception is approved.
- **Validation:** Re-collect all four settings and review the bucket policy and account-level public-access settings.
- **Qualification:** This is the same underlying bucket configuration recorded as S3-F-001; it is retained here to preserve CloudTrail control traceability, not to imply a second independent bucket exposure.

### CT-F-005 — CloudTrail destination bucket policy is classified as public

- **Severity / Priority:** High / High
- **Control:** CT-08
- **Evidence:** `mock-application-logs-policy-status.json`
- **Observed condition:** `PolicyStatus.IsPublic` is true.
- **Impact:** Public access to a CloudTrail log destination could expose sensitive audit records if the policy grants read access to log objects.
- **Remediation:** Inspect and constrain the destination bucket policy to the CloudTrail delivery service and approved log consumers; remove unintended public principals or actions.
- **Validation:** Re-check public policy status and verify only approved principals can read or write log objects.
- **Qualification:** This is the same underlying bucket policy recorded as S3-F-004. The mock does not include the full policy document or prove that log objects are publicly readable.

### CT-F-006 — mock-application-trail does not select S3 object data events

- **Severity / Priority:** Review / Review
- **Control:** CT-09
- **Evidence:** `mock-application-trail-data-events.json` (and selector context in `mock-application-trail-selectors.json`)
- **Observed condition:** No S3 object data-resource selector is present in the mock response.
- **Impact:** Object-level operations such as reads and writes may not be recorded by this trail, limiting investigations that require data-event visibility.
- **Remediation:** Confirm which buckets and object-level operations require monitoring, then configure narrowly scoped S3 data-event selectors and review the resulting event volume and cost.
- **Validation:** Re-collect selectors and verify the intended S3 object data resources are selected.
- **Qualification:** S3 data events can have cost and volume implications and are workload-dependent; absence is not automatically a policy violation without a defined monitoring requirement.

## 6. Cross-service correlation and de-duplication

The following CloudTrail findings concern the same synthetic S3 destination bucket as the S3 assessment:

- S3-F-001 and CT-F-004 both reference the Public Access Block configuration of `mock-application-logs`.
- S3-F-004 and CT-F-005 both reference the public-policy classification of `mock-application-logs`.

Keep both service/control references for traceability, but treat each pair as one underlying bucket condition when calculating unique risk themes or remediation work. A single approved bucket remediation may address both control references.

## 7. Evidence limitations and review rules

1. All results are generated from synthetic Mock AWS CLI fixtures. They are not production findings.
2. Evidence is point-in-time and does not demonstrate that controls operated effectively over a six-month period.
3. Evidence paths must be tied to a specific run timestamp before a reviewer treats them as a coherent package.
4. A missing configuration response must be interpreted according to the relevant control and workload context; it does not always prove an exploitable vulnerability.
5. Public policy status is a signal to inspect the actual policy and affected resources; do not claim that data was publicly readable unless that is established.
6. The IAM assessment does not calculate effective permissions across resource policies, permissions boundaries, session policies, SCPs, and explicit denies.
7. No remediation is represented as completed. Remediation and validation fields describe proposed actions only.
8. The register is a technical simulation workpaper, not a formal audit opinion, SOC 2 attestation, or certification.

---
*End of consolidated simulated findings register.*
