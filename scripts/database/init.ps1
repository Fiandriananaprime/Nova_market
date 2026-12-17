[CmdletBinding()]
param([string]$InfrastructureRoot = '')

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

. (Join-Path $InfrastructureRoot 'scripts\common.ps1')
if (-not (Test-DockerAvailable)) { return 1 }
$environmentPath = Join-Path $InfrastructureRoot '.env'
if (-not (Test-Path -LiteralPath $environmentPath)) {
    Write-Error 'Missing .env. Run scripts/environment/initialize-local-environment.ps1 first.'
    return 1
}
$values = Get-NovaEnvironmentValues $environmentPath
$pgUser = $values['POSTGRES_USER']
if (-not $pgUser) { $pgUser = 'nova' }
$composeArgs = @('--env-file', $environmentPath, '-f', (Join-Path $InfrastructureRoot 'docker-compose.yml'))
& docker compose @composeArgs up -d --wait postgres
if ($LASTEXITCODE -ne 0) {
    Write-Error 'Could not start PostgreSQL.'
    return 1
}

$databases = @('nova_auth_service', 'nova_user_service', 'nova_product_service', 'nova_store_service', 'nova_order_service', 'nova_payment_service', 'nova_delivery_service', 'nova_admin_service', 'nova_notification_service', 'novamarket_exports', 'mock_mobile_provider')
$failures = 0
foreach ($database in $databases) {
    $exists = & docker compose @composeArgs exec -T postgres psql -U $pgUser -d postgres -tAc "SELECT 1 FROM pg_database WHERE datname='$database'"
    if ($LASTEXITCODE -ne 0) { $failures++; continue }
    if (($exists | Out-String).Trim() -eq '1') {
        Write-Output "Database exists: $database"
    }
    else {
        & docker compose @composeArgs exec -T postgres createdb -U $pgUser $database
        if ($LASTEXITCODE -eq 0) { Write-Output "Created database: $database" }
        else { Write-Warning "Could not create database: $database"; $failures++ }
    }
}
Write-Output 'PostgreSQL initialization uses postgres/init.sql on first volume creation. Existing volumes are repaired above without dropping data.'
if ($failures -gt 0) { return 1 }
return 0
