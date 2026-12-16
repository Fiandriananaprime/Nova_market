# NovaMarket User Service

![Node.js 22](https://img.shields.io/badge/Node.js-22-339933?logo=nodedotjs&logoColor=white) ![TypeScript](https://img.shields.io/badge/TypeScript-3178C6?logo=typescript&logoColor=white) ![Fastify 5](https://img.shields.io/badge/Fastify-5-000000?logo=fastify&logoColor=white) ![Prisma 7](https://img.shields.io/badge/Prisma-7-2D3748?logo=prisma&logoColor=white) ![PostgreSQL](https://img.shields.io/badge/PostgreSQL-4169E1?logo=postgresql&logoColor=white)

Profile and customer-data service for NovaMarket. Built with Node.js, TypeScript, Fastify, Prisma, and PostgreSQL.

## Core responsibilities

- User profile retrieval and updates.
- Buyer profile and preferences.
- Address creation, updates, deletion, and default-address selection.
- Privacy settings and consent management.
- Internal user creation/deletion and address lookup for trusted services.

## Additional backend features

- Seller profile management and seller activation workflows.
- Buyer/account operations and seller lifecycle endpoints.
- Authenticated internal routes for trusted service-to-service operations.
- Paginated user data-export datasets.
- gRPC contracts and clients for product and user-detail integrations.
- Constant-time comparison for internal service-token validation.

Authentication credentials and sessions are owned by `nova-auth-service`. This service stores user-domain data and uses UUID identifiers rather than cross-service database relations.

## Main API areas

Profile, privacy, consent, buyer, address, seller, seller activation, and `/internal/*` operations. Exact paths, methods, and validation schemas are defined in `src/route.ts`, `src/routes/`, and `src/schema/`.

## Requirements

- Node.js 22+, npm, and PostgreSQL.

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

Default port: `3002`.

## Configuration and security

Set `DATABASE_URL`, `PORT`, `SERVICE_VERSION`, `GIT_COMMIT`, and the shared `INTERNAL_SERVICE_TOKEN`. The Gateway authenticates browser requests and forwards verified identity context. Keep this service private; never treat externally supplied identity headers as authentication. Internal routes must validate the service token.

## CI

GitHub Actions installs private npm dependencies, generates Prisma Client, builds TypeScript, and runs configured tests. Actions needs read access to private NovaMarket packages.
