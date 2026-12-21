# Read a settlement report with IAM roles

December 21, 2026. Guided lab using synthetic data. Replace <ACCOUNT_A_ID> and <ACCOUNT_B_ID> everywhere. Bucket names are the original examples; use available names when replaying. Policies below reconstruct the minimum settings for the observed behavior. Console navigation permissions were added during the same-account exercise.

## 1. Same account: ops → TwoYesCaller → S3

1. In Account A (gatiaws), use an administrator to create or reuse the private general purpose bucket `swosti-s3-demo-bucket`. Upload a synthetic text file at the root with the key `report.txt`. Keep Block Public Access enabled.
2. Open IAM → Roles → Create role → Custom trust policy. Name the role **TwoYesCaller**. For an existing role, use Trust relationships → Edit trust policy. This example directly trusts the same-account user **ops**:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::<ACCOUNT_A_ID>:user/ops"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

3. Under Permissions → Add permissions → Create inline policy, add the object-read policy **S3-lab-read**:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::swosti-s3-demo-bucket/report.txt"
    }
  ]
}
```

4. To reproduce console browsing, add the following permissions. **BrowseSwostiLabBucket** was the suggested inline policy name; the same statements can also be added to an existing policy. Listing account buckets reveals their names and listing this bucket reveals its keys.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:ListAllMyBuckets",
      "Resource": "*"
    },
    {
      "Effect": "Allow",
      "Action": [
        "s3:ListBucket",
        "s3:GetBucketLocation"
      ],
      "Resource": "arn:aws:s3:::swosti-s3-demo-bucket"
    }
  ]
}
```

5. Sign in as ops, switch to TwoYesCaller, open S3 → the bucket → report.txt → Download. Observed: the original bucket-list request was denied; browsing and download succeeded after adding the navigation permissions. A direct same-account read can be allowed by the role's identity policy without a bucket-policy grant.

## 2. Cross account: TwoYesCaller → TwoYesLabRole → S3

1. In Account B (gati-iam-sandbox), use **OrganizationAccountAccessRole** for setup. Create or reuse the private bucket **swosti-iam-lab-b-20261221** in us-east-1 with SSE-S3. Upload **report.txt** at the root. Confirm the administrator can download it.
2. In Account A attach **AllowAssumeTwoYesLabRole** to **TwoYesCaller**:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "sts:AssumeRole",
      "Resource": "arn:aws:iam::<ACCOUNT_B_ID>:role/TwoYesLabRole"
    }
  ]
}
```

3. In Account B create or reuse **TwoYesLabRole** with this trust policy. Begin with zero role permissions policies for the baseline.

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Principal": {
        "AWS": "arn:aws:iam::<ACCOUNT_A_ID>:role/TwoYesCaller"
      },
      "Action": "sts:AssumeRole"
    }
  ]
}
```

4. In Account A CloudShell start as ops. The following Bash example obtains temporary credentials without printing them. Run the tests in a subshell. The role-to-role call uses Account A's role credentials. Successive console role switches use the original console sign-in identity instead.

```bash
assume_lab_role() {
  local creds
  creds=$(aws sts assume-role --role-arn "$1" --role-session-name "$2" \
    --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' --output text) || return 1
  read -r AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN <<< "$creds"
  export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
}
(
  set +x
  set -e
  aws sts get-caller-identity --query Arn --output text
  assume_lab_role 'arn:aws:iam::<ACCOUNT_A_ID>:role/TwoYesCaller' cross-account-practice
  aws sts get-caller-identity --query Arn --output text
  assume_lab_role 'arn:aws:iam::<ACCOUNT_B_ID>:role/TwoYesLabRole' baseline-read
  aws sts get-caller-identity --query Arn --output text
  aws s3api get-object --region us-east-1 --bucket swosti-iam-lab-b-20261221 --key report.txt /dev/null
)
```

5. Observe the caller progression: user/ops → assumed-role/TwoYesCaller/cross-account-practice → assumed-role/TwoYesLabRole/baseline-read. The baseline failed at **GetObject** with no identity-based allow. An AssumeRole error would indicate a different failed step.
6. In Account B attach the inline permission **ReadOneReport** to **TwoYesLabRole**:

```json
{
  "Version": "2012-10-17",
  "Statement": [
    {
      "Effect": "Allow",
      "Action": "s3:GetObject",
      "Resource": "arn:aws:s3:::swosti-iam-lab-b-20261221/report.txt"
    }
  ]
}
```

7. Repeat step 4 from ops. Observed: GetObject returned metadata for a 53-byte text/plain object. To display its contents replace only the get-object command inside the block with `aws s3 cp s3://swosti-iam-lab-b-20261221/report.txt - --region us-east-1`. The read is a same-account request from a B session to B's object. The earlier STS request crossed accounts.

## How many allows?

- Same-account S3 read: an applicable identity or resource-based allow can suffice, subject to applicable limits and explicit denies.
- Direct cross-account S3 read: the caller needs identity permission and the target needs a resource-based grant (typically a bucket policy). This route was not exercised.
- Cross-account AssumeRole: caller identity policy + destination role trust policy. For a same-account IAM user directly named in the trust policy, a separate caller identity allow is unnecessary. Trusting the account instead delegates the choice to caller-side permissions.
- An Organizations resource control policy (RCP) can limit access to supported member-account resources. It grants no permission. No RCP setup was part of this lab.

## Cost and cleanup

S3 storage and requests are billable. Use tiny synthetic files. After practice, delete the lab objects and empty lab-only buckets if no longer needed. Remove only the lab inline policies and roles you no longer need. Keep the organization administrative role. Cleanup is optional when retaining the environment for another session.

## Official references

- [STS AssumeRole, including the same-account exception](https://docs.aws.amazon.com/STS/latest/APIReference/API_AssumeRole.html)
- [Cross-account authorization](https://docs.aws.amazon.com/IAM/latest/UserGuide/reference_policies_evaluation-logic-cross-account.html)
- [S3 console policy examples](https://docs.aws.amazon.com/AmazonS3/latest/userguide/example-policies-s3.html)
- [Organizations RCPs](https://docs.aws.amazon.com/organizations/latest/userguide/orgs_manage_policies_rcps.html)
