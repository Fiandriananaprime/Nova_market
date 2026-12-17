# Service Dependencies

## Runtime dependency matrix (local Compose)

| Service | PostgreSQL DB | Redis | RabbitMQ | HTTP clients | gRPC clients / servers |
|---|---|---|---|---|---|
| API Gateway | — | yes | — | Auth, User, Product, Store, Order, Payment, Delivery, Admin, Notification, optional Export | — |
| Auth | `nova_auth_service` | yes | yes | User (registration/profile hooks) | — |
| User | `nova_user_service` | — | — | — | Product (:50051), Order buyer-details (:9094), Delivery details (:9096); serves data-export gRPC (:50052 internal) |
| Product | `nova_product_service` | — | yes | — | Store CategorySpec (:9095); serves Product (:50051) |
| Store | `nova_store_service` | — | — | — | Admin SellerBusiness (:50052); serves Store gRPC (:9095) |
| Order | `nova_order_service` | — | yes | Payment (`:3006`), Delivery (`:3007`) | Product (:50051); serves BuyerDetails (:9094) |
| Payment | `nova_payment_service` | — | yes | Order, Mock/live provider callbacks | — |
| Delivery | `nova_delivery_service` | yes | yes | Order (`:3005`), Store ownership client | serves DeliveryDetails (:9096) |
| Admin | `nova_admin_service` | — | — | Auth (`:3001`), Store (`:3004`) | serves Admin/SellerBusiness (:50052) |
| Notification | `nova_notification_service` | — | yes | Mailpit SMTP (`:1025`), MockMobileProvider SMS webhook | — |
| Export (profile) | `novamarket_exports` | — | yes | Firebase Storage, internal services (via worker) | — |
| MockMobileProvider | `mock_mobile_provider` | — | — | outbound callbacks to Payment | — |
| Analytics (not started) | TimescaleDB `nova_analytics` | planned | planned | planned | — |

## Startup ordering in Compose

- PostgreSQL, RabbitMQ, Redis, Mailpit, TimescaleDB start first with health
  checks on PostgreSQL/RabbitMQ/Redis/TimescaleDB.
- Node services wait for PostgreSQL (healthy), and where required RabbitMQ
  (healthy), Redis (healthy), and MockMobileProvider (healthy).
- Spring services wait for PostgreSQL, RabbitMQ and (Delivery) Redis health.
- Gateway waits for Redis healthy and upstream services started; frontends wait
  for Gateway started / MockMobileProvider healthy.
- No service uses `localhost` to reach another container: Compose injects
  Docker service names (`postgres`, `rabbitmq`, `redis`, `nova-*-service`).

## Messaging dependencies

- Notification SMTP requires non-empty `SMTP_HOST/SMTP_PORT/SMTP_USER/SMTP_PASSWORD/SMTP_FROM`
  (`src/configuration/env.ts` uses `requiredEnv`); local Compose points to
  Mailpit.
- Notification queues: `nova.notification.email`, `nova.notification.phone`,
  `nova.notification.push`; exchange `nova.events`.
- Export: exchange `nova.data-export`, routing key `data.export.requested`.
- RabbitMQ host/port/credentials in Payment/Order are supplied both as direct
  `application.yaml` placeholders (`RABBITMQ_*`) and Spring
  `SPRING_RABBITMQ_*` environment variables; local `.env` and Compose provide
  matching values.

## Coupling caveats

- Product gRPC reads stock; Order checkout does not atomically reserve stock in
  the inspected branch (documented in Order README).
- Some local mocks and services share `INTERNAL_SERVICE_TOKEN`; all services
  must start from the same `.env` generation.
- Export worker requires owning services to implement internal paginated
  dataset endpoints; missing endpoints cause retries/failure rather than an
  incomplete export.
- Analytics is not wired into any running dependency yet.

See [network-topology.md](./network-topology.md) for ports and DNS names.
