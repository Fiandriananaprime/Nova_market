[CmdletBinding()]
param([string]$EnvironmentPath)

. (Join-Path $PSScriptRoot '..\common.ps1')
$root = Get-NovaInfrastructureRoot
if (-not $EnvironmentPath) { $EnvironmentPath = Join-Path $root '.env' }
if (-not (Test-DockerAvailable)) { return 1 }
if (-not (Test-Path -LiteralPath $EnvironmentPath)) {
    Write-Error 'Missing .env. Run scripts/environment/initialize-local-environment.ps1 first.'
    return 1
}
$values = Get-NovaEnvironmentValues $EnvironmentPath
$pgUser = $values['POSTGRES_USER']; if (-not $pgUser) { $pgUser = 'nova' }
$failed = 0
Write-Output '=== Container state ==='
& docker compose --env-file $EnvironmentPath -f (Join-Path $root 'docker-compose.yml') ps -a
if ($LASTEXITCODE -ne 0) { $failed++ }
Write-Output '=== PostgreSQL databases ==='
& docker compose --env-file $EnvironmentPath -f (Join-Path $root 'docker-compose.yml') exec -T postgres psql -U $pgUser -d postgres -Atc "SELECT datname FROM pg_database WHERE datistemplate = false ORDER BY datname;"
if ($LASTEXITCODE -ne 0) { $failed++ }
Write-Output '=== RabbitMQ diagnostics ==='
& docker compose --env-file $EnvironmentPath -f (Join-Path $root 'docker-compose.yml') exec -T rabbitmq rabbitmq-diagnostics -q ping
if ($LASTEXITCODE -ne 0) { $failed++ }
Write-Output '=== Redis ping ==='
& docker compose --env-file $EnvironmentPath -f (Join-Path $root 'docker-compose.yml') exec -T redis redis-cli ping
if ($LASTEXITCODE -ne 0) { $failed++ }
Write-Output '=== HTTP health checks ==='
$healthOutput = & (Join-Path $PSScriptRoot '..\development\health.ps1') -EnvironmentPath $EnvironmentPath
$healthOutput | Out-Host
if ($healthOutput -contains 1) { $failed++ }
Write-Output "Stack verification finished with $failed failed check group(s)."
if ($failed -gt 0) { return 1 }
return 0
