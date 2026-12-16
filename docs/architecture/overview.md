# NovaMarket Architecture Overview

NovaMarket is a multi-vendor marketplace split into role-specific frontends,
an API gateway, independently owned backend services, shared packages, and
local development infrastructure.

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
    Order --> Payment
    Order --> Delivery
    Services[Backend services] --> Postgres[(PostgreSQL databases)]
    Services --> Redis[(Redis)]
    Services --> RabbitMQ[(RabbitMQ)]
```

The diagram shows the documented ownership and current Compose dependencies;
it is not a complete runtime trace of every request or event.

## Service ownership

- Authentication owns login, sessions, verification, and two-factor
  authentication.
- User owns user profiles and user-managed settings.
- Product owns catalogue, inventory, promotions, and reviews.
- Store owns seller stores and categories.
- Order owns carts, checkout, orders, and order status.
- Payment owns payment methods, provider transactions, and payouts.
- Delivery owns delivery agents, assignments, delivery states, and tracking.
- Notification owns notification delivery.
- Admin owns seller application review and platform administration.
- Analytics owns analytics aggregates.
- Export service and its worker own personal-data export jobs and streaming.

The services communicate through the gateway-facing HTTP APIs and existing
internal HTTP, gRPC, and RabbitMQ integrations. Each service retains ownership
of its data; the shared PostgreSQL container creates separate service
databases rather than cross-service relations.

## Important request flows

- **Authentication:** public requests enter through the API Gateway, which
  forwards authentication and session requests to Auth. User/profile data
  remains owned by User rather than Auth.
- **Checkout and payment:** the Gateway forwards checkout to Order. Order
  persists the order before initiating payment through Payment. Provider
  callbacks and authenticated webhooks update payment state through the
  internal order callback.
- **Delivery:** seller/admin confirmation registers shippable orders with
  Delivery. Pickup orders do not create delivery records. Delivery `processing`
  maps to order `out_of_delivery`; `delivered` maps to order `delivered`.
  Delivery `failed` and `cancelled` do not map to an order status.

These are the established service ownership flows. The API and event snapshots
below still need endpoint-by-endpoint and producer/consumer validation before
they can be treated as complete executable contracts.

## Local topology

`docker-compose.yml` provisions PostgreSQL, Redis, RabbitMQ, backend services,
the gateway, three role-specific web frontends, and the MockWallet UI and
MockMobileProvider. `docker-compose.dev.yml` overlays source mounts for
selected Node.js and Spring services. The Compose files are
configuration-validated but the complete image build and end-to-end startup
have not yet been verified.

See the [repository inventory](../repositories/README.md) for observed stacks,
README availability, and local test commands.
