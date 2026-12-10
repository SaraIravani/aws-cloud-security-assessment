# Terraform Reference Configuration

## Safety status

The files in this directory are **reference examples only**. Their extensions are
`.tf.example`, not `.tf`, so Terraform does not load them as an executable
configuration by default.

This repository's assessment workflow is mock-only. It must not connect to an
AWS account, create resources, or incur cloud charges. Do not rename these files
to `.tf`, run `terraform init`, or run `terraform apply` as part of the
assessment workflow.

The examples describe a possible hardened S3 bucket configuration for
illustrative learning. They are not required by the IAM, S3, or CloudTrail
mock assessment scripts or CI workflows.

## If the example is ever reused

Any future real infrastructure deployment must be treated as a separate,
explicitly authorized project with:
- a reviewed AWS account and region;
- approved budget and resource ownership;
- least-privilege deployment identity;
- reviewed Terraform plan and change approval;
- state storage, locking, backup, and secret-handling design;
- documented teardown and cost controls.

No such deployment is authorized or performed by this repository.
