# Nova export service

Owns buyer/seller export jobs and the internal API used by `novamarket-data-export-worker`.
The service writes a database outbox record with each request and publishes it to RabbitMQ,
so a temporary broker outage does not lose an accepted request.

Apply `migrations/V1__data_export_jobs.sql` to the export service database before starting it.
Configure `DATABASE_URL`, the shared `INTERNAL_SERVICE_TOKEN`, RabbitMQ, and private Firebase
Storage credentials in the deployment environment. Do not commit credentials.

The public routes are mounted at `/api/account/data-export`; internal worker routes are
mounted under `/internal/data-exports`. Internal dataset endpoints remain owned by each
domain service and are specified in `novamarket-data-export-worker/docs/service-export-contract.md`.
