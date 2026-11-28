# ADR 0005: Canary releases gated on Prometheus error rate

**Status:** accepted

**Decision:** deploy `demo-api` as an Argo Rollouts canary (10%, then 50%, then 100%). Between steps an
`AnalysisTemplate` queries Prometheus for the 5xx ratio; two readings above 1% abort the rollout and the
stable version keeps serving.

**Trade-off:** traffic is split by replica count, not by load balancer weights. That keeps the setup simple
and works with any Gateway implementation; weighted routing through a Gateway API traffic-router plugin is
the next step if exact percentages matter.
