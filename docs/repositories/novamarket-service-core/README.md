# NovaMarket Service Core

Shared core package for NovaMarket microservices, providing standardized service endpoints for health checks, readiness, version information, and Prometheus metrics.

## Endpoints

### `GET /health`

Liveness probe used to verify that the service is running.

**Response — `200 OK`**

```json
{
  "status": "ok"
}
```

---

### `GET /ready`

Readiness probe used to verify that the service is ready to receive traffic.

Each registered check is executed before the service is considered ready.

**Response — `200 OK`**

```json
{
  "status": "ready",
  "checks": {
    "database": "ok",
    "redis": "ok"
  }
}
```

If a check fails:

**Response — `503 Service Unavailable`**

```json
{
  "status": "not_ready",
  "checks": {
    "database": "ok"
  }
}
```

**Usage**

```ts
registerReady(app, {
  database: checkDatabase,
  redis: checkRedis
});
```

---

### `GET /version`

Exposes the service name, application version, and Git commit currently running.

**Usage**

```ts
registerVersion(app, {
  service: "auth-service",
  version: "1.0.0",
  commit: "abc123"
});
```

**Response — `200 OK`**

```json
{
  "service": "auth-service",
  "version": "1.0.0",
  "commit": "abc123"
}
```

---

### `GET /metrics`

Exposes application and Node.js runtime metrics in Prometheus format.

**Usage**

```ts
registerMetrics(app);
```

Prometheus can scrape:

```text
GET /metrics
```

The endpoint returns metrics using the Prometheus exposition format.

## API Summary

| Endpoint   | Purpose                     | Success       |
| ---------- | --------------------------- | ------------- |
| `/health`  | Liveness probe              | `200`         |
| `/ready`   | Readiness probe             | `200` / `503` |
| `/version` | Service version information | `200`         |
| `/metrics` | Prometheus metrics          | `200`         |

## Example

```ts
import Fastify from "fastify";

import {
  registerHealth,
  registerReady,
  registerVersion,
  registerMetrics
} from "novamarket-service-core";

const app = Fastify();

registerHealth(app);

registerReady(app, {
  database: checkDatabase,
  redis: checkRedis
});

registerVersion(app, {
  service: "auth-service",
  version: "1.0.0",
  commit: "abc123"
});

registerMetrics(app);
```

All NovaMarket microservices can use these endpoints to expose a consistent service interface for orchestration, monitoring, and deployment infrastructure.
