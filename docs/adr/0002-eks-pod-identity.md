# ADR 0002: EKS Pod Identity for workload credentials

**Status:** accepted

Add-ons need AWS access: the load balancer controller, Karpenter, External Secrets and Velero.

**Decision:** use EKS Pod Identity associations (created in Terraform) instead of IRSA annotations.

**Consequences:** no per-cluster OIDC trust policies to maintain, credentials are short-lived and scoped to one
service account, and roles can be reused across clusters.
