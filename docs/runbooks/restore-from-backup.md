# Runbook: restore a namespace from backup

1. List backups: `velero backup get`
2. Restore: `velero restore create --from-backup <backup-name> --include-namespaces <ns> --wait`
3. Verify: `kubectl -n <ns> get pods` and the service health check.
4. Record RTO and RPO in `docs/dr-drills/`. The scripted drill does this for you:
   `./scripts/dr-restore-drill.sh`
