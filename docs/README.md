# NovaMarket Documentation Index

Central entry point for the ecosystem. README snapshots under
`docs/repositories/` were synchronized on **2026-12-16** and preserve their
source content; see [repositories/README.md](./repositories/README.md) and
[inventory.md](./repositories/inventory.md).

## Architecture

- [Overview](./architecture/overview.md)
- [System architecture](./architecture/system-architecture.md)
- [Service dependencies](./architecture/service-dependencies.md)
- [Network topology](./architecture/network-topology.md)
- [Authentication flow](./architecture/authentication-flow.md)
- [Checkout flow](./architecture/checkout-flow.md)
- [Payment flow](./architecture/payment-flow.md)
- [Deployment architecture](./architecture/deployment-architecture.md)

## Applications and services

- Frontends: [Buyer](./frontend/buyer/README.md) · [Seller](./frontend/seller/README.md) · [Admin](./frontend/admin/README.md)
- Backend: [Auth](./backend/auth/README.md) · [User](./backend/user/README.md) · [Product](./backend/product/README.md) · [Store](./backend/store/README.md) · [Order](./backend/order/README.md) · [Payment](./backend/payment/README.md) · [Delivery](./backend/delivery/README.md) · [Notification](./backend/notification/README.md) · [Admin](./backend/admin/README.md) · [Analytics](./backend/analytics/README.md) · [API Gateway](./backend/api-gateway/README.md)
- Shared: [service-core](./shared/service-core/README.md) · [gRPC SDK](./shared/grpc/README.md)
- Optional: [Export service snapshot](./repositories/Nova_export_service/README.md) · [Data export worker](./backend/export/README.md)

## Specifications

- [HTTP API snapshots](./specs/http/README.md) — 10 OpenAPI 3.0.3 files
- [AsyncAPI status](./specs/asyncapi-status.md) — supplied contract preserved
  unchanged and **not implemented/validated** (read-only reference)
- [gRPC contracts](./specs/grpc/README.md) — 13 `.proto` snapshots and usage

## Configuration and operations

- [Prerequisites](./config/prerequisites.md)
- [Local development](./config/local-development.md)
- [External services and credentials](./config/external-services.md)
- [Secrets](./config/secrets.md)
- [Production](./config/production.md)
- [Troubleshooting](./config/troubleshooting.md)
- [Testing](./testing.md)
- [Repository clone/update workflow](./repositories/workflow.md)
- [Documentation discrepancies](./repositories/discrepancies.md)
