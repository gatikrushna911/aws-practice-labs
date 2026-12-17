#!/usr/bin/env bash
set -euo pipefail
export AWS_PAGER=""

# Run as the lab setup identity in CloudShell Bash.
if [[ $# != 2 || ! $2 =~ ^[0-9]+-[0-9]+$ ]]; then
  echo "Usage: bash resume.sh inspect|repair|test LAB_SUFFIX" >&2
  exit 2
fi
role="ReportReader-$2"
bucket="iam-role-lab-$2"
object="reports/demo.txt"

case "$1" in
  inspect)
    aws sts get-caller-identity --query Arn --output text
    aws iam get-role-policy --role-name "$role" --policy-name ReadOneReport
    ;;
  repair)
    policy=$(printf '{"Version":"2012-10-17","Statement":[{"Effect":"Allow","Action":"s3:GetObject","Resource":"arn:aws:s3:::%s/%s"}]}' "$bucket" "$object")
    aws iam put-role-policy --role-name "$role" --policy-name ReadOneReport --policy-document "$policy"
    aws iam get-role-policy --role-name "$role" --policy-name ReadOneReport --query PolicyDocument
    ;;
  test)
    role_arn=$(aws iam get-role --role-name "$role" --query Role.Arn --output text)
    creds=$(aws sts assume-role --role-arn "$role_arn" --role-session-name first-lab --duration-seconds 900 --query 'Credentials.[AccessKeyId,SecretAccessKey,SessionToken]' --output text)
    read -r AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN <<< "$creds"
    export AWS_ACCESS_KEY_ID AWS_SECRET_ACCESS_KEY AWS_SESSION_TOKEN
    unset creds
    caller=$(aws sts get-caller-identity --query Arn --output text)
    [[ "$caller" == *":assumed-role/$role/first-lab" ]] || { echo "Unexpected caller" >&2; exit 1; }
    tmp=$(mktemp -d)
    trap 'rm -rf -- "$tmp"' EXIT
    aws s3api get-object --bucket "$bucket" --key "$object" "$tmp/report" >/dev/null
    cat "$tmp/report"
    if aws s3api get-object --bucket "$bucket" --key private/demo.txt "$tmp/private" 2>"$tmp/error"; then
      echo "Unexpected: private object read succeeded" >&2
      exit 1
    fi
    if ! grep -Fq '(AccessDenied)' "$tmp/error"; then
      cat "$tmp/error" >&2
      exit 1
    fi
    echo "Report read succeeded. Private read returned AccessDenied."
    ;;
  *) echo "Choose inspect, repair, or test" >&2; exit 2 ;;
esac
