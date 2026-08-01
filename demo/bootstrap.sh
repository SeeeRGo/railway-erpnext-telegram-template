#!/usr/bin/env bash
set -Eeuo pipefail

echo "Waiting for embedded MariaDB..."
for attempt in $(seq 1 120); do
  if mariadb-admin --socket=/run/mysqld/mysqld.sock --user=root ping --silent >/dev/null 2>&1; then
    break
  fi
  if [[ "$attempt" == "120" ]]; then
    echo "Embedded MariaDB did not become ready" >&2
    exit 1
  fi
  sleep 2
done

if [[ ! -f "$DATA_DIR/.database-password-configured" ]]; then
  mariadb --socket=/run/mysqld/mysqld.sock --user=root <<SQL
ALTER USER 'root'@'localhost' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
CREATE USER IF NOT EXISTS 'root'@'127.0.0.1' IDENTIFIED BY '${DB_ROOT_PASSWORD}';
GRANT ALL PRIVILEGES ON *.* TO 'root'@'127.0.0.1' WITH GRANT OPTION;
FLUSH PRIVILEGES;
SQL
  touch "$DATA_DIR/.database-password-configured"
fi

echo "Waiting for embedded Redis..."
for attempt in $(seq 1 120); do
  if redis-cli --no-auth-warning -h 127.0.0.1 -a "$REDIS_PASSWORD" ping 2>/dev/null | grep -q '^PONG$'; then
    break
  fi
  if [[ "$attempt" == "120" ]]; then
    echo "Embedded Redis did not become ready" >&2
    exit 1
  fi
  sleep 2
done

RAILWAY_BOOTSTRAP_ONLY=1 gosu frappe /usr/local/bin/railway-entrypoint
supervisorctl --configuration /etc/supervisor/conf.d/railway-demo.conf start app:*
echo "ERPNext demo is ready"
