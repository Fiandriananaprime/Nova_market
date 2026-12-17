[CmdletBinding()]
param(
    [string]$OutputDirectory,
    [string]$InfrastructureRoot = ''
)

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
$databases = @('nova_auth_service', 'nova_user_service', 'nova_product_service', 'nova_store_service', 'nova_order_service', 'nova_payment_service', 'nova_delivery_service', 'nova_admin_service', 'nova_notification_service', 'novamarket_exports', 'mock_mobile_provider')
if (-not $OutputDirectory) {
    $OutputDirectory = Join-Path $InfrastructureRoot ("backups\" + (Get-Date -Format 'yyyyMMdd-HHmmss'))
}
New-Item -ItemType Directory -Path $OutputDirectory -Force | Out-Null

$failures = 0
foreach ($database in $databases) {
    $remoteFile = "/tmp/$database.dump"
    & docker compose --env-file $environmentPath -f (Join-Path InfrastructureRoot 'docker-compose.yml') exec -T postgres sh -c "pg_dump -U $pgUser -Fc -d $database -f $remoteFile"
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "pg_dump failed for $database (database may not exist)."
        $failures++
        continue
    }
    & docker cp "nova-postgres`:$remoteFile" (Join-Path $OutputDirectory "$database.dump")
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "docker cp failed for $database."
        $failures++
        continue
    }
    & docker compose --env-file $environmentPath -f (Join-Path InfrastructureRoot 'docker-compose.yml') exec -T postgres rm -f $remoteFile | Out-Null
    Write-Output "Backed up $database"
}
Write-Output "Backup directory: $OutputDirectory ($failures failure(s))."
if ($failures -gt 0) { return 1 }
return 0
