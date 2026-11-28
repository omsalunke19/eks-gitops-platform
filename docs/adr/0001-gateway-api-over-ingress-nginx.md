# ADR 0001: Gateway API with the AWS Load Balancer Controller, not ingress-nginx

**Status:** accepted

The community ingress-nginx controller was retired in March 2026 and no longer receives security fixes.
Kubernetes SIG Network recommends Gateway API as the replacement.

**Decision:** route traffic with Gateway API resources (`GatewayClass`, `Gateway`, `HTTPRoute`) served by the
AWS Load Balancer Controller, which provisions one ALB per Gateway.

**Consequences:** no in-cluster proxy to patch; routing is a standard, portable API; the ALB integrates natively
with security groups, ACM and CloudFront.
