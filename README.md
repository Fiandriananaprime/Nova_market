# NovaMarket

<p align="center">
  <strong>The central entry point to the NovaMarket ecosystem</strong><br/>
  Multi-vendor commerce platform · Microservices · Web applications · Infrastructure
</p>

<p align="center">
  <img alt="Version 0.2.0" src="https://img.shields.io/badge/version-0.2.0-0A7F72?style=for-the-badge"/>
  <img alt="Architecture" src="https://img.shields.io/badge/architecture-microservices-2563EB?style=for-the-badge"/>
  <img alt="License" src="https://img.shields.io/badge/license-proprietary-111827?style=for-the-badge"/>
  <img alt="Owner" src="https://img.shields.io/badge/owner-Fiandriananaprime-7C3AED?style=for-the-badge"/>
</p>

NovaMarket is a multi-vendor e-commerce platform connecting buyers, sellers and administrators through dedicated web applications and independently deployable backend services. **This repository is the central entry point** for architecture, documentation, API contracts, local orchestration, repository setup, configuration and cross-repository test automation.

> **Infrastructure release 0.2.0.** This version applies to this repository only; individual applications, services and shared SDKs retain their own release versions.

## Technology stack

Badges summarize technologies declared in repository documentation and project manifests. They describe the ecosystem's observed stack; they do not imply that every technology is used by every service.

### Frontend applications

<p>
<img alt="React" src="https://img.shields.io/badge/React-20232A?logo=react&logoColor=61DAFB"/>
<img alt="TypeScript" src="https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white"/>
<img alt="Vite" src="https://img.shields.io/badge/Vite-646CFF?logo=vite&logoColor=white"/>
<img alt="Tailwind CSS" src="https://img.shields.io/badge/Tailwind_CSS-06B6D4?logo=tailwindcss&logoColor=white"/>
<img alt="React Router" src="https://img.shields.io/badge/React_Router-CA4245?logo=reactrouter&logoColor=white"/>
<img alt="Axios" src="https://img.shields.io/badge/Axios-5A29E4?logo=axios&logoColor=white"/>
<img alt="i18next" src="https://img.shields.io/badge/i18next-26A69A?logo=i18next&logoColor=white"/>
<img alt="Recharts" src="https://img.shields.io/badge/Recharts-22B5BF"/>
<img alt="Lucide" src="https://img.shields.io/badge/Lucide-F56565"/>
<img alt="pnpm" src="https://img.shields.io/badge/pnpm-F69220?logo=pnpm&logoColor=white"/>
</p>

### Backend, data and service frameworks

<p>
<img alt="Node.js 22" src="https://img.shields.io/badge/Node.js-22-339933?logo=nodedotjs&logoColor=white"/>
<img alt="TypeScript" src="https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white"/>
<img alt="Fastify" src="https://img.shields.io/badge/Fastify-000000?logo=fastify&logoColor=white"/>
<img alt="Prisma" src="https://img.shields.io/badge/Prisma-2D3748?logo=prisma&logoColor=white"/>
<img alt="Java" src="https://img.shields.io/badge/Java-ED8B00?logo=openjdk&logoColor=white"/>
<img alt="Spring Boot" src="https://img.shields.io/badge/Spring_Boot-6DB33F?logo=springboot&logoColor=white"/>
<img alt="Maven" src="https://img.shields.io/badge/Maven-C71A36?logo=apachemaven&logoColor=white"/>
<img alt="Python 3.14" src="https://img.shields.io/badge/Python-3.14-3776AB?logo=python&logoColor=white"/>
<img alt="FastAPI" src="https://img.shields.io/badge/FastAPI-009688?logo=fastapi&logoColor=white"/>
<img alt="SQLAlchemy" src="https://img.shields.io/badge/SQLAlchemy-D71F00"/>
<img alt="PostgreSQL" src="https://img.shields.io/badge/PostgreSQL-4169E1?logo=postgresql&logoColor=white"/>
<img alt="TimescaleDB" src="https://img.shields.io/badge/TimescaleDB-FDB515?logo=timescale&logoColor=black"/>
<img alt="PostGIS" src="https://img.shields.io/badge/PostGIS-4169E1"/>
<img alt="Flyway" src="https://img.shields.io/badge/Flyway-CC0200"/>
</p>

### Messaging, communication and payments

