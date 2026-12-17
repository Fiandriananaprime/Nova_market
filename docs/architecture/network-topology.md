# Network Topology

## Docker network and DNS

Compose creates one default project network (`novamarket_default` for project
`novamarket`). Containers resolve each other by service name:

`postgres`, `timescaledb`, `rabbitmq`, `redis`, `mailpit`,
`nova-auth-service`, `nova-user-service`, `nova-product-service`,
`nova-store-service`, `nova-order-service`, `nova-payment-service`,
`nova-delivery-service`, `nova-admin-service`, `nova-notification-service`,
`nova-mock-mobile-provider`, `nova-api-gateway`, `nova-buyer-frontend`,
`nova-seller-frontend`, `nova-admin-frontend`, `mock-wallet`, and optional
`nova-export-service` / `nova-data-export-worker` (profile `export`).

## Host port map

| Variable | Default | Component | Exposure |
|---|---|---|---|
| `GATEWAY_PORT` | 3000 | API Gateway | host |
| `AUTH_PORT` | 3001 | Auth | host (dev convenience) |
| `USER_PORT` | 3002 | User | host (dev convenience) |
| `PRODUCT_PORT` | 3003 | Product | host |
| `STORE_PORT` | 3004 | Store | host |
| `ORDER_PORT` | 3005 | Order | host |
| `PAYMENT_PORT` | 3006 | Payment | host |
| `DELIVERY_PORT` | 3007 | Delivery | host |
| `ADMIN_SERVICE_PORT` | 3008 | Admin HTTP | host |
| `NOTIFICATION_PORT` | 3009 | Notification | host |
| `EXPORT_PORT` | 3010 | Export (profile) | host (profile only) |
| `MOCK_PROVIDER_PORT` | 4010 | MockMobileProvider | host |
| `BUYER_FRONTEND_PORT` | 5173 | Buyer frontend | host → container 80 |
| `SELLER_FRONTEND_PORT` | 5174 | Seller frontend | host → container 80 |
| `ADMIN_FRONTEND_PORT` | 5175 | Admin frontend | host → container 80 |
| `MOCK_WALLET_PORT` | 5176 | MockWallet | host → container 80 |
| `POSTGRES_PORT` | 5432 | PostgreSQL | host |
| `TIMESCALE_PORT` | 5433 | TimescaleDB | host |
| `RABBITMQ_PORT` / `RABBITMQ_MANAGEMENT_PORT` | 5672 / 15672 | RabbitMQ AMQP / UI | host |
| `REDIS_PORT` | 6379 | Redis | host |
| `MAILPIT_SMTP_PORT` / `MAILPIT_UI_PORT` | 1025 / 8025 | Mailpit SMTP / UI | host |

Internal-only gRPC ports (`PRODUCT_GRPC_PORT=50051`,
`STORE_GRPC_PORT=9095`, `ADMIN_GRPC_PORT=50052`,
`BUYER_DETAILS_GRPC_PORT=9094`, `DELIVERY_GRPC_PORT=9096`,
`DATA_EXPORT_GRPC_PORT=50052`) are **not published to the host** in Compose.
Service-to-service URLs set in Compose:

- Auth → User: `http://nova-user-service:3002`
- Order → Payment: `http://nova-payment-service:3006`
- Order → Delivery: `http://nova-delivery-service:3007`
- Payment → Mock provider: `http://nova-mock-mobile-provider:4010`
- Payment callbacks → `http://nova-payment-service:3006/...`
- Payment/Order/Delivery → RabbitMQ: `rabbitmq:5672`
- Delivery → Redis: `redis:6379`
- Notification → Mailpit: `nova-mailpit:1025`
- Gateway → all backends by service name; optional Export by
  `http://nova-export-service:3010`

Production should not publish databases/brokers directly; expose only the
gateway (and optionally separately routed frontends) behind TLS.

## Test network

`docker-compose.test.yml` (`name: novamarket-test`) runs isolated PostgreSQL,
RabbitMQ, Redis and Mailpit on shifted ports: `55432`, `55672`/`55673`,
`56379`, `51025`/`58025`. Test data is on tmpfs and removed with the containers.
