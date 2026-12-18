# NovaMarket Ecosystem

NovaMarket is a multi-vendor marketplace for Madagascar, built as a set of
independently owned backend services, three role-specific web applications, a
single public API Gateway, shared TypeScript/gRPC packages, and local payment
simulators. This repository is the central entry point for **understanding,
configuring, running, testing, validating, and maintaining** the whole
ecosystem.

> **Status of verification:** Compose configurations (base, dev overlay, test)
> pass static validation, specifications validate statically, and setup/status
> scripts were exercised. The Docker daemon was **not reachable** on the
> authoring machine, so container image builds, full-stack startup, live
> database migrations, and cross-service integration/E2E runs could not be
> verified here. See [Validation and known limitations](#validation-and-known-limitations).

## Objectives and capabilities

- Discover products, categories, and independent stores; manage favorites and
  cart; simulate checkout and delivery tracking.
- Buyer, seller, and administrator portals backed by one public HTTP gateway.
- Seller onboarding and administration, catalogue/inventory, checkout and
  orders, mobile-money payment initiation, payouts, provider callbacks, and
  delivery assignment/tracking.
- Personal-data export jobs and streaming worker (optional profile; requires
  Firebase credentials).
- Local MVola/Orange Money simulator (`MockMobileProvider`) and wallet UI
  (`MockWallet`) so the payment flow can be exercised without real money or
  production provider credentials.
- Analytics/ML service scaffold (`Nova_analytics_service`); its `src/main.py`
  is currently empty, so it is not started by the default Compose stack.

## High-level architecture

```mermaid
flowchart LR
    subgraph Clients
      Buyer[Buyer frontend :5173]
      Seller[Seller frontend :5174]
      Admin[Admin frontend :5175]
      Wallet[MockWallet :5176]
    end
    Buyer --> Gateway[Nova API Gateway :3000]
    Seller --> Gateway
    Admin --> Gateway
    Wallet --> MockProvider[MockMobileProvider :4010]
    Gateway --> Auth[Auth :3001]
    Gateway --> User[User :3002]
    Gateway --> Product[Product :3003]
    Gateway --> Store[Store :3004]
    Gateway --> Order[Order :3005]
    Gateway --> Payment[Payment :3006]
    Gateway --> Delivery[Delivery :3007]
    Gateway --> AdminSvc[Admin :3008]
    Gateway --> Notification[Notification :3009]
    Gateway -. optional .-> Export[Export :3010]
    Order -- gRPC --> Product
    Order -- HTTP --> Payment
    Order -- HTTP --> Delivery
    Payment --> MockProvider
    Notification --> MockProvider
    MockProvider --> PG[(PostgreSQL)]
    Auth --> PG
    User --> PG
    Product --> PG
    Store --> PG
    Order --> PG
    Payment --> PG
    Delivery --> PG
    AdminSvc --> PG
    Notification --> PG
    Export --> PG
    Auth --> Redis[(Redis)]
    Gateway --> Redis
    Delivery --> Redis
    Product --> Rabbit[(RabbitMQ)]
    Auth --> Rabbit
    Notification --> Rabbit
    Order --> Rabbit
    Payment --> Rabbit
    Delivery --> Rabbit
    Notification --> Mailpit[Mailpit SMTP/UI :8025]
    Analytics[Analytics scaffold] -.-> Timescale[(TimescaleDB :5433)]
```



See [docs/architecture](./docs/architecture/overview.md) for detailed flows.

## Services and applications

### Backend services

| Service | Local port | Stack | Own database | Main dependencies |
|---|---|---|---|---|
| API Gateway (`Nova-api-gateway`) | 3000 | Node 22, TypeScript, Fastify 5 | none | Redis, all HTTP upstreams |
| Auth (`nova-auth-service`) | 3001 | Node 22, TypeScript, Fastify, Prisma | `nova_auth_service` | Redis, RabbitMQ, User HTTP |
| User (`Nova_user_service`) | 3002 | Node 22, TypeScript, Fastify, Prisma | `nova_user_service` | Product gRPC, Order/Delivery gRPC |
| Product (`Nova_product_service`) | 3003 | Node 22, TypeScript, Fastify, Prisma | `nova_product_service` | RabbitMQ, Store gRPC |
| Store (`Nova_store_service`) | 3004 | Node 22, TypeScript, Fastify, Prisma | `nova_store_service` | Admin gRPC |
| Order (`Nova_order_service`) | 3005 | Java 17, Spring Boot 4.1.1, Flyway | `nova_order_service` | RabbitMQ, Product gRPC, Payment/Delivery HTTP |
| Payment (`Nova_payment_service`) | 3006 | Java 17, Spring Boot 4.1.1, Flyway | `nova_payment_service` | RabbitMQ, Mock/live provider |
| Delivery (`Nova_delivery_service`) | 3007 | Java 17, Spring Boot 4.1.1, Flyway | `nova_delivery_service` | PostgreSQL, Redis, RabbitMQ, Order HTTP |
| Admin (`nova_admin_service`) | 3008 | Node 22, TypeScript, Fastify, Prisma | `nova_admin_service` | Auth/Store HTTP, gRPC server :50052 |
| Notification (`Nova_notification_service`) | 3009 | Node 22, TypeScript, Fastify, Prisma | `nova_notification_service` | RabbitMQ, SMTP, SMS mock |
| Export (`Nova_export_service`) | 3010 (profile `export`) | Node 22, TypeScript, Fastify, pg, Firebase Admin | `novamarket_exports` | RabbitMQ, Firebase Storage |
| Analytics (`Nova_analytics_service`) | none | Python 3.14+, FastAPI (scaffold) | TimescaleDB `nova_analytics` planned | Not runnable yet |
| Data export worker (`novamarket-data-export-worker`) | none (profile `export`) | Node 22+, TypeScript, RabbitMQ, Firebase Storage | via export API | Export API + domain services + Firebase |

### Frontends, shared libraries and mocks

| Component | Local URL / role | Stack |
|---|---|---|
| Buyer (`Nova-Market-Buyer`) | http://localhost:5173 | React 19, TypeScript, Vite 8, Tailwind 4, React Router 7 |
| Seller (`Nova_Market_Seller`) | http://localhost:5174 | React 19, TypeScript, Vite 8, Tailwind 4 |
| Admin (`Nova_Market_admin`) | http://localhost:5175 | React 19, TypeScript, Vite 8, Tailwind 4, Firebase |
| MockMobileProvider (`MockMobileProvider`) | http://localhost:4010 | Node 20+, TypeScript, Fastify, PostgreSQL |
| MockWallet (`MockWallet`) | http://localhost:5176 | React/Vite frontend for the mock provider |
| `novamarket-service-core` | internal npm library | Shared health/readiness/version/metrics endpoints |
| `@Fiandriananaprime/nova_grpc` (`nova_grpc`) | internal npm SDK | Proto definitions and gRPC helpers |
| `@Fiandriananaprime/nova_api_type` (`Nova_api_type`) | internal npm package | Shared generated API types |

## Data architecture

Each domain service owns its database (database-per-service) on one local
PostgreSQL 16 container for convenience during development. No cross-service
foreign keys are created. The local init script (`postgres/init.sql`) creates:

`nova_auth_service` (created by `POSTGRES_DB`), `nova_user_service`,
`nova_product_service`, `nova_store_service`, `nova_order_service`,
`nova_payment_service`, `nova_delivery_service`, `nova_admin_service`,
`nova_notification_service`, `novamarket_exports`, `mock_mobile_provider`.

- Node services use **Prisma migrations** (`prisma migrate deploy`).
- Order, Payment and Delivery use **Flyway** migrations applied at Spring Boot
  startup (`src/main/resources/db/migration`).
- MockMobileProvider applies its SQL migration at startup (`prestart`).
- The export schema is bootstrapped from `postgres/init-export.sql` on first
  local database initialization.
- A separate **TimescaleDB** container is provided on port 5433 for the planned
  analytics service, but the analytics application is not runnable yet.
- **Mailpit** (`axllent/mailpit`) captures notification e-mails locally:
  SMTP `localhost:1025`, web UI `http://localhost:8025`.

## Communication

- **HTTP:** browsers use only the API Gateway. Gateway validates cookies,
  CSRF, rate limits, and forwards trusted identity headers plus the shared
  internal-service token to internal services. Canonical OpenAPI files live in
  each owning repository (gateway contract in `NovaApiGateway/openapi.yaml`,
  generated shared types in `@Fiandriananaprime/nova_api_type`); see
  [docs/specs/http](./docs/specs/http/README.md).
- **gRPC:** internal gRPC contracts are centralized in the `nova_grpc` package
  (`nova_grpc/proto`, published as `@Fiandriananaprime/nova_grpc`); see
  [docs/specs/grpc](./docs/specs/grpc/README.md). Known endpoints:
  ProductService on Product (:50051), CategoryService/CategorySpecService,
  SellerBusinessService on Admin (:50052), BuyerDetailsService on Order
  (:9094), SellerDetailsService and DeliveryDetailsService on Delivery
  (:9096), DataExportService in `nova_grpc`. Local Docker uses insecure
  transport via `NODE_ENV=development`; production TLS settings are required.
- **Asynchronous:** RabbitMQ carries notification channels and domain events.
  Local queues are `nova.notification.email`, `nova.notification.phone`,
  `nova.notification.push` on exchange `nova.events`; export jobs use
  `nova.data-export` / `data.export.requested`. The supplied
  `novamarket-asyncapi.yaml` is **kept unchanged and marked unimplemented** —
  it has not been validated event-by-event against services. See
  [docs/specs/asyncapi-status.md](./docs/specs/asyncapi-status.md).

## Authentication and security model

- Browser authentication uses **HttpOnly cookies** issued by Auth, managed and
  validated at the Gateway. State-changing cookie-authenticated requests require
  CSRF validation.
- The Gateway strips client-supplied identity headers and injects trusted
  user/role headers only after authentication; internal services also verify
  the shared `INTERNAL_SERVICE_TOKEN` (minimum 32 characters).
- Login cookies are Secure in production; local Compose forces
  `NODE_ENV=development` for Auth/Store/Admin so cookies work over local HTTP
  and internal Admin gRPC does not require TLS certificates.
- Local secrets (cookie, internal token, TOTP encryption key, mock provider
  API key, MVOLA callback token, OTP secret, payout encryption key, Stripe
  webhook secret, DB/broker passwords) are generated cryptographically by the
  setup script. They are placeholders for local development only.
- Never commit `.env`, service `.env` files, Firebase service-account JSON, or
  production provider credentials.

## Core workflows

- **Authentication:** frontend → Gateway → Auth. Auth owns sessions,
  verification, password reset and TOTP; User owns profile data. Local
  verification notifications are captured by Mailpit and the mock SMS/WebSocket
  provider.
- **Checkout:** Gateway → Order. Order snapshots product data via Product gRPC
  and uses an optional `Idempotency-Key`. Cash on delivery is supported.
  Electronic checkout in Order is integrated with Payment initiation in the
  current development branch through Payment `/internal/orders/{orderId}/payments`;
  read the service README and specs for live constraints (e.g. stock is read,
  not reserved atomically by the checkout path).
- **Payment:** Order → Payment internal initiation; Payment talks to
  MockMobileProvider (MVola/Orange Money simulation, Stripe webhook endpoint)
  and processes callbacks idempotently. Payment reports status changes back to
  Order. Local payment webhooks use generated callback tokens and mock API keys.
- **Delivery:** Order registers shippable orders with Delivery via
  `/internal/orders/{orderId}/register`; pickup orders do not create delivery
  records. Delivery `processing` maps to order `out_of_delivery`; `delivered`
  maps to `delivered`; `failed`/`cancelled` do not map to an order status.

## Prerequisites

- Git with existing authentication for the private repositories (HTTPS
  credential helper or SSH agent). No token is stored in this repository.
- Docker Desktop / Docker Engine with Compose v2+ (Docker CLI 29.x / Compose
  v5 was present on the authoring machine, but the daemon was not running).
- Windows PowerShell 5.1+ (scripts tested for syntax with Windows PowerShell)
  or `pwsh`; Bash with `python3` for the Unix helper scripts.
- Node.js 22+ / npm, Java 17 + Maven wrapper, and Python 3.14+ only when
  running repository builds/tests or the analytics service directly.
- Optional: `NODE_AUTH_TOKEN` (GitHub Packages `read:packages`) only if an
  image build installs private `@Fiandriananaprime/*` packages.

## One-command setup

The infrastructure GitHub repository is `Nova_market`, but the local directory must be named `Nova_infrastructure` because Compose resolves the custom Dockerfile paths relative to that directory. Clone its development branch as `git clone --branch dev https://github.com/Fiandriananaprime/Nova_market.git Nova_infrastructure`, then run setup from that directory (or its parent folder, placing service repositories beside it):

```powershell
# Windows PowerShell: clones missing repositories, generates .env + per-service .env files
.\scripts\setup\setup.ps1

# Validate after setup
.\scripts\environment\validate-environment.ps1
```

```bash
# Unix
./scripts/setup/setup.sh
./scripts/environment/validate-environment.sh .env
```

The setup script:
1. Clones missing backend and frontend repositories from their `dev` branches (unless `-Branch` overrides them), and other repositories from their configured default branch, into the sibling folder layout
   (existing repositories and dirty worktrees are preserved).
2. Copies `.env.example` to `.env` and generates random local secrets.
3. Generates missing per-service `.env` files for direct host development
   (existing files are never overwritten).
4. Never commits anything; `.env` and service `.env` files are git-ignored.

Use `.\\scripts\\environment\\initialize-local-environment.ps1 -UpdateMissing`
to append new template keys without changing existing values. `-Force` replaces
the root `.env` explicitly after warning; per-service files require
`-ForceServiceEnvironments`.

## One-command startup

```powershell
.\scripts\development\start.ps1          # build images and start the stack in background
.\scripts\development\start.ps1 -Dev     # overlay source-mounted dev mode
.\scripts\development\status.ps1
.\scripts\development\health.ps1
.\scripts\development\logs.ps1 -Service nova-api-gateway -Follow
.\scripts\development\restart-service.ps1 -Service nova-order-service
.\scripts\development\stop.ps1           # stop containers, keep named volumes
```

```bash
./scripts/development/start.sh
./scripts/development/status.sh
./scripts/development/health.sh
./scripts/development/logs.sh -f nova-api-gateway
./scripts/development/stop.sh
```

Direct Compose equivalents:

```bash
docker compose --env-file .env up -d --build
docker compose --env-file .env -f docker-compose.yml -f docker-compose.dev.yml up --build
```

Optional `export` profile (needs Firebase credentials and a `GOOGLE_APPLICATION_CREDENTIALS` mount/path):
`docker compose --env-file .env --profile export up -d`.

### Local endpoints

| Component | URL |
|---|---|
| API Gateway | http://localhost:3000 |
| Buyer / Seller / Admin frontends | http://localhost:5173 / 5174 / 5175 |
| MockWallet | http://localhost:5176 |
| MockMobileProvider | http://localhost:4010 |
| Mailpit UI | http://localhost:8025 (SMTP 1025) |
| RabbitMQ management | http://localhost:15672 (AMQP 5672) |
| PostgreSQL | localhost:5432 |
| TimescaleDB | localhost:5433 |
| Redis | localhost:6379 |
| OpenAPI contracts | canonical `openapi.yaml` in each owning repository (see `docs/specs/http/README.md`) |

Docker service names (e.g. `postgres`, `rabbitmq`, `redis`, `nova-auth-service`)
are used for container-to-container DNS; host ports are configurable in `.env`.

## Environment configuration

`.env.example` documents every local variable with safe development defaults:
PostgreSQL/Timescale/RabbitMQ/Redis/Mailpit ports and credentials, host ports,
local provider mock configuration, SMTP defaults, shared secrets, optional
Firebase/Stripe frontend variables, and optional export settings. The
generated `.env` is the single source for Compose interpolation. Per-service
`.env` files generated by setup point at `localhost` for direct host runs.

Do not force optional external services for local development: Mailpit replaces
SMTP, MockMobileProvider replaces live payment providers, and Firebase fields
remain empty unless a workflow needs them. See
[docs/config](./docs/config/local-development.md) and
[docs/config/external-services.md](./docs/config/external-services.md).

## Tests

```powershell
.\scripts\testing\test-all.ps1
.\scripts\testing\test-backend.ps1
.\scripts\testing\test-frontend.ps1
.\scripts\testing\test-integration.ps1   # starts isolated docker-compose.test.yml infra
.\scripts\testing\test-e2e.ps1
```

The runner reads actual manifests (`npm run test:run`/`test`, Maven wrapper
`test`, Python `pytest` if `tests/` exists), continues after failures, handles
missing clones and unsupported test types, writes
`reports/test-report.csv`, `reports/test-report.md`, and per-repository logs in
`reports/logs/`. Integration/E2E commands only run when a repository declares
`test:integration`/`integration` or `test:e2e`/`e2e`; none are declared in the
current trees, so they are reported as **Unsupported**, not passed. Isolated
test dependencies (PostgreSQL 16, RabbitMQ, Redis, Mailpit) live in
`docker-compose.test.yml` on shifted ports (`55432`, `55672`, `56379`, `51025`).
Most existing service tests use H2/mocks rather than Testcontainers; see
[docs/testing.md](./docs/testing.md) for the exact limitation.

## Database operations

```powershell
.\scripts\database\init.ps1      # starts postgres and ensures expected databases exist
.\scripts\database\migrate.ps1   # runs npm run prisma:deploy for Prisma services
.\scripts\database\backup.ps1    # pg_dump custom format into backups/<timestamp>/
.\scripts\database\restore.ps1 -BackupDirectory backups\<timestamp>   # prompts RESTORE
```

`restore.ps1`, `stop.ps1 -Volumes`, and `scripts/maintenance/clean.ps1` require
explicit typed confirmation and print what will be deleted/overwritten.
Unix backup: `./scripts/database/backup.sh`.

## Validation and maintenance

```powershell
.\scripts\validation\validate-all.ps1        # env + compose + specs + dockerfiles + ports
.\scripts\validation\validate-compose.ps1    # base, base+dev, test configs
.\scripts\validation\validate-specs.ps1      # OpenAPI/AsyncAPI/proto static validation + drift
.\scripts\validation\validate-dockerfiles.ps1
.\scripts\validation\check-ports.ps1
.\scripts\maintenance\generate-status.ps1    # repo branches/dirty, env, compose status
.\scripts\maintenance\check-repository-sync.ps1
.\scripts\maintenance\clean.ps1              # prompts CLEAN; optional -Images/-Volumes
.\scripts\testing\verify-stack.ps1           # container state, databases, broker, HTTP health
```

Repository synchronization: `scripts/repositories/clone-all.ps1` /
`update-all.ps1` (PowerShell) and `clone-all.sh` / `update-all.sh` (Bash).
See [docs/repositories/workflow.md](./docs/repositories/workflow.md).

## Troubleshooting

- **Docker daemon not reachable:** start Docker Desktop/Engine; `docker info`
  must succeed before any image build or stack start.
- **Stale local `.env` / validation warnings:** run the initializer with
  `-UpdateMissing` (or `--update-missing`). If `RABBITMQ_URL` credentials do not
  match `RABBITMQ_USER`/`RABBITMQ_PASSWORD`, either reconcile them or regenerate
  with explicit `-Force`.
- **Port already in use:** run `scripts/validation/check-ports.ps1`, then change
  the corresponding `*_PORT` value in `.env`.
- **Private npm package build errors:** export a GitHub Packages token with
  `read:packages` as `NODE_AUTH_TOKEN`; never commit it.
- **Notification email delivery is disabled:** SMTP is optional. Without a verified SMTP configuration, the service still starts and processes SMS while leaving the email queue unconsumed. Local Compose supplies Mailpit defaults; for host runs use `localhost:1025`.
- **Store/Admin gRPC or TLS errors:** Compose sets `NODE_ENV=development`,
  `ADMIN_GRPC_ADDRESS=nova-admin-service:50052`, `GRPC_PORT=50052`,
  `GRPC_BIND_ADDRESS=0.0.0.0`. In production, provide base64 TLS
  cert/key/CA variables.
- **Prisma migration errors:** ensure PostgreSQL is healthy, databases exist
  (`init.ps1`), then run `migrate.ps1`; check database-per-service URLs.
- **Analytics not in stack:** expected — `Nova_analytics_service/src/main.py`
  is empty and packaging expects `app*`; TimescaleDB is provisioned as a
  dependency only. See [docs/backend/analytics/README.md](./docs/backend/analytics/README.md).
- **Partial analytics/export optional profile:** export services require a
  Firebase service account; default local stack excludes them.

More: [docs/config/troubleshooting.md](./docs/config/troubleshooting.md).

## Development workflow and contribution

1. Create feature branches in the owning repository; keep infrastructure
   changes on `feat/complete-infrastructure-automation` (dedicated branch).
2. Run repository synchronization; never overwrite local dirty worktrees.
3. Update `.env.example` and docs when adding config/scripts; do not commit
   generated `.env`, database dumps, `reports/`, `node_modules`, or build output.
4. Keep specs in sync with owning code; run `validate-all.ps1` before a PR.
5. Preserve existing service READMEs in `docs/repositories/` or refresh
   snapshots with source URL/sync date and record discrepancies.
6. Open a PR with summary, commands run, and verification results; merge only
   after checks pass and conflicts are resolved.

## Repository map

- [Documentation index](./docs/README.md)
- [Repository inventory and README snapshots](./docs/repositories/README.md)
- [Detailed inventory](./docs/repositories/inventory.md)
- [Documentation discrepancies](./docs/repositories/discrepancies.md)
- [Architecture overview](./docs/architecture/overview.md)
- [Local configuration](./docs/config/local-development.md)
- [External services and credentials](./docs/config/external-services.md)
- [HTTP specs](./docs/specs/http/README.md)
- [gRPC specs](./docs/specs/grpc/README.md)
- [AsyncAPI status](./docs/specs/asyncapi-status.md)
- [Testing](./docs/testing.md)

## Validation and known limitations

Verified in this change set:
- `docker compose --env-file .env.example config --quiet` for base, base+dev,
  and `docker compose -f docker-compose.test.yml config --quiet` (all exit 0).
- Static validation of 10 OpenAPI files (3.0.3 snapshots), the unchanged
  `novamarket-asyncapi.yaml` (parsed only; still declared unimplemented), and
  13 proto snapshots, with drift checks against local source repos: 0 errors.
- PowerShell scripts parse (34 files, 0 syntax errors) and Bash scripts pass
  `bash -n`; environment generation/validation tested against a temporary
  directory (see final report / docs/testing.md).
- OpenAPI syntax bug fixed in Payment snapshot and source (`Stripe-Signature`
  parameter indentation).

Not verified here:
- Docker image builds and full Docker runtime startup (daemon unavailable).
- Live database initialization/migrations against a running PostgreSQL.
- Runtime HTTP/gRPC/WebSocket/event behavior and endpoint-by-endpoint gateway
  coverage.
- Integration/E2E suites (none declared; test infrastructure supports them
  when added).
- Production deployment, DNS/TLS, real payment providers, Firebase, SMTP.