<p>
<img alt="Redis" src="https://img.shields.io/badge/Redis-DC382D?logo=redis&logoColor=white"/>
<img alt="RabbitMQ" src="https://img.shields.io/badge/RabbitMQ-FF6600?logo=rabbitmq&logoColor=white"/>
<img alt="gRPC" src="https://img.shields.io/badge/gRPC-244C5A?logo=google&logoColor=white"/>
<img alt="Protocol Buffers" src="https://img.shields.io/badge/Protocol_Buffers-4285F4?logo=google&logoColor=white"/>
<img alt="WebSocket" src="https://img.shields.io/badge/WebSocket-010101"/>
<img alt="Stripe" src="https://img.shields.io/badge/Stripe-635BFF?logo=stripe&logoColor=white"/>
<img alt="MVola" src="https://img.shields.io/badge/MVola-payment_integration-00A86B"/>
<img alt="Orange Money" src="https://img.shields.io/badge/Orange_Money-payment_integration-FF7900"/>
</p>

### Analytics and infrastructure

<p>
<img alt="NumPy" src="https://img.shields.io/badge/NumPy-013243?logo=numpy&logoColor=white"/>
<img alt="pandas" src="https://img.shields.io/badge/pandas-150458?logo=pandas&logoColor=white"/>
<img alt="scikit-learn" src="https://img.shields.io/badge/scikit--learn-F7931E?logo=scikitlearn&logoColor=white"/>
<img alt="Docker" src="https://img.shields.io/badge/Docker-2496ED?logo=docker&logoColor=white"/>
<img alt="Docker Compose" src="https://img.shields.io/badge/Docker_Compose-2496ED?logo=docker&logoColor=white"/>
<img alt="PowerShell" src="https://img.shields.io/badge/PowerShell-5391FE?logo=powershell&logoColor=white"/>
<img alt="OpenAPI" src="https://img.shields.io/badge/OpenAPI-6BA539?logo=openapiinitiative&logoColor=white"/>
<img alt="AsyncAPI" src="https://img.shields.io/badge/AsyncAPI-3423A6"/>
<img alt="GitHub Actions" src="https://img.shields.io/badge/GitHub_Actions-2088FF?logo=githubactions&logoColor=white"/>
</p>

## Repository and microservice catalog

