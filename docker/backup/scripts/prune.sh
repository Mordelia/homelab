#!/bin/bash
# Weekly retention on the RECEIVING side (clients are append-only and cannot delete)
# Usage: homelab-backup-prune <repo name> <local repo path>
set -uo pipefail
REPO_NAME=$1; REPO_PATH=$2
exec >>/var/log/homelab-backup.log 2>&1
echo "$(date -Is) === prune $REPO_NAME"
F=/var/lib/node_exporter/textfile/prune-$REPO_NAME.prom
run() { docker run --rm -v "$REPO_PATH":/repo -v /root/.backup:/secrets:ro \
  -e RESTIC_REPOSITORY=/repo -e RESTIC_PASSWORD_FILE=/secrets/$REPO_NAME.pass restic/restic:latest "$@"; }
if run forget --keep-daily 7 --keep-weekly 4 --keep-monthly 6 --prune && run check; then s=1; else s=0; fi
mkdir -p "$(dirname $F)"
printf '# TYPE homelab_backup_prune_status gauge\nhomelab_backup_prune_status{backup="%s"} %s\n' "$REPO_NAME" $s > $F.tmp && mv $F.tmp $F
