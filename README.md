# Nova infrastructure

This directory starts the Nova Market local infrastructure and all services.

1. Copy `.env.example` to `.env` and adjust local credentials if needed.
2. Run `docker compose up --build` from this directory.
3. Stop the stack with `docker compose down`.

The gateway is available at `http://localhost:3000`, the seller frontend at
`http://localhost:5174`, and the admin frontend at `http://localhost:5175`.
PostgreSQL, RabbitMQ, and Redis are shared infrastructure containers. Each
service gets its own PostgreSQL database, initialized by `postgres/init.sql`.