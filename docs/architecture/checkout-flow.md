# Checkout Flow

## Participating services

1. Buyer frontend → API Gateway → Order.
2. Order calls Product gRPC (`GetProduct`/`GetProducts`) to snapshot product
   information and check stock.
3. Order persists orders; checkout supports an optional `Idempotency-Key`.
4. For electronic payment, Order initiates Payment through Payment's internal
   endpoint (`POST /internal/orders/{orderId}/payments`) protected by the shared
   internal token; repeated requests return the existing transaction rather than
   charging twice.
5. Delivery registration follows seller/admin confirmation via Delivery
   `/internal/orders/{orderId}/register`.

```mermaid
sequenceDiagram
    participant B as Buyer SPA
    participant G as Gateway
    participant O as Order
    participant P as Product gRPC
    participant Pay as Payment
    participant D as Delivery
    B->>G: checkout request
    G->>O: forward with trusted identity
    O->>P: GetProduct(s) (gRPC :50051)
    P-->>O: product snapshot / stock
    O->>O: create order(s), idempotency handling
    O->>Pay: initiate payment (internal HTTP + token)
    Pay-->>O: transaction + provider action URL
    O-->>G: order result
    G-->>B: order result
    Note over D: seller/admin registers shippable orders later
```

## Known constraints from source (current branch)

- Order README originally documented cash on delivery only and rejected
  electronic checkout until payment integration was completed. The current
  development tree includes Payment initiation wiring in Order
  (`OrderCheckoutService`), idempotent retry handling for pending transactions,
  and order blocks against cancelling pending electronic payments; the README
  snapshot is outdated on this point (see repositories/discrepancies.md).
- Product gRPC reads stock but does not atomically reserve it; concurrent
  checkouts can oversell.
- Delivery registration requires `newAddress`; saved-address lookup and
  delivery fee calculation are not fully implemented (current fee zero).
- Order cancellation by buyer/admin is blocked for pending electronic payments;
  cancelled orders cannot transition to paid/partially_refunded.
- Pricing, fees, stock, and status transitions are enforced by service code and
  its Flyway/Prisma constraints, not by infrastructure.

## Local verification notes

The full checkout flow requires all backend containers healthy, PostgreSQL
databases migrated, RabbitMQ healthy, and MockMobileProvider healthy. Use
`scripts/testing/verify-stack.ps1` and service logs after startup. The
authoring environment had no Docker daemon, so live checkout was not executed
here; treat the sequence as a code-derived architecture description.
