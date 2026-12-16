# NovaMarket Infrastructure

The central local-development entry point for NovaMarket's independently owned
services, shared infrastructure, documentation, and repository automation.

## Quick start

Prerequisites: Git, Docker with the Compose plugin, and PowerShell 7 (PowerShell
5.1 is supported for the Windows scripts).

From this directory:

```powershell
.\scripts\setup\setup.ps1
docker compose up --build
```

`setup.ps1` clones missing repositories next to this directory using the
developer's existing Git authentication and creates `.env` only when it does
not already exist. It never replaces existing local changes. If a private npm
package is used during a build, provide a GitHub Packages token as
`NODE_AUTH_TOKEN` in `.env`.

To run the source-mounted development overlay:

```powershell
docker compose -f docker-compose.yml -f docker-compose.dev.yml up --build
```

Stop containers without deleting data with `docker compose down`. Named
database and broker volumes are retained; do not use `down --volumes` unless
you intend to remove local data.

## Local endpoints

| Component | URL |
|---|---|
| API Gateway | `http://localhost:3000` |
| Buyer frontend | `http://localhost:5173` |
| Seller frontend | `http://localhost:5174` |
| Admin frontend | `http://localhost:5175` |
| MockMobileProvider | `http://localhost:4010` |
| MockWallet frontend | `http://localhost:5176` |
| PostgreSQL | `localhost:5432` |
| RabbitMQ AMQP | `localhost:5672` |
| RabbitMQ management UI | `http://localhost:15672` |
| Redis | `localhost:6379` |

Ports are configurable in `.env`. PostgreSQL initializes one database per
service from `postgres/init.sql`.

## Repository map and docs

The gateway is the public HTTP entry point. Backend services own their
individual business logic and databases. The ecosystem also includes three
role-specific web frontends, shared TypeScript/gRPC packages, analytics, and
local payment mocks.

- [Documentation index](./docs/README.md)
- [Repository inventory and synchronized READMEs](./docs/repositories/README.md)
- [Architecture overview](./docs/architecture/overview.md)
- [Local configuration and external credentials](./docs/config/local-development.md)
- [Repository synchronization scripts](./docs/repositories/workflow.md)
- [AsyncAPI status](./docs/specs/asyncapi-status.md)

The existing `novamarket-asyncapi.yaml` is preserved as supplied. Its contents
have not been regenerated or marked as implemented as part of this
infrastructure setup.

## Testing and validation

Run `docker compose --env-file .env.example config --quiet` to validate the
base Compose model, or include `-f docker-compose.dev.yml` to validate the
development overlay. A successful configuration check does not prove that
service images build or that external integrations are available.

Run the supported repository test commands with
`.\scripts\testing\test-all.ps1`, or select `test-backend.ps1`,
`test-frontend.ps1`, `test-integration.ps1`, or `test-e2e.ps1`. Results and
unsupported test types are written to the ignored `reports/test-report.csv`.
Integration and end-to-end tests run only when a repository declares an
explicit matching command; the runner does not invent service test workflows.

Firebase, SMTP, and private GitHub Packages access may require
developer-provided credentials; production credentials must never be used for
local development.