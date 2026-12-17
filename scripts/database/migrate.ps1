[CmdletBinding()]
param(
    [string[]]$Repository,
    [string]$Destination,
    [string]$InfrastructureRoot = ''
)

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

. (Join-Path $InfrastructureRoot 'scripts\repositories\repository-catalog.ps1')
if (-not $Destination) { $Destination = Split-Path -Parent $InfrastructureRoot }
$destinationRoot = [System.IO.Path]::GetFullPath($Destination)

$prismaRepositories = @('nova_auth_service', 'Nova_user_service', 'Nova_product_service', 'Nova_store_service', 'Nova_notification_service', 'nova_admin_service')
if ($Repository) {
    $prismaRepositories = @($prismaRepositories | Where-Object { $Repository -contains $_ })
}

$results = @()
foreach ($directory in $prismaRepositories) {
    $repositoryPath = Join-Path $destinationRoot $directory
    $migrationPath = Join-Path $repositoryPath 'prisma\migrations'
    if (-not (Test-Path -LiteralPath $repositoryPath)) {
        $results += [pscustomobject]@{ Repository = $directory; Status = 'Skipped'; Detail = 'Repository is not cloned' }
        continue
    }
    if (-not (Test-Path -LiteralPath $migrationPath)) {
        $results += [pscustomobject]@{ Repository = $directory; Status = 'Unsupported'; Detail = 'No prisma/migrations directory' }
        continue
    }
    if (-not (Test-Path -LiteralPath (Join-Path $repositoryPath '.env'))) {
        $results += [pscustomobject]@{ Repository = $directory; Status = 'Failed'; Detail = 'Missing local .env; run scripts/environment/initialize-local-environment.ps1' }
        continue
    }
    Push-Location $repositoryPath
    & npm run prisma:deploy 2>&1 | ForEach-Object { Write-Output "[$directory] $_" }
    $exitCode = $LASTEXITCODE
    Pop-Location
    if ($exitCode -eq 0) {
        $results += [pscustomobject]@{ Repository = $directory; Status = 'Applied'; Detail = 'npm run prisma:deploy' }
    }
    else {
        $results += [pscustomobject]@{ Repository = $directory; Status = 'Failed'; Detail = "prisma:deploy exited $exitCode" }
    }
}

Write-Output 'Flyway services (order, payment, delivery) apply migrations automatically at Spring Boot startup.'
Write-Output 'MockMobileProvider applies migrations at start via its prestart script; export schema is bootstrapped by postgres/init-export.sql.'
$results | Format-Table -AutoSize
$failed = @($results | Where-Object Status -eq 'Failed').Count
if ($failed -gt 0) { return 1 }
return 0
