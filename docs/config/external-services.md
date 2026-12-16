# External Services and Credentials

Use separate credentials for local development, staging, and production.
Optional integrations must not block local startup unless the corresponding
feature is being exercised.

| Integration | Local development | Staging / production |
|---|---|---|
| GitHub and private npm packages | Use the developer's existing Git authentication; set `NODE_AUTH_TOKEN` only when required by a package build | Use a least-privilege CI/deployment token stored in the platform secret manager |
| Firebase Storage / identity | Leave unset for unrelated local workflows; use a dedicated test Firebase project for KYC tests | Configure the owning service's storage bucket and service identity; restrict object access by user and purpose |
| SMTP / email | Leave unset until email delivery is tested; never send test messages to real users | Configure a verified sender and provider credentials in the notification service's secret store |
| Payment providers | The Compose stack uses the local MockMobileProvider and generated local-only API/callback secrets; do not use live keys | Store separate test/live keys and webhook secrets in deployment secrets; verify callbacks and idempotency |
| Database | Use the local Compose PostgreSQL databases | Use private, service-owned databases and managed credentials |
| DNS, OAuth, SMS, monitoring | Not required for the local Compose baseline | Configure only for the corresponding deployment and service; keep values out of the repository |

The local MockWallet UI and MockMobileProvider are not substitutes for
provider certification or live payment reconciliation. The exact deployment platform, domains, OAuth providers, production database
locations, and monitoring provider are not defined by the local infrastructure
repository. Configure those values with the deployment owner rather than
inventing endpoints or committing credentials.
