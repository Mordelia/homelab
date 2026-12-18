#!/bin/bash
# Nightly backup NAS -> PB (restic over rest-server, append-only)
set -uo pipefail
NAME=nas-to-pb
HOST=nas7010
DATA=/srv/dev-disk-by-uuid-xxxx
STAGE=$DATA/backup-staging
CACHE=$STAGE/cache
LOG=/var/log/homelab-backup.log
exec >>"$LOG" 2>&1
. /usr/local/lib/homelab-backup/common.sh
mkdir -p "$STAGE/dumps" "$CACHE"
echo "$(date -Is) === start $NAME"

dump() { # $1 file, rest = command
  local out="$STAGE/dumps/$1"; shift
  "$@" | gzip > "$out.tmp" && [ "$(stat -c%s "$out.tmp")" -gt 1000 ] && mv "$out.tmp" "$out" || fail "dump $out"
}
dump nextcloud.sql.gz docker exec nextcloud-db-1 sh -c 'exec mariadb-dump -uroot -p"$MYSQL_ROOT_PASSWORD" --all-databases --single-transaction'
dump wikijs.sql.gz    docker exec wikijs-db-1 sh -c 'exec pg_dumpall -U "${POSTGRES_USER:-postgres}"'
dump mlp-tcg.sql.gz   docker exec mlp-tcg-db sh -c 'exec pg_dumpall -U "${POSTGRES_USER:-postgres}"'

ensure_repo
restic_run \
  -v "$STAGE/dumps":/src/db-dumps:ro \
  -v /var/lib/docker/volumes:/src/docker-volumes:ro \
  -v /home/xxxx/docker:/src/compose:ro \
  -v /root/wireguard/config:/src/wireguard:ro \
  -v "$DATA/nextcloud_data":/src/nextcloud-data:ro \
  -- backup /src --host "$HOST" --tag nightly \
  --exclude /src/docker-volumes/nextcloud_db_data \
  --exclude /src/docker-volumes/wikijs_db-data \
  --exclude /src/docker-volumes/mlp-tcg_mlp-tcg-db \
  --exclude /src/docker-volumes/monitoring_prometheus_data \
  --exclude "/src/nextcloud-data/appdata_*/preview" \
  --exclude /src/compose/mlp-tcg/backups \
  || fail "restic backup"

write_metric 1
echo "$(date -Is) === done $NAME"
