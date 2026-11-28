# Runbook: a canary was aborted

**Alert / signal:** Argo Rollouts reports `Degraded` for `demo-api`, or the analysis run shows `Failed`.

1. Confirm what happened:
   `kubectl argo rollouts get rollout demo-api -n demo`
   The stable ReplicaSet should be serving; the canary is scaled to 0.
2. Read the failed measurements:
   `kubectl -n demo get analysisrun -l rollouts-pod-template-hash --sort-by=.metadata.creationTimestamp`
   `kubectl -n demo describe analysisrun <name>`
3. Find the cause in the canary pods' logs and in Grafana (5xx by version).
4. Fix forward with a new commit, or revert the image-tag commit so Git matches what is running:
   `git revert <commit> && git push`
5. Once a good version is merged, Argo CD starts a fresh canary automatically.

**Do not** `kubectl edit` the Rollout: Argo CD self-heals back to Git within two minutes.
