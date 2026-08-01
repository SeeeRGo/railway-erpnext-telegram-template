#!/bin/sh
set -eu

if [ -z "${REDIS_PASSWORD:-}" ]; then
  echo "REDIS_PASSWORD is required" >&2
  exit 1
fi

if [ "$(id -u)" = "0" ]; then
  chown -R redis:redis /data
  exec gosu redis "$0" "$@"
fi

exec redis-server \
  --bind 0.0.0.0 \
  --protected-mode yes \
  --requirepass "$REDIS_PASSWORD" \
  --appendonly yes \
  --appendfsync everysec \
  --dir /data
