# Lab 01 — Same-account IAM role to read one S3 object

## Goal
Allow IAM user `ops` to assume role `ReportReader` and read only `reports/demo.txt`, while denying access to `private/demo.txt` unless some other policy grants it.

## Recorded components
| Item | Value |
| --- | --- |
| IAM user | `ops` |
| Role | `ReportReader` |
| Role permissions policy | `ReadOneReport` |
| S3 bucket | `iam-role-lab` (recorded lab bucket; verify actual bucket name before replay) |
| Allowed object | `reports/demo.txt` |
| Negative test | `private/demo.txt` |
| Allowed action | `s3:GetObject` |

## Step-by-step
1. Identify caller: `aws sts get-caller-identity`. Confirm it is the intended `ops` principal.
2. Create the `ReportReader` IAM role. Its **trust policy** identifies who can call `sts:AssumeRole`; confirm the actual Principal from AWS before copying a template.
3. Attach role permissions named `ReadOneReport` permitting `s3:GetObject` on the report object ARN. Do not grant `private/demo.txt`.
4. Authorize the caller to assume `ReportReader` if required by the chosen trust arrangement.
5. Run `aws sts assume-role --role-arn <ROLE_ARN> --role-session-name report-test`. Configure returned temporary credentials in an isolated shell/profile; never commit them.
6. Verify `aws sts get-caller-identity` shows an assumed-role session.
7. With role credentials, run `aws s3api get-object --bucket <BUCKET> --key reports/demo.txt /tmp/report.txt`.
8. Repeat with `--key private/demo.txt`. Expect AccessDenied absent any other applicable Allow.

## Observed results
- The report read eventually succeeded: **"Synthetic report: 3 transactions reviewed. Report read succeeded."**
- The private-object test returned **AccessDenied**.
- During troubleshooting, a role session initially received **AccessDenied** on `s3:GetObject`; the permissions policy was checked/corrected and the IAM Policy Simulator was used.

## Lessons
- Trust policy answers **who can assume the role?**
- Role identity policy answers **what can its session do?**
- A same-account S3 object read can succeed without an S3 bucket policy if the role's identity-based permission allows it and no other controls block it.

## Exact policy retrieval (run in AWS CloudShell)
```bash
aws iam get-role --role-name ReportReader --query 'Role.AssumeRolePolicyDocument'
aws iam list-role-policies --role-name ReportReader
aws iam list-attached-role-policies --role-name ReportReader
aws iam get-role-policy --role-name ReportReader --policy-name ReadOneReport
# If ReadOneReport is managed instead of inline, inspect the attached policy ARN
# with get-policy and get-policy-version instead.
```
Do not infer an inline policy exists just from its name: `get-role-policy` returns NoSuchEntity for a managed policy.

**Pending:** export exact trust JSON, caller permission JSON, and role permission JSON from AWS. The README is a record of the lab, not a claim that the missing JSON was retrieved.
