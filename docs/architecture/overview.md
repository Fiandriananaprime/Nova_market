# Architecture Overview

NovaMarket is a multi-vendor marketplace split into role-specific frontends,
one public API gateway, independently owned backend services, shared packages,
and local development infrastructure. See the root [README](../../README.md)
for setup commands and the verified status.

```mermaid
flowchart LR
    Buyer[Buyer frontend] --> Gateway[API Gateway]
    Seller[Seller frontend] --> Gateway
    Admin[Admin frontend] --> Gateway
    Wallet[MockWallet frontend] --> MockProvider[MockMobileProvider]
    Payment --> MockProvider
    Gateway --> Auth[Authentication]
    Gateway --> User[User]
    Gateway --> Product[Product]
    Gateway --> Store[Store]
    Gateway --> Order[Order]
    Gateway --> Payment[Payment]
    Gateway --> Delivery[Delivery]
    Gateway --> AdminService[Admin]
    Gateway --> Notification[Notification]
    Gateway -. optional .-> Export[Export service]
    Order --> Product
    Order --> Payment
    Order --> Delivery
    Services[Backend services] --> Postgres[(PostgreSQL databases)]
    Services --> Redis[(Redis)]
    Services --> RabbitMQ[(RabbitMQ)]
    Notification --> Mailpit[(Mailpit SMTP)]
    Analytics[Analytics scaffold] -.-> Timescale[(TimescaleDB)]
```

The diagram shows service ownership and Compose dependencies; it is not a
complete runtime trace of every request or event.

## Service ownership

- **Authentication** owns login, sessions, verification, password reset and
  two-factor authentication.
- **User** owns profiles, addresses, and user-managed settings.
- **Product** owns catalogue, inventory, promotions, reviews and category
  lookups; exposes Product gRPC and consumes Store category gRPC.
- **Store** owns seller stores and categories; exposes Store gRPC and calls
  Admin gRPC for seller business data.
- **Order** owns carts, checkout, orders and order status; exposes buyer-details
  gRPC (port 9094).
- **Payment** owns payment methods, provider transactions, refunds and payouts;
  talks to MVola/Orange/Stripe adapters and the local mock provider.
- **Delivery** owns delivery agents, assignments, delivery states, Redis
  caching and tracking WebSockets; exposes delivery-details gRPC (port 9096).
- **Notification** owns asynchronous notification delivery over email (SMTP),
  SMS/phone and push channels.
- **Admin** owns seller application review and platform administration;
  exposes the Admin gRPC server (port 50052) and consumes Store/User data.
- **Analytics** is a planned Python/FastAPI service; currently only an empty
  scaffold (`src/main.py` is 0 bytes, package discovery expects `app*`).
- **Export service + worker** own personal-data export jobs and streaming ZIP
  generation to private Firebase Storage (optional `export` Compose profile).

Each service owns its data; one local PostgreSQL container creates separate
service databases rather than cross-service relations. See
[system-architecture.md](./system-architecture.md) and
[deployment-architecture.md](./deployment-architecture.md).

## Request and event flows

- **Authentication:** public requests enter the API Gateway, which forwards
  authentication/session requests to Auth. User/profile data remains owned by
  User.
- **Checkout and payment:** Gateway forwards checkout to Order. Order persists
  orders and snapshots products through Product gRPC. Order initiates payment
  through Payment's internal endpoint; provider callbacks/webhooks update
  Payment and Payment notifies Order. Local mock provider and generated
  callback tokens are used by default.
- **Delivery:** seller/admin actions register shippable orders with Delivery
  (`POST /internal/orders/{orderId}/register`, token protected). Pickup orders
  do not create delivery records. Delivery `processing` maps to order
  `out_of_delivery`; `delivered` maps to `delivered`; `failed` and `cancelled`
  do not map to an order status. Tracking WebSocket/read APIs live in Delivery.
- **Notifications:** RabbitMQ channels (`nova.notification.email`,
  `nova.notification.phone`, `nova.notification.push` on `nova.events`) feed
  Notification; local Mailpit captures e-mail and MockMobileProvider captures
  SMS verification (WebSocket).

These flows reflect service ownership and current contracts. Endpoint-level
details remain in the owning repository and snapshots; they are not a complete
executable validation until the stack is run end-to-end.

## Local topology

`docker-compose.yml` provisions PostgreSQL, TimescaleDB, Redis, RabbitMQ,
Mailpit, backend services, the gateway, three role-specific web frontends, and
the MockWallet UI and MockMobileProvider. `docker-compose.dev.yml` overlays
source mounts for Node.js and Spring services and disables production-only TLS
requirements for local development. `docker-compose.test.yml` provides isolated
test dependencies on shifted host ports.

The default Compose model uses the sibling repository layout from the catalog.
It is configuration-validated; full image builds and end-to-end startup require
a running Docker daemon. See [../repositories/README.md](../repositories/README.md).
