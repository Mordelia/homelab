#!/bin/bash
# Nightly backup PB -> NAS (restic over rest-server, append-only)
set -uo pipefail
NAME=pb-to-nas
HOST=pb
STAGE=/srv/backups/staging
CACHE=/srv/backups/cache
LOG=/var/log/homelab-backup.log
exec >>"$LOG" 2>&1
. /usr/local/lib/homelab-backup/common.sh
mkdir -p "$STAGE" "$CACHE"
echo "$(date -Is) === start $NAME"

# Consistent copy of the Home Assistant SQLite DB (live file is excluded below)
docker exec homeassistant python3 -c "
import sqlite3
s = sqlite3.connect('/config/home-assistant_v2.db')
d = sqlite3.connect('/tmp/ha-backup.db')
s.backup(d); d.close(); s.close()" \
  && docker cp homeassistant:/tmp/ha-backup.db "$STAGE/home-assistant_v2.db" \
  && docker exec homeassistant rm -f /tmp/ha-backup.db \
  || fail "home assistant db copy"

ensure_repo
restic_run \
  -v "$STAGE":/src/db-dumps:ro \
  -v /home/docker/homeassistant/config:/src/homeassistant:ro \
  -v /home/xxxx/docker:/src/compose:ro \
  -- backup /src --host "$HOST" --tag nightly \
  --exclude "/src/homeassistant/home-assistant_v2.db*" \
  --exclude "/src/homeassistant/home-assistant.log*" \
  --exclude /src/homeassistant/.cache \
  --exclude "/src/compose/pihole/etc-pihole/pihole-FTL.db*" \
  --exclude /src/compose/pihole/etc-pihole/gravity_old.db \
  --exclude /src/compose/pihole/etc-pihole/listsCache \
  --exclude /src/compose/whisper/whisper-data \
  || fail "restic backup"

write_metric 1
echo "$(date -Is) === done $NAME"
