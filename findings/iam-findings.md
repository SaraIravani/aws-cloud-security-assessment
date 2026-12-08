# IAM Findings Register — CloudNova Simulation

## 1. Purpose and status

This register records observations derived from the synthetic IAM fixtures in `tests/iam-mock-bin/aws`. It is a simulated analysis workpaper used to validate the evidence-to-finding workflow. It is not a statement about a production AWS account.

The evidence paths below are relative to one generated directory under `evidence/iam/<UTC-timestamp>/`. A reviewer should confirm each observation against the corresponding output from the same run before accepting a finding.

**Assessment basis:** synthetic point-in-time snapshot, 2026-12-08 scenario date.  
**Risk labels:** qualitative prioritization for this exercise only; not a customer risk rating.  
**Status:** Open in the simulation; no remediation has been applied or independently validated.

## 2. Findings summary

| ID | Title | Priority | Status | Primary control |
|---|---|---|---|---|
| IAM-F-001 | IAM user app-deployer has no registered MFA device | Medium | Open — simulated | IAM-01 |
| IAM-F-002 | sara-admin managed policy grants S3 read/list actions on wildcard resources | Medium | Open — simulated | IAM-05 |
| IAM-F-003 | app-deployer retains an active long-lived access key | Review | Open — validation required | IAM-04 |
| IAM-F-004 | app-deployer receives duplicate S3 object permissions through direct, group, and inline policy sources | Low | Open — simulated | IAM-05 / IAM-06 |

## 3. Detailed observations

### IAM-F-001 — IAM user app-deployer has no registered MFA device

- **Priority:** Medium (simulation)
- **Affected identity:** `app-deployer`
- **Evidence:** `users/app-deployer/mfa-devices.json`
- **Observed condition:** the mock response contains an empty `MFADevices` array.
- **Security relevance:** if this identity is permitted to authenticate interactively, the absence of a registered MFA device leaves that authentication path without this additional factor. The identity name suggests deployment use, but the fixture does not establish whether it is a human or non-human identity.
- **Recommendation:** confirm the identity owner and authentication purpose. For any human interactive access, require MFA and verify enforcement through the applicable access path. If it is an automation identity, prefer a workload role or federated short-lived credentials over an IAM user's long-lived credentials; do not attempt to solve a machine-identity design issue by registering a human MFA device.
- **Validation:** inspect the approved identity design and authentication path; verify the intended MFA enforcement or replacement with a workload role/federation.
- **Caveat:** device inventory alone does not prove that console access is enabled or that an MFA challenge is enforced.

### IAM-F-002 — sara-admin managed policy grants S3 read/list actions on wildcard resources

- **Priority:** Medium (simulation)
- **Affected identity:** `sara-admin`
- **Evidence:** `users/sara-admin/attached-policies.json`, `managed-policies/<sanitized-policy-arn>-<sha256>/policy-metadata.json`, and `managed-policies/<sanitized-policy-arn>-<sha256>/default-version.json`
- **Observed condition:** the synthetic default-version document allows `s3:Get*` and `s3:List*` with `Resource: "*"`.
- **Security relevance:** the resource wildcard is broader than a bucket-specific grant and may allow read/list access across S3 resources wherever the actions apply. Read-only access can still expose sensitive data.
- **Recommendation:** confirm the administrator's operational responsibilities and replace broad S3 resource scope with the minimum required bucket and object ARNs where feasible. Separate administrative duties from routine access.
- **Validation:** review the revised policy document and test required and prohibited access paths.
- **Caveat:** the policy named `ReadOnlyAccess` is a synthetic fixture. It is not the authoritative AWS-managed policy document and must not be represented as such.

### IAM-F-003 — app-deployer retains an active long-lived access key

