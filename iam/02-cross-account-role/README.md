# Lab 02 — Cross-account IAM role assumption

## Goal
From Account A, assume a trusted role in Account B and then use the Account B role's own permissions to access Account B resources.

## Verified identifiers
| Item | Value |
| --- | --- |
| Account A | `421206901391` |
| Caller role in Account A | `TwoYesCaller` |
| Account B | `601510715917` |
| Target role in Account B | `TwoYesLabRole` |
| Caller session | `arn:aws:sts::421206901391:assumed-role/TwoYesCaller/two-yes-test` |
| Successful target session | `arn:aws:sts::601510715917:assumed-role/TwoYesLabRole/test-one` |
| Target role ARN | `arn:aws:iam::601510715917:role/TwoYesLabRole` |

## Step-by-step
1. In Account A, establish a session as `TwoYesCaller` and verify `aws sts get-caller-identity`.
2. Attach an identity-based policy to the caller role allowing `sts:AssumeRole` on the Account B target role ARN.
3. In Account B, create `TwoYesLabRole` with a **trust policy** that authorizes the intended Account A principal to assume it.
4. Attach a **permissions policy to TwoYesLabRole** granting only the required actions on Account B resources.
5. From the Account A session, call:
```bash
aws sts assume-role \
  --role-arn arn:aws:iam::601510715917:role/TwoYesLabRole \
  --role-session-name test-one
```
6. Use the returned temporary credentials securely (never write them into this repository).
7. Verify `aws sts get-caller-identity` returns the Account B assumed-role ARN.
8. Test the authorized Account B resource and a negative case, recording the exact resource and outcome.

## Observed troubleshooting
Initial error:
```text
AccessDenied when calling AssumeRole:
arn:aws:sts::421206901391:assumed-role/TwoYesCaller/two-yes-test
is not authorized to perform sts:AssumeRole on
arn:aws:iam::601510715917:role/TwoYesLabRole
```
After permissions/trust configuration was updated, role assumption succeeded:
```text
arn:aws:sts::601510715917:assumed-role/TwoYesLabRole/test-one
```

## Why no Account B S3 bucket policy was required for the role session
The cross-account operation was **assuming the IAM role**. The target role's trust policy is the target-side resource-based authorization for that STS operation. After assumption, the caller became an **Account B role session**. An Account B role can access an Account B S3 object using its role identity policy alone, subject to other applicable controls. Direct access by an Account A principal to Account B S3, *without assuming an Account B role*, is a different authorization pattern and normally requires cross-account resource authorization on S3.

## Verify exact live policies
```bash
# In Account A:
aws iam get-role --role-name TwoYesCaller --query 'Role.AssumeRolePolicyDocument'
aws iam list-role-policies --role-name TwoYesCaller
aws iam list-attached-role-policies --role-name TwoYesCaller

# In Account B:
aws iam get-role --role-name TwoYesLabRole --query 'Role.AssumeRolePolicyDocument'
aws iam list-role-policies --role-name TwoYesLabRole
aws iam list-attached-role-policies --role-name TwoYesLabRole
```
Use `get-role-policy` for inline policies or `get-policy-version` for managed policies.

**Pending verification:** exact trust JSON, caller policy JSON, target permissions JSON, target S3 bucket/object, and S3 test output. Do not represent example policies as exact lab exports.
