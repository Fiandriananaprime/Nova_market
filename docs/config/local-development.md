# Local Development Configuration

## Generate a local environment

```powershell
.\scripts\environment\initialize-local-environment.ps1
```

The script copies `.env.example` to `.env` only when `.env` does not already
exist. It creates fresh random PostgreSQL, RabbitMQ, cookie, internal-service,
TOTP encryption, mock-provider, and payment callback secrets. It reuses the
generated RabbitMQ password in the broker URL. Existing `.env` values are
preserved. To append only keys added in later template versions, use
`.\scripts\environment\initialize-local-environment.ps1 -UpdateMissing`.
Use `-Force` only when you explicitly intend to replace your existing local
environment file.

The example credentials in `.env.example` are development-only placeholders.
Never use them in staging or production. The generated `.env` is ignored by
Git.

The local notification queues are `nova.notification.email`,
`nova.notification.phone`, and `nova.notification.push` on `nova.events`. The
current notification consumer binds the email and phone queues to
`auth.code.requested` and processes `order.created` / `delivery.updated` on
the configured channels. These defaults are not a validated ecosystem-wide
event contract.

## External credentials

- `NODE_AUTH_TOKEN` is needed only when a build needs private GitHub Packages.
- SMTP values are optional for starting the local stack; notification email
  delivery is not available until a local or external SMTP endpoint is set.
- Firebase Storage configuration is optional for local startup but required
  for workflows that upload or review seller documents.
- Local mock-provider API keys and payment callback/webhook secrets are
  generated for `.env`; they are not production credentials. Live provider
  credentials are not generated here. Use the local mock provider where the
  corresponding service supports it.

Do not put production credentials, real customer data, or production payment
secrets in local `.env` files.

## Service addresses and ports

The Compose network uses service DNS names (for example `postgres`,
`rabbitmq`, and `nova-order-service`). Host ports and application URLs are
listed in the root [README](../../README.md) and can be changed through
`.env`.

The local payment simulator runs at `http://localhost:4010`; the MockWallet
frontend runs at `http://localhost:5176`. They use generated local-only
credentials and the mock wallet database.

The existing Compose model targets the sibling repository folder layout shown
in the repository catalog. Run the setup script first so missing repositories
are cloned to that layout.

## Replacing an existing `.env`

The initializer preserves an existing `.env`. If replacement is intended,
first back up any custom settings, then run:

```powershell
.\scripts\environment\initialize-local-environment.ps1 -Force
```
