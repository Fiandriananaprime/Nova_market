# Centralized Test Runner

Run the relevant script from the infrastructure repository:

```powershell
.\scripts\testing\test-all.ps1
.\scripts\testing\test-backend.ps1
.\scripts\testing\test-frontend.ps1
.\scripts\testing\test-integration.ps1
.\scripts\testing\test-e2e.ps1
```

The runner reads the actual repository manifests and invokes declared unit
test scripts (`npm run test:run` / `npm test`), Maven wrapper tests, or
`python -m pytest` when a `tests` directory exists. A repository with no
explicit test command is reported as unsupported; missing clones are reported
as skipped. Failures do not stop the remaining repositories.

Integration and end-to-end scripts run only when a package declares
`test:integration` / `integration` or `test:e2e` / `e2e`. The current runner
does not create or start test infrastructure, apply migrations, or claim that
unsupported tests passed. Each run writes an ignored CSV report to
`reports/test-report.csv` and per-repository logs to `reports/logs/`. Review
logs before sharing them because test output can include environment details.

The `Nova_export_service` checkout has no Git origin and is not included in the
repository catalog. Review its test setup manually until its source URL and
intended checkout path are confirmed.
