#!/usr/bin/env bash
set -Eeuo pipefail

if (( EUID == 0 )); then
  mkdir -p /home/frappe/frappe-bench/sites /home/frappe/frappe-bench/logs
  chown -R frappe:frappe /home/frappe/frappe-bench/sites /home/frappe/frappe-bench/logs
  RAILWAY_BOOTSTRAP_ONLY=1 gosu frappe "$0" "$@"

  export SITE_NAME="${SITE_NAME:-frontend}"
  export BACKEND=127.0.0.1:8000
  export SOCKETIO=127.0.0.1:9000
  export FRAPPE_SITE_NAME_HEADER="$SITE_NAME"
  exec /usr/bin/supervisord --nodaemon --configuration /etc/supervisor/conf.d/erpnext.conf
fi

required_variables=(
  DB_HOST
  DB_ROOT_PASSWORD
  REDIS_HOST
  REDIS_PASSWORD
  ERPNEXT_ADMIN_PASSWORD
  ERPNEXT_API_KEY
  ERPNEXT_API_SECRET
)

for variable_name in "${required_variables[@]}"; do
  if [[ -z "${!variable_name:-}" ]]; then
    echo "$variable_name is required" >&2
    exit 1
  fi
done

export SITE_NAME="${SITE_NAME:-frontend}"
export DB_PORT="${DB_PORT:-3306}"
export REDIS_PORT="${REDIS_PORT:-6379}"
export ERPNEXT_API_USER="${ERPNEXT_API_USER:-integration@example.com}"
export ERPNEXT_COMPANY="${ERPNEXT_COMPANY:-ERPilot Demo}"
export ERPNEXT_COMPANY_ABBR="${ERPNEXT_COMPANY_ABBR:-EPD}"
export ERPNEXT_COUNTRY="${ERPNEXT_COUNTRY:-Russian Federation}"
export ERPNEXT_CURRENCY="${ERPNEXT_CURRENCY:-RUB}"
export ERPNEXT_TIMEZONE="${ERPNEXT_TIMEZONE:-Europe/Samara}"
export ERPNEXT_PROJECTS="${ERPNEXT_PROJECTS:-Общие задачи,Операции,Продажи,Маркетинг}"

cd /home/frappe/frappe-bench
mkdir -p sites logs
ls -1 apps > sites/apps.txt

echo "Waiting for MariaDB at ${DB_HOST}:${DB_PORT}..."
for attempt in $(seq 1 120); do
  if MYSQL_PWD="$DB_ROOT_PASSWORD" mariadb-admin ping \
    --host="$DB_HOST" --port="$DB_PORT" --user=root --silent >/dev/null 2>&1; then
    break
  fi
  if [[ "$attempt" == "120" ]]; then
    echo "MariaDB did not become ready in time" >&2
    exit 1
  fi
  sleep 2
done

echo "Waiting for Redis at ${REDIS_HOST}:${REDIS_PORT}..."
for attempt in $(seq 1 120); do
  if redis-cli --no-auth-warning -h "$REDIS_HOST" -p "$REDIS_PORT" \
    -a "$REDIS_PASSWORD" ping 2>/dev/null | grep -q '^PONG$'; then
    break
  fi
  if [[ "$attempt" == "120" ]]; then
    echo "Redis did not become ready in time" >&2
    exit 1
  fi
  sleep 2
done

redis_password_encoded="$({ printf '%s' "$REDIS_PASSWORD"; } | sed \
  -e 's/%/%25/g' -e 's/:/%3A/g' -e 's/@/%40/g' -e 's/\//%2F/g')"
redis_base_url="redis://:${redis_password_encoded}@${REDIS_HOST}:${REDIS_PORT}"

bench set-config --global db_host "$DB_HOST"
bench set-config --global --parse db_port "$DB_PORT"
bench set-config --global redis_cache "${redis_base_url}/0"
bench set-config --global redis_queue "${redis_base_url}/1"
bench set-config --global redis_socketio "${redis_base_url}/1"
bench set-config --global --parse socketio_port 9000
bench set-config --global --parse serve_default_site True

if [[ ! -f "sites/${SITE_NAME}/site_config.json" ]]; then
  echo "Creating ERPNext site ${SITE_NAME}..."
  bench new-site "$SITE_NAME" \
    --mariadb-user-host-login-scope='%' \
    --db-root-username=root \
    --db-root-password="$DB_ROOT_PASSWORD" \
    --admin-password="$ERPNEXT_ADMIN_PASSWORD" \
    --install-app=erpnext \
    --set-default
else
  bench use "$SITE_NAME"
fi

if ! bench --site "$SITE_NAME" list-apps --format text | grep -Eq '^railway_erpnext([[:space:]]|$)'; then
  bench --site "$SITE_NAME" install-app railway_erpnext
fi

bench --site "$SITE_NAME" migrate
bench --site "$SITE_NAME" execute railway_erpnext.setup.bootstrap
bench --site "$SITE_NAME" enable-scheduler

if [[ -n "${RAILWAY_PUBLIC_DOMAIN:-}" ]]; then
  bench --site "$SITE_NAME" set-config host_name "https://${RAILWAY_PUBLIC_DOMAIN}"
fi

if [[ "${RAILWAY_BOOTSTRAP_ONLY:-0}" == "1" ]]; then
  exit 0
fi

export BACKEND=127.0.0.1:8000
export SOCKETIO=127.0.0.1:9000
export FRAPPE_SITE_NAME_HEADER="$SITE_NAME"

exec /usr/bin/supervisord --nodaemon --configuration /etc/supervisor/conf.d/erpnext.conf
