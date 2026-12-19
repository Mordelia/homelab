#!/bin/sh
# Dump of the panel database, picked up by the nightly NAS backup (02:30)
umask 077
cd "$(dirname "$0")" || exit 1
docker exec pterodactyl-db sh -c 'exec mariadb-dump --single-transaction -upterodactyl -p"$MYSQL_PASSWORD" panel' > panel.sql.tmp && mv panel.sql.tmp panel.sql || echo "$(date '+%F %T') dump failed"
