#!/bin/sh
# Dump of the Scanopy database, picked up by the nightly NAS backup (02:30)
umask 077
cd "$(dirname "$0")" || exit 1
docker exec scanopy-db pg_dump -U postgres scanopy > scanopy.sql.tmp && mv scanopy.sql.tmp scanopy.sql || echo "$(date "+%F %T") dump failed"
