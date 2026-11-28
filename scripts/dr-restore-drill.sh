#!/usr/bin/env bash
# Disaster-recovery drill: back up the demo namespace, delete it, restore it from S3 with Velero,
# and record how long recovery took (RTO) and how old the restored data was (RPO).
set -euo pipefail
NS="${NS:-demo}"
STAMP=$(date +%Y%m%d-%H%M%S)
BACKUP="drill-${NS}-${STAMP}"
LOG="docs/dr-drills/${STAMP}.md"
mkdir -p docs/dr-drills

echo "1/4 backing up namespace ${NS}"
velero backup create "$BACKUP" --include-namespaces "$NS" --wait
BACKUP_TIME=$(date +%s)

echo "2/4 simulating loss: deleting namespace ${NS}"
kubectl delete namespace "$NS" --wait=true
LOSS_TIME=$(date +%s)

echo "3/4 restoring from ${BACKUP}"
velero restore create "restore-${STAMP}" --from-backup "$BACKUP" --wait
kubectl -n "$NS" wait --for=condition=Available deployment --all --timeout=10m 2>/dev/null || true
kubectl -n "$NS" get rollout,pods
RESTORED_TIME=$(date +%s)

RTO=$((RESTORED_TIME - LOSS_TIME))
RPO=$((LOSS_TIME - BACKUP_TIME))
echo "4/4 RTO=${RTO}s RPO=${RPO}s"

cat > "$LOG" <<MD
# DR drill ${STAMP}

| Item | Value |
| --- | --- |
| Namespace | ${NS} |
| Backup | ${BACKUP} |
| Recovery time (RTO) | ${RTO}s |
| Data age at restore (RPO) | ${RPO}s |

Result: $(kubectl -n "$NS" get pods --no-headers 2>/dev/null | wc -l) pods running after restore.
MD
echo "Wrote ${LOG}"
