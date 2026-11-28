#!/usr/bin/env bash
# Copies Terraform outputs (ECR URL, ALB security group, Velero bucket) into the GitOps manifests
# for one environment, so Argo CD deploys with the real values. Run after `make up ENV=<env>`.
set -euo pipefail
ENV="${1:?usage: sync-tf-outputs.sh dev|prod}"
CERT_ARN="${ACM_CERTIFICATE_ARN:-}"
cd "$(dirname "$0")/.."

out() { terraform -chdir="terraform/envs/$ENV" output -raw "$1"; }
ECR=$(out ecr_repository_url)
SG=$(out alb_security_group_id)
BUCKET=$(out velero_bucket)
QUEUE=$(out karpenter_queue_name)

sed -i.bak "s#REPLACE_ECR_REPOSITORY_URL#${ECR}#" charts/demo-api/values.yaml
sed -i.bak "s#REPLACE_ALB_SECURITY_GROUP_ID#${SG}#" "gitops/platform-config/${ENV}/gateway.yaml"
sed -i.bak "s#REPLACE_VELERO_BUCKET#${BUCKET}#" "gitops/clusters/${ENV}/platform/20-velero.yaml"
sed -i.bak "s#interruptionQueue: gitops-${ENV}#interruptionQueue: ${QUEUE}#" "gitops/clusters/${ENV}/platform/10-karpenter.yaml"
if [[ -n "$CERT_ARN" ]]; then
  sed -i.bak "s#REPLACE_ACM_CERTIFICATE_ARN#${CERT_ARN}#" "gitops/platform-config/${ENV}/gateway.yaml"
else
  echo "ACM_CERTIFICATE_ARN not set: the HTTPS listener stays a placeholder until you set it." >&2
fi
find . -name '*.bak' -delete
git --no-pager diff --stat
echo "Review the diff, then commit and push: Argo CD will pick the values up."
