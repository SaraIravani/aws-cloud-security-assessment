# AWS CloudTrail Security Assessment

![CloudTrail Assessment Workflow](../assets/cloudtrail-assessment-workflow.png)

**Assessment:** CloudTrail Security Configuration Review  
**Environment:** Mock AWS CLI  
**Region:** ca-central-1  
**Execution:** 12 Steps  
**Trails Assessed:** 2  
**Total Controls:** 18

---

## 1. Assessment Overview

This assessment automates the security review of AWS CloudTrail configurations.

The script discovers CloudTrail trails, retrieves their configuration, evaluates logging and event collection settings, inspects S3 log storage security, and generates a consolidated security report.

The assessment is executed using a mock AWS CLI environment. No real AWS resources are created or modified.

## 2. Assessment Workflow

```mermaid
flowchart TD
    A["Step 1: Initialize Environment"] --> B["Step 2: Discover CloudTrail Trails"]
    B --> C["Step 3: Retrieve Trail Details"]
    C --> D["Step 4: Collect Trail Configuration"]
    D --> E["Step 5: Multi-Region Assessment"]
    E --> F["Step 6: Logging Status"]
    F --> G["Step 7: Management Events"]
    G --> H["Step 8: Log File Validation"]
    H --> I["Step 9: Encryption and Storage"]
    I --> J["Step 10: S3 Bucket Security"]
    J --> K["Step 11: S3 Data Events"]
    K --> L["Step 12: Final Security Summary"]
```

## 3. Implementation – 12 Steps

### Step 1 – Initialize Assessment Environment

- Initialize the Bash assessment script.
- Configure the AWS region.
- Create a timestamped evidence directory.
- Prepare the assessment execution environment.

### Step 2 – Discover CloudTrail Trails

- Retrieve available CloudTrail trails.
- Identify trail names and associated regions.
- Save discovery results as JSON evidence.

### Step 3 – Retrieve Trail Details

- Retrieve detailed configuration for discovered trails.
- Identify associated S3 buckets and trail settings.
- Save trail details for subsequent assessment steps.

### Step 4 – Collect Trail Configuration

- Inspect CloudTrail configuration attributes.
- Retrieve relevant trail information.
- Prepare configuration data for security evaluation.

### Step 5 – Multi-Region Trail Assessment

- Check whether each trail is configured for multi-region logging.
- Compare the configuration against the project's security criteria.
- Report non-compliant configurations as findings.

### Step 6 – Logging Status Assessment

- Check whether CloudTrail logging is active.
- Identify trails where logging is stopped or disabled.
- Record the assessment result.

### Step 7 – Management Events Assessment

- Inspect event selector configuration.
- Verify management event collection.
- Identify missing management event logging.

### Step 8 – Log File Validation

- Verify whether log file integrity validation is enabled.
- Identify trails without integrity validation.
- Record the configuration evidence.

### Step 9 – Encryption and Storage Assessment

- Inspect CloudTrail encryption configuration.
- Check KMS encryption settings.
- Review the configured S3 log destination.

### Step 10 – S3 Bucket Security Assessment

- Inspect S3 Public Access Block configuration.
- Evaluate bucket policy exposure.
- Identify potentially public log storage buckets.

### Step 11 – S3 Data Events Assessment

- Retrieve CloudTrail event selectors.
- Inspect S3 object-level data event configuration.
- Identify trails that do not record S3 object data events.

### Step 12 – Final Security Summary

- Consolidate assessment results for all discovered trails.
- Count PASS, FINDING, and INFO results.
- Generate a final Markdown security report.
- Save the report in the timestamped evidence directory.

## 4. Security Controls

Each discovered trail is evaluated against nine security controls.

| Security Control | Assessment Objective |
|---|---|
| Multi-Region Trail | Verify multi-region logging |
| Logging Status | Confirm active logging |
| Management Events | Verify management event collection |
| Log File Validation | Check log integrity validation |
| KMS Encryption | Review encryption configuration |
| S3 Destination | Verify log storage destination |
| Public Access Block | Inspect public access restrictions |
| Bucket Policy | Identify public bucket exposure |
| S3 Data Events | Verify S3 object-level event logging |

## 5. Assessment Results

The latest mock execution successfully evaluated two CloudTrail configurations.

| Result | Count |
|---|---:|
| PASS | 12 |
| FINDING | 6 |
| INFO | 0 |
| **TOTAL** | **18** |

### Results Visualization

```mermaid
pie showData
    title CloudTrail Assessment Results
    "PASS" : 12
    "FINDING" : 6
```

### Trail-Level Findings

#### mock-security-trail

- PASS: 8 controls
- FINDING: 1 control
- Finding: Multi-region logging is disabled.

#### mock-application-trail

- PASS: 4 controls
- FINDING: 5 controls
- Findings:
  - CloudTrail logging is disabled.
  - Management events are not enabled.
  - S3 Public Access Block configuration is incomplete.
  - Bucket policy reports public access.
  - S3 object-level data events are not configured.

## 6. Evidence Collection

Each execution creates a timestamped evidence directory.

Example:

```text
evidence/
└── cloudtrail/
    └── 20261201T214018Z/
        ├── trail-details.json
        ├── trails.json
        ├── mock-security-trail-status.json
        ├── mock-security-trail-selectors.json
        ├── mock-security-trail-data-events.json
        ├── mock-application-trail-status.json
        ├── mock-application-trail-selectors.json
        ├── mock-application-trail-data-events.json
        └── final-security-summary.md
```

Evidence files contain the configuration data used by the assessment and support the final security findings.

## 7. Execution

Run the assessment using the mock AWS CLI:

```bash
PATH="$PWD/tests/mock-bin:$PATH" \
bash scripts/cloudtrail-assessment.sh
```

Validate Bash syntax:

```bash
bash -n scripts/cloudtrail-assessment.sh
bash -n tests/mock-bin/aws
```

## 8. Tools and Technologies

- AWS CloudTrail
- AWS CLI
- Bash
- jq
- JSON
- Linux
- Mock AWS CLI
- Markdown

## 9. Scope and Limitations

- This is a mock-based security assessment.
- No real AWS resources were created or modified.
- Results demonstrate the assessment logic against simulated configurations.
- Findings are not evidence of misconfiguration in a production AWS account.
- Multi-region logging is evaluated against this project's security criteria and should be aligned with actual organizational requirements.

---

## 10. Final Outcome

The CloudTrail assessment completed all 12 execution steps successfully.

**Final Results:**

- 2 CloudTrail configurations discovered.
- 18 security controls evaluated.
- 12 controls passed.
- 6 security findings identified.
- 0 informational results.

The implementation demonstrates automated CloudTrail security checks, S3 log storage inspection, evidence collection, and consolidated security reporting.



## 10. Negative Testing

The CloudTrail test suite includes opt-in deterministic failure scenarios for trail discovery:

| Scenario | Simulated response | Expected behavior |
|---|---|---|
| `malformed-trails` | Successful CLI exit with malformed JSON | Assessment reports invalid JSON and exits non-zero |
| `incomplete-trails` | Valid JSON without the required `Trails` array | Assessment reports a schema-incomplete response and exits non-zero |
| `api-failure-trails` | Simulated API `AccessDenied` failure | Assessment reports an API error and exits non-zero |

Trail discovery and trail-detail responses are now schema-validated before downstream processing. The mock scenarios are enabled only by `CT_MOCK_SCENARIO`; they are isolated from the S3 negative-test scenarios that share the same mock CLI. All tests run locally against mock responses and do not call real AWS APIs.
