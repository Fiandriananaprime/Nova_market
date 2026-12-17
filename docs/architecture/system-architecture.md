# System Architecture

## Logical layers

```mermaid
flowchart TB
    subgraph Presentation
      Buyer[Buyer React SPA]
      Seller[Seller React SPA]
      AdminUI[Admin React SPA]
      Wallet[MockWallet React SPA]
    end
    subgraph Edge
      GW[Nova API Gateway / Fastify]
    end
    subgraph Domain
      Auth[Auth]
      User[User]
      Product[Product]
      Store[Store]
      Order[Order]
      Payment[Payment]
      Delivery[Delivery]
      Notification[Notification]
      AdminSvc[Admin]
      Export[Export]
    end
    subgraph Data
      PG[(PostgreSQL 16)]
      TS[(TimescaleDB 16)]
      Redis[(Redis 7)]
      Rabbit[(RabbitMQ 3.13)]
    end
    Presentation --> GW
    Wallet --> Mock[MockMobileProvider]
    GW --> Domain
    Auth --> User
    Order --> Product
    Payment --> Mock
    Notification --> Mock
    Domain --> PG
    Domain --> Redis
    Domain --> Rabbit
    Notification --> Mailpit[Mailpit SMTP/UI]
    Analytics[Analytics scaffold] -.-> TS
```

## Runtime stacks

- **Node.js 22 / TypeScript / Fastify 5**: API Gateway, Auth, User, Product,
  Store, Admin, Notification, Export, MockMobileProvider.
- **Java 17 / Spring Boot 4.1.1 / Maven**: Order, Payment, Delivery
  (Spring MVC, Spring Data JPA, Flyway, Spring Security filters).
- **Python 3.14+ / FastAPI**: Analytics scaffold only (not runnable).
- **React 19 / TypeScript / Vite 8**: Buyer, Seller, Admin, MockWallet.
- **Data and messaging:** PostgreSQL 16, TimescaleDB (analytics dependency),
  Redis 7, RabbitMQ 3.13, Mailpit (local SMTP).

## Data ownership

| Service | Database | Migration mechanism |
|---|---|---|
| Auth | `nova_auth_service` | Prisma |
| User | `nova_user_service` | Prisma |
| Product | `nova_product_service` | Prisma |
| Store | `nova_store_service` | Prisma |
| Order | `nova_order_service` | Flyway `V1`–`V3` |
| Payment | `nova_payment_service` | Flyway `V1`–`V9` |
| Delivery | `nova_delivery_service` | Flyway `V1`–`V2` (PostGIS-capable schema) |
| Admin | `nova_admin_service` | Prisma |
| Notification | `nova_notification_service` | Prisma |
| Export | `novamarket_exports` | `migrations/V1__data_export_jobs.sql` / init SQL |
| MockMobileProvider | `mock_mobile_provider` | app `db:migrate` |
| Analytics (planned) | `nova_analytics` on TimescaleDB | none yet |

Local Compose uses one PostgreSQL container with one database per service; this
is a developer convenience, not a production recommendation. Production should
use separate managed instances/credentials per service.

## Contracts

- **HTTP:** Gateway is the only public ingress. Service OpenAPI snapshots are in
  [../specs/http/README.md](../specs/http/README.md). Internal tags/routes and
  provider webhook paths are documented in those snapshots.
- **gRPC:** 13 proto snapshots under [../specs/grpc](../specs/grpc/README.md);
  `nova_grpc/proto` is the shared SDK source, while service-local copies are
  authoritative for each service.
- **Async:** RabbitMQ notification queues/exchange and export routing keys are
  configured in code and Compose; `novamarket-asyncapi.yaml` is user-supplied,
  preserved unchanged, and **not implemented/validated** by this repository.

## Cross-cutting concerns

- Trusted gateway identity headers, CSRF validation, cookies, rate limiting,
  Redis-backed state.
- Shared `INTERNAL_SERVICE_TOKEN` between gateway and internal services.
- Local `NODE_ENV=development` for Auth/Store/Admin to keep local cookies and
  internal gRPC usable without TLS; production requires Secure cookies and
  gRPC TLS certificates.
- Central health/readiness/version/metrics endpoints from
  `novamarket-service-core` on Node services; Spring services expose actuator
  health (Payment/Delivery) and/or `/health` per their security allowlist.
- Local observability: container logs, `/metrics` Prometheus text on Node
  services, RabbitMQ management UI, Mailpit UI.
