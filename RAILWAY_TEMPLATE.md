# Railway Template Composer specification

The recommended demo template is the repository-root, single-service variant. It was
verified on Railway with App Sleeping enabled and keeps ERPNext, MariaDB and Redis data in
one persistent volume. A production-shaped three-service alternative is documented below.

## Recommended: low-cost single-service demo

The fastest way to create the Community Template is to deploy the repository root once and
choose **Generate Template** for that project. The Railway CLI equivalent is:

```bash
railway templates create --project <project-id> --environment production
```

Confirm these settings in Template Composer:

- Service name: `ERPNext Demo`
- Source: this public GitHub repository, branch `main`
- Root directory: repository root
- Volume mount: `/home/frappe/frappe-bench/sites`
- Public networking: generated Railway domain, target port `8080`
- Health check: `/api/method/ping`
- Health-check timeout: `900` seconds
- Restart policy: `On Failure`, maximum 5 restarts
- App Sleeping / Serverless: enabled

### Variables

| Variable | Template value |
|---|---|
| `PORT` | `8080` |
| `SITE_NAME` | `frontend` |
| `DB_ROOT_PASSWORD` | generated secret, 32 hex characters |
| `REDIS_PASSWORD` | generated secret, 32 hex characters |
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

Do not set `RAILWAY_RUN_UID`: the container starts as root only long enough to initialize
embedded services and fix Railway volume ownership. Application processes run as their
unprivileged users.

The first deployment can take 5–10 minutes. A sleeping demo can briefly return `502` while
Gunicorn starts; clients should retry idempotent reads before writing. The Telegram ERP
Convex adapter does this automatically.

## Alternative: production-shaped three-service stack

For independently scalable infrastructure, add three services from the same repository:

1. `MariaDB`, root directory `/mariadb`, volume `/var/lib/mysql`, private networking.
2. `Redis`, root directory `/redis`, volume `/data`, private networking.
3. `ERPNext`, root directory `/erpnext`, volume `/home/frappe/frappe-bench/sites`, public
   domain on port `8080`.

Use the same ERPNext variables as above, plus these service references:

| Variable | Template value |
|---|---|
| `DB_HOST` | `${{MariaDB.RAILWAY_PRIVATE_DOMAIN}}` |
| `DB_PORT` | `3306` |
| `DB_ROOT_PASSWORD` | `${{MariaDB.MARIADB_ROOT_PASSWORD}}` |
| `REDIS_HOST` | `${{Redis.RAILWAY_PRIVATE_DOMAIN}}` |
| `REDIS_PORT` | `6379` |
| `REDIS_PASSWORD` | `${{Redis.REDIS_PASSWORD}}` |

MariaDB needs `MARIADB_ROOT_PASSWORD` (generated), `MARIADB_ROOT_HOST=%` and
`MARIADB_AUTO_UPGRADE=1`. Redis needs a generated `REDIS_PASSWORD`. Keep both private.

## Template metadata

- Title: `ERPNext for Telegram ERP`
- Description: `Persistent ERPNext v16 with an auto-configured API user for Convex and Telegram integrations; includes a Serverless demo layout.`
- Category: `Admin & Backoffice`
- Tags: `erpnext`, `frappe`, `mariadb`, `redis`, `convex`, `telegram`
- Readme: `/README.md`

Before publishing, wait until `/api/method/ping` returns HTTP 200, sign in with the generated
administrator password, and create a Task through the integration API. Never copy live
passwords or API secrets into public template defaults; use Railway's secret generators.
