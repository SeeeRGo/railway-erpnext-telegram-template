# Railway Template Composer specification

Create a template in **Workspace Settings → Templates → New Template** and add these three
services from the same public GitHub repository. Set each service's root directory as shown.

## 1. MariaDB

- Name: `MariaDB`
- Root directory: `/mariadb`
- Volume mount: `/var/lib/mysql`
- Variables:
  - `MARIADB_ROOT_PASSWORD`: generated secret, 32 characters
  - `MARIADB_ROOT_HOST`: `%`
  - `MARIADB_AUTO_UPGRADE`: `1`
- Private networking only; do not create a public domain.

## 2. Redis

- Name: `Redis`
- Root directory: `/redis`
- Volume mount: `/data`
- Variables:
  - `REDIS_PASSWORD`: generated secret, 32 characters
- Private networking only; do not create a public domain.

## 3. ERPNext

- Name: `ERPNext`
- Root directory: `/erpnext`
- Volume mount: `/home/frappe/frappe-bench/sites`
- Public networking: generate a Railway domain, target port `8080`
- Health check: `/api/method/ping`
- Health-check timeout: `900` seconds
- Variables:

| Variable | Template value |
|---|---|
| `PORT` | `8080` |
| `SITE_NAME` | `frontend` |
| `DB_HOST` | `${{MariaDB.RAILWAY_PRIVATE_DOMAIN}}` |
| `DB_PORT` | `3306` |
| `DB_ROOT_PASSWORD` | `${{MariaDB.MARIADB_ROOT_PASSWORD}}` |
| `REDIS_HOST` | `${{Redis.RAILWAY_PRIVATE_DOMAIN}}` |
| `REDIS_PORT` | `6379` |
| `REDIS_PASSWORD` | `${{Redis.REDIS_PASSWORD}}` |
| `ERPNEXT_ADMIN_PASSWORD` | generated secret, 24 characters |
| `ERPNEXT_API_USER` | `integration@example.com` |
| `ERPNEXT_API_KEY` | generated secret, 24 hex characters |
| `ERPNEXT_API_SECRET` | generated secret, 32 hex characters |
| `ERPNEXT_COMPANY` | `ERPilot Demo` |
| `ERPNEXT_COMPANY_ABBR` | `EPD` |
| `ERPNEXT_COUNTRY` | `Russian Federation` |
| `ERPNEXT_CURRENCY` | `RUB` |
| `ERPNEXT_TIMEZONE` | `Europe/Samara` |
| `ERPNEXT_PROJECTS` | `Общие задачи,Операции,Продажи,Маркетинг` |

Do not set `RAILWAY_RUN_UID`: the image intentionally starts as root to fix Railway volume
ownership. Bootstrap, Gunicorn, workers, scheduler, WebSocket and Nginx workers then run as
the unprivileged `frappe` user; only Supervisor and the Nginx master retain control privileges.

Use Railway's alphanumeric/hex generator for keys and passwords. Avoid punctuation in the
Redis password because it is embedded in Redis URLs.

## Template metadata

- Title: `ERPNext for Telegram ERP`
- Description: `A persistent ERPNext v16 demo with MariaDB, Redis, workers, scheduler and an auto-configured API user for Convex integrations.`
- Category: `Admin & Backoffice`
- Tags: `erpnext`, `frappe`, `mariadb`, `redis`, `convex`, `telegram`
- Readme: use `/README.md`

Before publishing, deploy the template once, wait until `/api/method/ping` returns HTTP 200,
sign in with the generated administrator password, and create a Task through the integration
API. Publishing the template does not make generated secrets visible to other deployers.
