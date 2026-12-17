# Deployment Architecture

## Local development (verified configuration shape, not runtime-verified)

`docker-compose.yml` is the baseline: one Compose network, named volumes for
PostgreSQL, TimescaleDB, RabbitMQ and Redis, health-checked dependencies, and
mock payment/SMTP defaults. `docker-compose.dev.yml` overlays source-mounted
development for Node.js/Spring services (images replaced by base toolchain
images; node_modules/Maven caches in volumes). `docker-compose.test.yml`
provides isolated dependencies for integration/E2E tests.

Optional profile `export` adds `nova-export-service` and
`nova-data-export-worker`; it requires Firebase Storage credentials and is not
started by default. `Nova_analytics_service` is a scaffold and has no Compose
service; only TimescaleDB is provisioned as a dependency.

## Container images

- **Node/Fastify services:** multi-stage or `node:22-alpine` builds with
  `npm ci`, TypeScript build, runtime with production dependencies; health
  checks call `/health` with Node `fetch`. Private `@Fiandriananaprime/*`
  packages require a GitHub Packages token passed as build arg
  `NODE_AUTH_TOKEN` (never baked into the image).
- **Java/Spring services:** multi-stage Maven builds on `eclipse-temurin:17`
  with Maven wrapper; runtime JRE image; HTTP/gRPC ports exposed as declared in
  each service Dockerfile. Health checks in Compose use TCP connect because
  actuator/custom health exposure differs by service.
- **Frontends:** Vite build (`node:22-alpine`) then `nginx:1.27-alpine` serving
  static assets with SPA fallback config. Buyer, MockWallet and mock provider
  use centralized Dockerfiles in `docker/`; Seller and Admin use their own
  repository Dockerfiles (`.dockerignore` added to prevent `.env`/node_modules
  leaking into build context). `NODE_AUTH_TOKEN` build arg is supported for
  private packages.
- **MockMobileProvider / export service:** Node Alpine builds; provider runs
  migration at start (`prestart`), export service uses centralized multi-stage
  Dockerfile.
- **Analytics:** no Dockerfile because no runnable application exists
  (`src/main.py` empty, packaging expects `app*`).

`.dockerignore` files exist in all containerized repository contexts (plus
Dockerfile-specific `.dockerignore` files for centralized Dockerfiles).

## Compose environment wiring

Local development relies on Docker DNS names, not `localhost`:
PostgreSQL/RabbitMQ/Redis/Mailpit/TimescaleDB hostnames match service names and
all service URLs use `nova-*-service` names. Spring services receive the exact
placeholders from their `application.yaml`/`application.properties` (`DB_URL`,
`DB_USERNAME`, `DB_PASSWORD`, `RABBITMQ_*`) in addition to relaxed
`SPRING_*` variables where appropriate. Node services run with
`NODE_ENV=development` locally to avoid cookie Secure and mandatory gRPC TLS
behavior; Gateway keeps production mode while reading local URLs.

## Recommended production deployment (outside this repository)

The exact platform, domains and cloud provider are **not** defined in this
repository; configure them with the deployment owner. A safe architecture:

- One private network / cluster namespace per environment (staging/prod),
  separate from local.
- Managed PostgreSQL instances per service (or per-domain databases with
  least-privilege users), managed RabbitMQ and Redis, encrypted connections.
- Service-to-service mTLS for gRPC and TLS certificates supplied via base64
  env/secret files (`GRPC_TLS_CERT_BASE64`, `GRPC_TLS_KEY_BASE64`,
  `ADMIN_GRPC_ROOT_CERT_BASE64`, buyer-details TLS cert/key).
- Only the Gateway (and static frontend hosting/CDN) publicly reachable;
  internal services/databases/brokers in private subnets/security groups.
- Secrets injected from a secret manager at runtime, never baked into images or
  committed: DB creds, `INTERNAL_SERVICE_TOKEN`, `COOKIE_SECRET`,
  `TOTP_ENCRYPTION_KEY`, payment provider keys/webhook secrets,
  `PAYOUT_ENCRYPTION_KEY`, `OTP_SECRET`, SMTP/SMS credentials, Firebase
  service-account JSON. Rotate shared secrets in coordinated deployments.
- Centralized logs/metrics/traces; Node `/metrics` Prometheus endpoints and
  Spring actuator health/metrics can be scraped privately.
- Migrations: Prisma `migrate deploy`, Flyway at startup (or controlled job),
  export schema migration before enabling export profile.

See [../config/production.md](../config/production.md) and
[../config/secrets.md](../config/secrets.md).
