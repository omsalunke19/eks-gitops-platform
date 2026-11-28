# EKS GitOps Platform

[![ci](https://github.com/omsalunke19/eks-gitops-platform/actions/workflows/ci.yml/badge.svg)](https://github.com/omsalunke19/eks-gitops-platform/actions/workflows/ci.yml)
![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC)
![EKS](https://img.shields.io/badge/AWS-EKS-FF9900)
![Argo CD](https://img.shields.io/badge/GitOps-Argo%20CD-EF7B4D)
![License](https://img.shields.io/badge/license-MIT-blue)

A production-style AWS platform built the way platform teams run it in 2026:

- **Infrastructure as code:** dev and prod Amazon EKS clusters built from one command with reusable Terraform modules.
- **GitOps:** Argo CD deploys everything from this repo, including the platform add-ons and the apps. Nothing is applied by hand.
- **Safe releases:** Argo Rollouts canaries (10% → 50% → 100%) that roll back automatically when the error rate passes 1%.
- **Shift-left security:** Trivy image scans and Checkov IaC scans on every pull request, SHA-pinned Actions, and keyless AWS access through OIDC.
- **Edge protection:** CloudFront and AWS WAF in front of the cluster, and the load balancer only accepts traffic from CloudFront.
- **Disaster recovery:** nightly Velero backups to S3, plus a scripted restore drill that records RTO and RPO.

---

## Architecture

```mermaid
flowchart LR
    user([Users]) --> cf[CloudFront]
    cf --> waf{{AWS WAF<br/>managed rules + rate limit}}
    waf --> alb[ALB<br/>CloudFront-only security group]

    subgraph vpc[VPC: 3 AZs, private subnets]
        alb --> gw[Gateway API<br/>HTTPRoute]
        subgraph eks[Amazon EKS]
            gw --> api[demo-api<br/>Argo Rollouts canary]
            argocd[Argo CD] -->|syncs| api
            prom[Prometheus] -->|error rate| rollouts[Argo Rollouts analysis]
            rollouts -->|promote or abort| api
            karp[Karpenter<br/>Spot + on-demand nodes]
            velero[Velero]
        end
    end

    velero -->|nightly backups| s3[(S3 backup bucket)]
    gh[GitHub Actions] -->|OIDC, no stored keys| ecr[(Amazon ECR)]
    gh -->|commits new image tag| repo[(This Git repo)]
    repo --> argocd
```

**How a change flows:** a pull request runs tests, Terraform validation, Checkov and Trivy. Merging to `main` builds the image, scans it, pushes it to ECR and commits the new tag to `values-dev.yaml`. Argo CD sees the commit and starts a canary. Prometheus measures the canary's error rate, and Argo Rollouts promotes it or rolls it back. Promoting to prod is a pull request that copies the tag to `values-prod.yaml`.

---

## What's in the repo

| Path | What it does |
| --- | --- |
| `terraform/bootstrap` | State bucket: versioned, KMS-encrypted, TLS-only, with S3-native locking |
| `terraform/modules/network` | 3-AZ VPC, NAT (single in dev, per-AZ in prod), VPC flow logs |
| `terraform/modules/eks` | EKS cluster, system node group, Karpenter, EKS Pod Identity roles for add-ons |
| `terraform/modules/edge` | CloudFront, WAF (AWS managed rules + per-IP rate limit, logged), security headers, CloudFront-only ALB security group |
| `terraform/modules/backup` | Velero S3 bucket with lifecycle rules, plus its Pod Identity role |
| `terraform/modules/github-oidc` | Keyless GitHub Actions roles scoped to this repo, branch and environment |
| `terraform/envs/{dev,prod}` | The two environments; only `terraform.tfvars` differs |
| `gitops/bootstrap` | Argo CD install values and the app-of-apps root for each environment |
| `gitops/clusters/{dev,prod}` | Argo CD Applications: Gateway API CRDs, load balancer controller, Karpenter, Prometheus/Grafana, Argo Rollouts, Velero, demo-api |
| `gitops/platform-config` | Karpenter node pools and the shared Gateway |
| `charts/demo-api` | Helm chart: Rollout, canary analysis, HPA, PDB, ServiceMonitor, HTTPRoute |
| `app/` | FastAPI demo service with Prometheus metrics and an error-injection switch, multi-stage non-root Dockerfile, tests |
| `.github/workflows` | `ci` (PR checks), `release` (build, scan, push, deploy), `terraform` (plan/apply), `drift-detection` (nightly) |
| `scripts/` | Canary rollback demo, DR restore drill, Terraform-output sync |
| `docs/adr`, `docs/runbooks` | Design decisions and on-call runbooks |

---

## Quick start

**You need:** an AWS account, AWS CLI v2, Terraform ≥ 1.11, kubectl, Helm 3, and the Argo Rollouts kubectl plugin.

> **Cost warning:** this creates real AWS resources (EKS control plane ~$0.10/hour, NAT gateways, nodes). Run `make destroy ENV=dev` when you're done.

```bash
# 1. Once per AWS account: create the Terraform state bucket
make state STATE_BUCKET=<globally-unique-name>

# 2. Build the dev environment and bootstrap Argo CD (one command)
make up ENV=dev

# 3. Write Terraform outputs (ECR URL, ALB security group, backup bucket) into the GitOps manifests
ACM_CERTIFICATE_ARN=<your-cert-arn> make sync-outputs ENV=dev
git commit -am "chore(dev): wire Terraform outputs" && git push

# 4. Watch Argo CD bring up the platform
kubectl -n argocd get applications
```

Then point CloudFront at the ALB: set `origin_domain_name` in `terraform/envs/dev/terraform.tfvars` to the ALB hostname from `kubectl -n gateway get gateway public`, and run `make up ENV=dev` again.

### CI setup (GitHub → AWS without stored keys)

After the first apply, add these as repository **variables** (Settings → Secrets and variables → Actions → Variables):

| Variable | Value from `terraform output` |
| --- | --- |
| `AWS_ECR_PUSH_ROLE_ARN` | `github_role_arns["ecr-push"]` |
| `AWS_TERRAFORM_PLAN_ROLE_ARN` | `github_role_arns["terraform-plan"]` |
| `AWS_TERRAFORM_APPLY_ROLE_ARN` | `github_role_arns["terraform-apply"]` |
| `ECR_REPOSITORY_URL` | `ecr_repository_url` |
| `TF_STATE_BUCKET` | your state bucket name |

Create GitHub **environments** named `dev` and `prod`, and add required reviewers to `prod`.

---

## Demos

**Automatic rollback on a bad release:**

```bash
./scripts/canary-demo.sh dev        # ships a version that fails 30% of requests
kubectl argo rollouts get rollout demo-api -n demo --watch
```

The canary gets 10% of pods, the analysis sees the 5xx rate pass 1%, and the rollout aborts. The stable version keeps serving the whole time.

**Disaster-recovery drill:**

```bash
./scripts/dr-restore-drill.sh       # backup → delete namespace → restore → record RTO/RPO
```

Each run writes a report to `docs/dr-drills/`.

---

## Security

- **No long-lived credentials anywhere.** CI uses GitHub OIDC, and pods use EKS Pod Identity.
- **Every action is pinned to a commit SHA** ([ADR 0003](docs/adr/0003-pin-actions-to-sha.md)). Dependabot raises update pull requests.
- **Merges are gated** on Trivy (HIGH/CRITICAL with a fix available), Checkov (Terraform, Kubernetes, Dockerfile and Actions), tests and `terraform validate`.
- **Traffic is locked down:** the ALB accepts only CloudFront's origin-facing IPs, WAF logs every request, and CloudFront adds HSTS and other security headers.
- **Containers are hardened:** non-root, read-only root filesystem, all capabilities dropped, seccomp `RuntimeDefault`.
- **Data is encrypted at rest with KMS** in ECR, the state bucket and the backup bucket.
- **Drift is caught nightly** by `terraform plan -detailed-exitcode`, which opens an issue when live infrastructure differs from code.

## Design decisions

| ADR | Decision |
| --- | --- |
| [0001](docs/adr/0001-gateway-api-over-ingress-nginx.md) | Gateway API with the AWS Load Balancer Controller (ingress-nginx was retired in March 2026) |
| [0002](docs/adr/0002-eks-pod-identity.md) | EKS Pod Identity instead of IRSA |
| [0003](docs/adr/0003-pin-actions-to-sha.md) | Pin GitHub Actions to commit SHAs |
| [0004](docs/adr/0004-s3-native-state-locking.md) | S3-native Terraform state locking, no DynamoDB |
| [0005](docs/adr/0005-canary-with-prometheus-analysis.md) | Canary releases gated on Prometheus error rate |

## Local checks

```bash
make test     # app unit tests
make lint     # terraform fmt, yamllint, checkov, helm lint
```

## License

MIT
