# NovaMarket Store Service

![Node.js 22](https://img.shields.io/badge/Node.js-22-339933?logo=nodedotjs&logoColor=white) ![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white) ![Fastify 5](https://img.shields.io/badge/Fastify-5-000000?logo=fastify&logoColor=white) ![Prisma 7](https://img.shields.io/badge/Prisma-7-2D3748?logo=prisma&logoColor=white) ![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?logo=postgresql&logoColor=white) ![gRPC](https://img.shields.io/badge/gRPC-244C5A?logo=grpc&logoColor=white)

Storefront, seller-store, and store-category service. Built with Node.js, TypeScript, Fastify, Prisma, PostgreSQL, and gRPC.

## Responsibilities

- Store discovery, details, and featured-store listing.
- Store follow/unfollow operations.
- Category listing and category details.
- Seller store management and store ownership data used by internal services.
- gRPC integration for trusted backend-to-backend lookups.

## Additional backend features

- Seller provisioning and store-management workflows.
- Category administration and persistence extensions.
- Internal service authentication for trusted service-to-service operations.
- Admin seller/business details integration through gRPC.
- Production TLS support for the Admin gRPC client, with the shared `x-internal-service-token` metadata.

## Main API areas

- `/stores`: list stores, read store details, and retrieve featured stores.
- `/stores/:id/follow`: follow or unfollow a store.
- `/categories`: list categories and retrieve a category.
- Internal gRPC: store-related data for authorized NovaMarket services.

Route registration and exact prefixes are defined in `src/routes/` and `src/route.ts`.

## Requirements

- Node.js 22+, npm, PostgreSQL, and gRPC connectivity to authorized NovaMarket services.

## Local setup

```bash
npm ci
cp .env.example .env
npx prisma generate
npm run dev
```

## Build and tests

```bash
npm run build
npm run test:run
npx prisma migrate deploy
npm start
```

## Configuration and security

Set `DATABASE_URL`, `PORT`, `SERVICE_VERSION`, and `GIT_COMMIT`. Configure `INTERNAL_SERVICE_TOKEN`, `ADMIN_GRPC_ROOT_CERT_BASE64`, and the Admin gRPC address/certificates where required. Keep the Store gRPC server and internal endpoints on a private network; complete server-side TLS/token enforcement before production exposure.

## CI

GitHub Actions installs private npm dependencies, generates Prisma Client, compiles TypeScript, and runs tests. CI requires read access to the private NovaMarket packages.
