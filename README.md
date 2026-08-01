# ERPNext for Telegram ERP on Railway

Production-shaped demonstration stack for the Telegram ERP application:

- ERPNext/Frappe v16 in one Railway service (web, Socket.IO, scheduler and workers);
- MariaDB with a persistent volume;
- Redis with AOF persistence;
- automatic first-run site creation and ERPNext setup;
- an integration user, API credentials, demo projects and an idempotency field for Convex tasks.

The startup scripts also handle Railway's root-owned volume mounts. ERPNext application
workloads run as `frappe` and Redis runs as `redis`; only Supervisor and the Nginx master keep
the privileges needed for process control and Docker log descriptors.

The all-in-one ERPNext service is intentional. Railway volumes can only be mounted by one
service, while the standard Frappe Docker Compose topology expects multiple containers to
share the `sites` directory.

## Local verification

Docker Compose uses development-only credentials from the file itself:

```bash
docker compose up --build
```

Open <http://localhost:18080> and sign in as `Administrator` with password
`railway-demo-admin`. The API integration user is `integration@example.com`; its local test
key and secret are defined in `docker-compose.yml`.

The first start creates the database and assets and can take 5–10 minutes. Follow progress
with:

```bash
docker compose logs -f erpnext
```

Stop the stack without deleting its data:

```bash
docker compose down
```

## Railway Community Template

Railway templates are assembled in the Template Composer rather than imported from a
repository manifest. The exact service, variable, volume, networking and health-check
settings are documented in [RAILWAY_TEMPLATE.md](./RAILWAY_TEMPLATE.md).

After deployment, copy these generated variables from the ERPNext service into the Convex
deployment used by the application:

```text
FRAPPE_URL=https://${{ERPNext.RAILWAY_PUBLIC_DOMAIN}}
FRAPPE_API_KEY=${{ERPNext.ERPNEXT_API_KEY}}
FRAPPE_API_SECRET=${{ERPNext.ERPNEXT_API_SECRET}}
FRAPPE_IDEMPOTENCY_FIELD=custom_external_task_id
```

Do not expose `ERPNEXT_ADMIN_PASSWORD`, database credentials, Redis credentials or the API
secret as public/client-side variables.
