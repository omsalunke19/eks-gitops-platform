#!/usr/bin/env bash
# Ships a deliberately bad release (30% errors) to show Argo Rollouts aborting the canary
# and keeping the stable version live. Watch it with:
#   kubectl argo rollouts get rollout demo-api -n demo --watch
set -euo pipefail
ENV="${1:-dev}"
VALUES="charts/demo-api/values-${ENV}.yaml"
grep -q '^errorRate:' "$VALUES" && sed -i 's/^errorRate:.*/errorRate: "0.3"/' "$VALUES" || echo 'errorRate: "0.3"' >> "$VALUES"
git commit -am "demo(${ENV}): ship a bad canary (30% errors)"
git push
echo "Pushed. Generate traffic so the analysis has data:"
echo "  kubectl -n demo run load --rm -it --image=busybox:1.37 -- sh -c 'while true; do wget -qO- http://demo-api-canary/ >/dev/null; wget -qO- http://demo-api/ >/dev/null; done'"
echo "Revert afterwards: git revert HEAD && git push"