| Domain | Repository | Main stack / responsibility |
|---|---|---|
| Buyer application | [Nova-Market-Buyer](https://github.com/Fiandriananaprime/Nova-Market-Buyer) | React, TypeScript, Vite, Tailwind CSS |
| Seller application | [Nova_Market_Seller](https://github.com/Fiandriananaprime/Nova_Market_Seller) | React, TypeScript, Vite, Tailwind CSS, i18next |
| Admin application | [Nova_Market_admin](https://github.com/Fiandriananaprime/Nova_Market_admin) | React, TypeScript, Vite, Axios, Recharts, i18next |
| API Gateway | [Nova-api-gateway](https://github.com/Fiandriananaprime/Nova-api-gateway) | Node.js 22, TypeScript, Fastify 5, Redis, WebSocket |
| Authentication | [nova-auth-service](https://github.com/Fiandriananaprime/nova-auth-service) | Node.js, TypeScript, Fastify, Prisma, PostgreSQL, Redis, RabbitMQ |
| User | [Nova_user_service](https://github.com/Fiandriananaprime/Nova_user_service) | Node.js, TypeScript, Fastify, Prisma, PostgreSQL |
| Product | [Nova_product_service](https://github.com/Fiandriananaprime/Nova_product_service) | Node.js, TypeScript, Fastify, Prisma, PostgreSQL, RabbitMQ, gRPC |
| Store | [Nova_store_service](https://github.com/Fiandriananaprime/Nova_store_service) | Node.js, TypeScript, Fastify, Prisma, PostgreSQL, gRPC |
| Order / checkout | [Nova_order_service](https://github.com/Fiandriananaprime/Nova_order_service) | Java, Spring Boot, PostgreSQL, Flyway, RabbitMQ, gRPC |
| Payment / payout | [Nova_payment_service](https://github.com/Fiandriananaprime/Nova_payment_service) | Java, Spring Boot, PostgreSQL, Flyway, RabbitMQ, Stripe |
| Delivery | [Nova_delivery_service](https://github.com/Fiandriananaprime/Nova_delivery_service) | Java, Spring Boot, PostgreSQL/PostGIS, Redis, RabbitMQ, WebSocket |
| Notifications | [Nova_notification_service](https://github.com/Fiandriananaprime/Nova_notification_service) | Node.js, TypeScript, Fastify, Prisma, PostgreSQL, RabbitMQ |
| Administration | [nova_admin_service](https://github.com/Fiandriananaprime/nova_admin_service) | Node.js, TypeScript, Fastify, Prisma, PostgreSQL, gRPC |
| Analytics | [Nova_analytics_service](https://github.com/Fiandriananaprime/Nova_analytics_service) | Python, FastAPI, PostgreSQL/TimescaleDB, RabbitMQ, Redis, NumPy, pandas, scikit-learn |
| Shared service core | [novamarket-service-core](https://github.com/Fiandriananaprime/novamarket-service-core) | Shared TypeScript service primitives |
| gRPC SDK | [nova_grpc](https://github.com/Fiandriananaprime/nova_grpc) | Private gRPC / Protocol Buffers SDK |
| Payment provider simulator | [MockMobileProvider](https://github.com/Fiandriananaprime/MockMobileProvider) | Node.js, TypeScript, Fastify, PostgreSQL; MVola and Orange Money mock APIs |
| Wallet frontend | [MockWallet](https://github.com/Fiandriananaprime/MockWallet) | React, Vite |
| Analytics / export support | [Nova_export_service](https://github.com/Fiandriananaprime/Nova_export_service), [Nova_dataExport_Worker](https://github.com/Fiandriananaprime/Nova_dataExport_Worker) | Export domain and worker; see source repository manifests |

The [repository documentation index](./docs/repositories/README.md) contains the detailed inventory and copied README snapshots. Those snapshots are documentation copies, not live mirrors; synchronize them when upstream repositories change.

## Architecture and runtime flow

```mermaid
flowchart TB
  subgraph Clients["Web applications"]
    Buyer["Buyer portal"]
    Seller["Seller portal"]
    AdminUI["Admin portal"]
    Wallet["Mock wallet UI"]
  end
  Gateway["API Gateway<br/>Fastify · HTTP entry point"]
  subgraph Services["Backend domain services"]
    Auth["Authentication"]
    User["User"]
    Product["Product"]
    Store["Store"]
    Order["Order / Checkout"]
    Payment["Payment / Payout"]
    Delivery["Delivery"]
    Admin["Administration"]
    Notify["Notifications"]
    Analytics["Analytics"]
    Export["Export"]
  end
  subgraph Infra["Shared local infrastructure"]
    DB[("PostgreSQL<br/>separate service databases")]
    Redis[("Redis")]
    Rabbit[("RabbitMQ")]
  end
  Buyer --> Gateway
  Seller --> Gateway
  AdminUI --> Gateway
  Gateway --> Auth
  Gateway --> User
  Gateway --> Product
  Gateway --> Store
  Gateway --> Order
  Gateway --> Payment
  Gateway --> Delivery
  Gateway --> Admin
  Gateway --> Notify
  Order --> Payment
  Order --> Delivery
  Payment --> Provider["Payment provider / simulator"]
  Wallet --> Provider
  Services -. "service-owned persistence" .-> DB
  Gateway --> Redis
  Auth --> Redis
  Delivery --> Redis
  Services --> Rabbit
```

This is a high-level service map, not a claim that every service consumes every event or that every integration is fully implemented.

1. Buyer, Seller and Admin applications send requests to the API Gateway.
2. The Gateway routes requests to the owning domain service and applies configured edge concerns.
3. Domain services own business rules and their data stores; internal HTTP, gRPC and RabbitMQ integrations are used where implemented.
4. Order coordinates checkout and payment initiation. Payment communicates with configured providers or the local provider simulator.
5. Delivery and Notification handle their respective domains.
6. Analytics and export are supporting domains.

See [architecture overview](./docs/architecture/overview.md) for service boundaries and [API specifications](./docs/specs/) for contract snapshots.

## Quick start

### Prerequisites

- Git
- Docker Desktop or Docker Engine with Docker Compose
- PowerShell 7 recommended
- GitHub access for repositories you are authorized to clone
- GitHub Packages credentials only when a build requires private NovaMarket packages

### 1. Clone this repository

```powershell
git clone https://github.com/Fiandriananaprime/Nova_market.git
cd Nova_market
```

### 2. Clone all repositories and initialize local environment

```powershell
.\scripts\setup\setup.ps1
```

The setup workflow clones missing repositories into the expected sibling-directory layout and initializes a local .env without overwriting an existing one. Existing repositories and local changes are preserved.

For manual settings and external credentials, consult [local development configuration](./docs/config/local-development.md) and [external services configuration](./docs/config/external-services.md).

### 3. Start the local stack

```powershell
docker compose up --build -d
docker compose ps
docker compose logs -f
```

Stop containers while preserving named data volumes:

```powershell
docker compose down
```

Do not add `--volumes` unless you intentionally want to delete local database and broker data.

Development overlay:

```powershell
docker compose -f docker-compose.yml -f docker-compose.dev.yml up --build
```

## Useful scripts

Run from the infrastructure repository root.

| Task | Command |
|---|---|
| Clone all missing repositories | `.\scripts\repositories\clone-all.ps1` |
| Clone selected repositories | `.\scripts\repositories\clone-all.ps1 -Repository Nova_product_service,Nova_order_service` |
| Update clean repositories | `.\scripts\repositories\update-all.ps1` |
| Update one repository on a named branch | `.\scripts\repositories\update-all.ps1 -Repository Nova_product_service -Branch dev` |
| Initialize missing local environment values | `.\scripts\environment\initialize-local-environment.ps1 -UpdateMissing` |
| Recreate .env (overwrites existing file) | `.\scripts\environment\initialize-local-environment.ps1 -Force` |
| Run unit tests across catalog | `.\scripts\testing\test-all.ps1` |
| Run backend unit tests | `.\scripts\testing\test-backend.ps1` |
| Run frontend unit tests | `.\scripts\testing\test-frontend.ps1` |
| Run declared integration suites | `.\scripts\testing\test-integration.ps1` |
| Run declared E2E suites | `.\scripts\testing\test-e2e.ps1` |

The test runner detects supported project manifests and explicit test scripts. It does not invent missing integration or E2E commands. Results and logs are written under reports/; unsupported suites are reported separately.

## Local endpoints

| Component | Default |
|---|---|
| API Gateway | http://localhost:3000 |
| Buyer frontend | http://localhost:5173 |
| Seller frontend | http://localhost:5174 |
| Admin frontend | http://localhost:5175 |
| MockMobileProvider | http://localhost:4010 |
| PostgreSQL | localhost:5432 |
| RabbitMQ AMQP | localhost:5672 |
| RabbitMQ management | http://localhost:15672 |
| Redis | localhost:6379 |

Ports and development credentials are configurable in .env. Use local-only credentials for development and never commit real secrets.

## Documentation

| Resource | Purpose |
|---|---|
| [Docs index](./docs/README.md) | Central documentation |
| [Architecture](./docs/architecture/overview.md) | Service topology and business flows |
| [Repository catalog](./docs/repositories/README.md) | Repositories, stacks and README snapshots |
| [Local configuration](./docs/config/local-development.md) | Environment and local setup |
| [External configuration](./docs/config/external-services.md) | Manual credentials and external integrations |
| [HTTP / OpenAPI](./docs/specs/http/README.md) | HTTP API contract snapshots |
| [gRPC](./docs/specs/grpc/README.md) | Protocol Buffer contracts |
| [AsyncAPI status](./docs/specs/asyncapi-status.md) | Event contract coverage and validation |
| [Testing](./docs/testing.md) | Central test automation |

Specifications and copied READMEs are snapshots. Verify them against the current source repositories before treating them as complete or authoritative.

## Validation and known limitations

- Compose configuration validation does not prove every image builds or the complete ecosystem starts successfully.
- A complete multi-service build and end-to-end runtime have not been certified by this README.
- Some external integrations require manual credentials or provider-side setup.
- The Analytics repository README currently identifies it as a scaffold; planned ML capabilities must not be assumed implemented.
- Repository documentation snapshots can become stale and should be refreshed from upstream.

## Version

Infrastructure repository version: **0.2.0** (see VERSION). This does not change the independent versions of the microservices or frontends.

## Copyright and license

Copyright © 2026 **Fiandriananaprime**. All rights reserved. This repository is proprietary; no permission is granted to copy, modify, redistribute, sublicense, publish or commercially exploit its original contents without prior written authorization. See [LICENCE.md](./LICENCE.md).

Files copied from other repositories and third-party specifications remain subject to their original copyright notices and applicable licenses.
