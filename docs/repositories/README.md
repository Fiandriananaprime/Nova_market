# Repository Inventory and README Snapshots

Inventory synchronized on **2026-12-16** from the repositories available in
the local NovaMarket workspace. README copies below preserve their source
content; source names and URLs are recorded here. A missing local copy is
explicitly called out rather than reconstructed.

## Backend services

| Repository | Purpose / observed stack | Source repository | README snapshot |
|---|---|---|---|
| `nova-auth-service` | Authentication; Node.js 22, TypeScript, Fastify, Prisma, PostgreSQL, Redis, RabbitMQ | [GitHub](https://github.com/Fiandriananaprime/nova-auth-service) | [README](./nova-auth-service/README.md) |
| `Nova_user_service` | User profiles; Node.js 22, TypeScript, Fastify, Prisma, PostgreSQL | [GitHub](https://github.com/Fiandriananaprime/Nova_user_service) | [README](./Nova_user_service/README.md) |
| `Nova_product_service` | Product catalogue; Node.js 22, TypeScript, Fastify, Prisma, PostgreSQL, RabbitMQ, gRPC | [GitHub](https://github.com/Fiandriananaprime/Nova_product_service) | [README](./Nova_product_service/README.md) |
| `Nova_store_service` | Store management; Node.js 22, TypeScript, Fastify, Prisma, PostgreSQL, gRPC | [GitHub](https://github.com/Fiandriananaprime/Nova_store_service) | [README](./Nova_store_service/README.md) |
| `Nova_order_service` | Orders and checkout; Java 17, Spring Boot, PostgreSQL, Flyway, RabbitMQ, gRPC | [GitHub](https://github.com/Fiandriananaprime/Nova_order_service) | [README](./Nova_order_service/README.md) |
| `Nova_payment_service` | Payments and payouts; Java 17, Spring Boot, PostgreSQL, Flyway, RabbitMQ, Stripe integration | [GitHub](https://github.com/Fiandriananaprime/Nova_payment_service) | [README](./Nova_payment_service/README.md) |
| `Nova_delivery_service` | Delivery tracking; Java 17, Spring Boot, PostgreSQL/PostGIS, Redis, RabbitMQ, WebSocket | [GitHub](https://github.com/Fiandriananaprime/Nova_delivery_service) | [README](./Nova_delivery_service/README.md) |
| `Nova_notification_service` | Notifications; Node.js 22, TypeScript, Fastify, Prisma, PostgreSQL, RabbitMQ | [GitHub](https://github.com/Fiandriananaprime/Nova_notification_service) | [README](./Nova_notification_service/README.md) |
| `nova_admin_service` | Platform and seller administration; Node.js, TypeScript, Fastify, Prisma, PostgreSQL, gRPC | [GitHub](https://github.com/Fiandriananaprime/nova_admin_service) | [README](./nova_admin_service/README.md) |
| `Nova_analytics_service` | Analytics; Python 3.14, FastAPI, PostgreSQL/TimescaleDB, RabbitMQ, Redis | [GitHub](https://github.com/Fiandriananaprime/Nova_analytics_service) | [README](./Nova_analytics_service/README.md) |
| `Nova-api-gateway` | Public API gateway; Node.js 22, TypeScript, Fastify, Redis, WebSocket | [GitHub](https://github.com/Fiandriananaprime/Nova-api-gateway) | [README](./Nova-api-gateway/README.md) |
| `Nova_export_service` | Personal-data export jobs; local checkout has no Git origin configured | Source URL unavailable locally | [README](./Nova_export_service/README.md) |
| `novamarket-data-export-worker` | Streaming export worker | [GitHub](https://github.com/Fiandriananaprime/Nova_dataExport_Worker) | [README](./novamarket-data-export-worker/README.md) |

## Frontends

| Repository | Purpose / observed stack | Source repository | README snapshot |
|---|---|---|---|
| `Nova-Market-Buyer` | Buyer web application; Vite frontend | [GitHub](https://github.com/Fiandriananaprime/Nova-Market-Buyer) | [README](./Nova-Market-Buyer/README.md) |
| `Nova_Market_Seller` | Seller web application; Vite frontend | [GitHub](https://github.com/Fiandriananaprime/Nova_Market_Seller) | [README](./Nova-Market-Seller/README.md) |
| `Nova_Market` | Admin web application; Vite frontend | [GitHub](https://github.com/Fiandriananaprime/Nova_Market) | [README](./Nova-Market-Admin/README.md) |

## Shared packages and mocks

| Repository | Purpose / observed stack | Source repository | README snapshot |
|---|---|---|---|
| `novamarket-service-core` | Shared TypeScript service-core package | [GitHub](https://github.com/Fiandriananaprime/novamarket-service-core) | [README](./novamarket-service-core/README.md) |
| `nova_grpc` | Private gRPC SDK | [GitHub](https://github.com/Fiandriananaprime/nova_grpc) | No README exists in the local checkout or the repository root |
| `Nova_api_type` | Shared generated API types | [GitHub](https://github.com/Fiandriananaprime/Nova_api_type) | No README exists in the local checkout or the repository root |
| `MockMobileProvider` | MVola/Orange Money simulator | [GitHub](https://github.com/Fiandriananaprime/MockMobileProvider) | [README](./MockMobileProvider/README.md) |
| `MockWallet` | Wallet mock frontend | [GitHub](https://github.com/Fiandriananaprime/MockWallet) | [README](./MockWallet/README.md) |

## Audit notes

- Repository names in local folders do not always match GitHub repository
  names; the source links above use the verified Git remotes.
- The local `Nova_export_service` checkout has no origin URL, so its upstream
  could not be verified and is not included in the repository sync catalog.
- The MockMobileProvider checkout is under `MockProvider/mock-mobile-money-service`;
  MockWallet is under `frontProvider`. The catalog preserves these local paths.
- Some repositories have no README. No substitute documentation is presented
  as a copied source README.
- Technology labels are derived from available manifests and README content.
  Local branch names are not treated as default branch names.
