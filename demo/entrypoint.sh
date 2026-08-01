#!/usr/bin/env bash
set -Eeuo pipefail

bench_dir=/home/frappe/frappe-bench
export DATA_DIR="${DATA_DIR:-$bench_dir/sites/.railway-data}"
export DB_HOST=localhost
export DB_PORT=3306
export REDIS_HOST=127.0.0.1
export REDIS_PORT=6379
export PORT="${PORT:-8080}"
export SITE_NAME="${SITE_NAME:-frontend}"
export BACKEND=127.0.0.1:8000
export SOCKETIO=127.0.0.1:9000
export FRAPPE_SITE_NAME_HEADER="$SITE_NAME"

required_variables=(DB_ROOT_PASSWORD REDIS_PASSWORD ERPNEXT_ADMIN_PASSWORD ERPNEXT_API_KEY ERPNEXT_API_SECRET)
for variable_name in "${required_variables[@]}"; do
  if [[ -z "${!variable_name:-}" ]]; then
    echo "$variable_name is required" >&2
    exit 1
  fi
done

mkdir -p "$DATA_DIR/mysql" "$DATA_DIR/redis" "$bench_dir/logs" /run/mysqld
chown frappe:frappe "$bench_dir/sites"
find "$bench_dir/sites" -mindepth 1 -maxdepth 1 ! -name .railway-data \
  -exec chown -R frappe:frappe {} +
if [[ ! -f "$bench_dir/sites/common_site_config.json" ]]; then
  printf '{}\n' > "$bench_dir/sites/common_site_config.json"
fi
chown frappe:frappe "$bench_dir/sites/common_site_config.json"
chown -R mysql:mysql "$DATA_DIR/mysql" /run/mysqld
chown -R redis:redis "$DATA_DIR/redis"
chown -R frappe:frappe "$bench_dir/logs"

if [[ ! -d "$DATA_DIR/mysql/mysql" ]]; then
  echo "Initializing MariaDB data directory..."
  gosu mysql mariadb-install-db \
    --datadir="$DATA_DIR/mysql" \
    --auth-root-authentication-method=normal \
    --skip-test-db
fi

exec /usr/bin/supervisord --nodaemon --configuration /etc/supervisor/conf.d/railway-demo.conf