- **Priority:** Review required; severity cannot be concluded from the fixture alone
- **Affected identity:** `app-deployer`
- **Evidence:** `users/app-deployer/access-keys.json` and `users/app-deployer/access-key-AKIAEXAMPLE123456-last-used.json`
- **Observed condition:** one access key is marked `Active`, was created on 2026-01-15, and was last used on 2026-11-28 in `s3` / `ca-central-1`. The scenario snapshot is dated 2026-12-08.
- **Security relevance:** the key is still active and recently used, so it appears operational rather than abandoned. Long-lived credentials increase exposure if copied into build systems, source repositories, developer workstations, or logs.
- **Recommendation:** identify the workload and owner, verify where the secret is stored, and determine whether an IAM role with short-lived credentials can replace it. If a long-lived key is temporarily unavoidable, apply the organization's approved rotation, storage, monitoring, and revocation requirements.
- **Validation:** confirm credential ownership and storage; test the replacement workload role; revoke the old key only after the owner confirms migration.
- **Caveat:** no credential-rotation standard or secret-storage evidence is present in this fixture. Key age alone is therefore a review trigger, not proof of a policy violation.

### IAM-F-004 — app-deployer receives duplicate S3 object permissions through direct, group, and inline policy sources

- **Priority:** Low (simulation)
- **Affected identity:** `app-deployer`
- **Evidence:** `users/app-deployer/inline-ApplicationS3Access.json`, `users/app-deployer/attached-policies.json`, `groups/ApplicationDeployers/attached-policies.json`, and the corresponding managed-policy default-version document
- **Observed condition:** the same synthetic managed policy is attached directly to `app-deployer` and to its `ApplicationDeployers` group. The user's inline policy independently grants `s3:GetObject` and `s3:PutObject` on `arn:aws:s3:::mock-application-logs/*`, so the same object permissions are represented through three policy paths.
- **Security relevance:** the duplicate grants do not, by themselves, increase the union of permissions, but they create unnecessary policy overlap and make future changes harder to review.
- **Recommendation:** confirm which policy source is intended to own the permission and consolidate the duplicate grant after checking deployment dependencies.
- **Validation:** inspect the final attached and inline policy set and verify that the deployment workflow retains only the required access.
- **Caveat:** the mock deliberately attaches the same managed policy to the user and its group to exercise evidence-collection deduplication. The policy document is collected once by ARN. The fixture does not establish whether this duplication exists in a real account.

## 4. Additional reviewed context (not findings)

| Identity / setting | Fixture observation | Assessment treatment |
|---|---|---|
| `sara-admin` MFA | One MFA device is listed | Registration is present in the fixture; enforcement is not proven |
| `sara-admin` access keys | No access keys listed | Informational; no key remediation indicated by this snapshot |
| `app-deployer` group membership | Member of `ApplicationDeployers` | The group has the same `ApplicationDeploymentPolicy` attached and one inline `s3:GetBucketLocation` grant; the group policy documents are collected |
| `application-runtime` trust policy | EC2 service principal may assume the role | Review against the intended workload; no issue is concluded from this fixture alone |
| `application-runtime` managed policy | Synthetic S3 read/list access is scoped to `mock-security-logs` bucket and objects | Resource scope is narrower than wildcard; still requires workload-owner validation |
| Account password policy | Mock response specifies 14-character minimum, character classes, 90-day maximum age, and reuse prevention of 12 | Configuration captured; no organizational baseline was supplied, so compliance is not asserted |

## 5. Evidence limitations and disposition

- All observations originate from synthetic fixtures. They are not production findings.
- The evidence is a single point-in-time snapshot and does not demonstrate operation over a six-month review period.
- Effective permissions are not calculated across resource policies, permissions boundaries, session policies, SCPs, and explicit denies.
- The mock policy documents are not authoritative AWS policy documents.
- No remediation has been executed. The recommendations are guidance only.
- Findings should be re-evaluated if the mock scenario changes; generated evidence from a single run should be retained locally and referenced by its timestamp.

---
*This register is a simulated technical workpaper, not a formal audit opinion, SOC 2 attestation, or certification.*
