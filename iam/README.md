# AWS IAM Hands-on Labs

These labs demonstrate **same-account role assumption** and **cross-account role assumption**, with explicit separation between role trust policies, caller identity policies, role permissions, and S3 bucket policies.

Source notes: [IAM Fundamentals](https://docs.google.com/document/d/1J9iYmanEhVomBD7r5H9YeAxJMGhMYrlK/edit).

## Labs
1. [Same-account: ops → ReportReader → S3](01-same-account-role/README.md)
2. [Cross-account: TwoYesCaller (Account A) → TwoYesLabRole (Account B)](02-cross-account-role/README.md)

## Authorization rules
- A role trust policy is a **resource-based policy on the IAM role**; it governs who may assume that role.
- The caller's identity policy can authorize `sts:AssumeRole` on the target role. In the cross-account lab, both caller authorization and target trust were needed.
- Once STS returns credentials, requests use the **assumed role session's identity**. Its effective permissions govern subsequent resource access.
- An S3 bucket policy is a **different resource policy**, attached to the S3 bucket. It was not needed for same-account S3 access by the assumed Account B role in this lab.
- Explicit denies and other applicable controls (SCPs, boundaries, session policies, resource policies) can still restrict access.
- Same-account role assumption can have nuances: direct trust of a user can authorize assumption without a separate identity-based allow in some configurations. Do not treat "two yeses" as a universal rule for every same-account case.

## Security
These files contain **no access keys or session credentials**. Account IDs and role-session ARNs below are recorded lab identifiers. Before reusing commands, replace IDs, ARNs and bucket names as appropriate.

## Verification status
The role names, session ARNs, and same-account test outcomes come from completed lab notes. Exact live JSON policy documents and the cross-account S3 bucket name have **not yet been retrieved from AWS**. Templates are marked as such; do not mistake them for exported original configurations.
