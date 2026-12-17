# Payment Flow

## Components

- **Order** initiates payment internally and receives final status updates.
- **Payment** (Java 17 / Spring Boot) owns methods, transactions, refunds,
  seller balances/payouts, webhook verification, idempotency, and provider
  adapters (MVola, Orange Money, Stripe webhook).
- **MockMobileProvider** simulates MVola/Orange Money wallets, OTP verification
  and payment notifications; persistent PostgreSQL ledger and in-memory tokens;
  exposes user/admin/mock endpoints and WebSocket notifications.
- **MockWallet** is a local UI for the mock provider.
- **Stripe** uses signed webhook endpoint `/webhooks/stripe`
  (`Stripe-Signature` header); real Stripe keys are not part of local defaults.

```mermaid
sequenceDiagram
    participant O as Order
    participant Pay as Payment
    participant Mock as MockMobileProvider
    participant B as Buyer
    participant W as MockWallet
    O->>Pay: POST /internal/orders/{orderId}/payments
    Pay->>Pay: validate buyer/method, idempotency
    Pay->>Mock: initiate MVola/Orange payment
    Mock-->>Pay: provider transaction / action URL
    Pay-->>O: payment action info
    B->>W: complete simulated payment
    W->>Mock: authorize/confirm
    Mock->>Pay: provider callback (configured notification URL)
    Pay->>Pay: verify callback token/signature, update state idempotently
    Pay->>O: order status callback
```

## Local mock configuration

- Payment points at `http://nova-mock-mobile-provider:4010` in Compose; host
  runs use `http://localhost:4010`.
- Generated local secrets: `MOCK_PROVIDER_API_KEY`, `MVOLA_CALLBACK_TOKEN`,
  `OTP_SECRET`, `PAYOUT_ENCRYPTION_KEY`, `STRIPE_WEBHOOK_SECRET`, plus mock
  provider user/admin JWT secrets (`USER_AUTH_SECRET`, `MOCK_ADMIN_TOKEN`).
- MVola callback URL includes the generated callback token; Orange Money
  notification URL and return/cancel URLs are Compose-provided.
- Stripe webhook secret defaults to a local mock placeholder; no live provider
  calls are made by default.
- Mock provider requires `CALLBACK_ALLOWED_HOSTS`; local defaults allow
  `localhost,nova-payment-service`.

## Idempotency and safety

- Payment initiation returns the existing transaction for repeated requests for
  the same order rather than creating another provider charge.
- Repeated provider callbacks with the same final status are acknowledged
  idempotently; conflicting final status returns 409.
- `SellerBalanceRepository.findBySellerIdForUpdate` uses a pessimistic lock for
  payout operations in the current development branch.
- Provider initiation failure is recorded via a failure marker and pending
  transactions with null provider reference/action URL are retried safely.
- A paid or partially refunded order cannot be cancelled; pending electronic
  orders cannot be cancelled.

## Production caveats

- The MVola generated JAR is being prepared for private Maven distribution; the
  current service must not be described as certified against official MVola
  contracts until that adapter is migrated/tested. Mock success is not provider
  certification.
- Use HTTPS/TLS for provider callbacks and secret managers for provider keys.
- Exact endpoints/schemas are in
  [../specs/http/Nova_payment_service-openapi.yaml](../specs/http/Nova_payment_service-openapi.yaml)
  (fixed malformed `Stripe-Signature` indentation in this change) and the
  MockMobileProvider README snapshot.
