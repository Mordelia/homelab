# Shared helpers for homelab restic backups (sourced by the backup scripts)
TEXTFILE=/var/lib/node_exporter/textfile
SECRETS=/root/.backup
RESTIC_IMAGE=restic/restic:latest
mkdir -p "$TEXTFILE"

write_metric() { # $1 = 1 (success) | 0 (failure)
  local now last f="$TEXTFILE/backup-$NAME.prom"
  now=$(date +%s)
  last=$(grep -oP "homelab_backup_last_success_timestamp_seconds\{backup=\"$NAME\"\} \K[0-9]+" "$f" 2>/dev/null || echo 0)
  [ "$1" = 1 ] && last=$now
  cat > "$f.tmp" <<M
# HELP homelab_backup_last_status 1 if the last backup run succeeded, 0 otherwise
# TYPE homelab_backup_last_status gauge
homelab_backup_last_status{backup="$NAME"} $1
# HELP homelab_backup_last_run_timestamp_seconds Unix time of the last backup run
# TYPE homelab_backup_last_run_timestamp_seconds gauge
homelab_backup_last_run_timestamp_seconds{backup="$NAME"} $now
# HELP homelab_backup_last_success_timestamp_seconds Unix time of the last successful backup
# TYPE homelab_backup_last_success_timestamp_seconds gauge
homelab_backup_last_success_timestamp_seconds{backup="$NAME"} $last
M
  mv "$f.tmp" "$f"
}

fail() { echo "$(date -Is) ERROR: $*"; write_metric 0; exit 1; }

# restic in a throwaway container; extra docker args before "--", restic args after
restic_run() {
  local dargs=()
  while [ "$1" != "--" ]; do dargs+=("$1"); shift; done; shift
  docker run --rm --pull missing --network host \
    -e RESTIC_REPOSITORY_FILE=/secrets/$NAME.url \
    -e RESTIC_PASSWORD_FILE=/secrets/$NAME.pass \
    -e RESTIC_CACHE_DIR=/cache \
    -v "$SECRETS":/secrets:ro -v "$CACHE":/cache \
    "${dargs[@]}" "$RESTIC_IMAGE" "$@"
}

ensure_repo() {
  restic_run -- cat config >/dev/null 2>&1 || restic_run -- init || fail "repository init failed"
}
