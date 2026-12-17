[CmdletBinding()]
param(
    [string]$Destination,
    [string]$InfrastructureRoot = ''
)

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

if (-not $Destination) { $Destination = Split-Path -Parent $InfrastructureRoot }
$destinationRoot = [System.IO.Path]::GetFullPath($Destination)

$dockerfiles = @(
    @{ Name = 'nova-auth-service'; Path = Join-Path $destinationRoot 'nova_auth_service\Dockerfile' },
    @{ Name = 'Nova_user_service'; Path = Join-Path $destinationRoot 'Nova_user_service\Dockerfile' },
    @{ Name = 'Nova_product_service'; Path = Join-Path $destinationRoot 'Nova_product_service\Dockerfile' },
    @{ Name = 'Nova_store_service'; Path = Join-Path $destinationRoot 'Nova_store_service\Dockerfile' },
    @{ Name = 'Nova_order_service'; Path = Join-Path $destinationRoot 'Nova_order_service\Dockerfile' },
    @{ Name = 'Nova_payment_service'; Path = Join-Path $destinationRoot 'Nova_payment_service\Dockerfile' },
    @{ Name = 'Nova_delivery_service'; Path = Join-Path $destinationRoot 'Nova_delivery_service\Dockerfile' },
    @{ Name = 'Nova_notification_service'; Path = Join-Path $destinationRoot 'Nova_notification_service\Dockerfile' },
    @{ Name = 'nova_admin_service'; Path = Join-Path $destinationRoot 'nova_admin_service\Dockerfile' },
    @{ Name = 'Nova-api-gateway'; Path = Join-Path $destinationRoot 'NovaApiGateway\Dockerfile' },
    @{ Name = 'Nova-Market-Seller'; Path = Join-Path $destinationRoot 'Nova-Market-Seller\Dockerfile' },
    @{ Name = 'Nova-Market-Admin'; Path = Join-Path $destinationRoot 'Nova-Market-Admin\Dockerfile' },
    @{ Name = 'novamarket-data-export-worker'; Path = Join-Path $destinationRoot 'novamarket-data-export-worker\Dockerfile' },
    @{ Name = 'buyer-frontend (central)'; Path = Join-Path $InfrastructureRoot 'docker\buyer-frontend.Dockerfile' },
    @{ Name = 'mock-mobile-provider (central)'; Path = Join-Path $InfrastructureRoot 'docker\mock-mobile-provider.Dockerfile' },
    @{ Name = 'mock-wallet (central)'; Path = Join-Path $InfrastructureRoot 'docker\mock-wallet.Dockerfile' },
    @{ Name = 'export-service (central)'; Path = Join-Path $InfrastructureRoot 'docker\export-service.Dockerfile' }
)

$errors = 0
$rows = @()
foreach ($item in $dockerfiles) {
    if (-not (Test-Path -LiteralPath $item.Path)) {
        $rows += [pscustomobject]@{ Dockerfile = $item.Name; Status = 'MISSING'; Note = $item.Path }
        $errors++
        continue
    }
    $content = Get-Content -LiteralPath $item.Path -Raw
    $hasFrom = $content -match '(?m)^\s*FROM\s+\S+'
    $hasExpose = $content -match '(?m)^\s*EXPOSE\s+\d+'
    $hasSecret = $content -match '(?im)^\s*(ENV|ARG)\s+.*(PASSWORD|SECRET|TOKEN)\s*=\s*[^\$\s]'
    $contextDirectory = if ($item.Path -match 'nova_infrastructure') { Split-Path -Parent $item.Path } else { Split-Path -Parent $item.Path }
    $ignoreCandidates = @(
        (Join-Path $contextDirectory '.dockerignore'),
        ($item.Path + '.dockerignore'),
        (Join-Path $contextDirectory ((Split-Path -Leaf $item.Path) + '.dockerignore'))
    )
    $hasIgnore = @($ignoreCandidates | Where-Object { Test-Path -LiteralPath $_ }).Count -gt 0
    $issues = @()
    if (-not $hasFrom) { $issues += 'no FROM' }
    if (-not $hasExpose) { $issues += 'no EXPOSE' }
    if ($hasSecret) { $issues += 'possible embedded secret' }
    if (-not $hasIgnore) { $issues += 'no .dockerignore' }
    $status = if ($issues.Count -eq 0) { 'OK' } else { 'WARN' }
    if ($issues -match 'no FROM') { $errors++ }
    $rows += [pscustomobject]@{ Dockerfile = $item.Name; Status = $status; Note = ($issues -join '; ') }
}
$rows | Format-Table -AutoSize
Write-Output 'Note: Nova_analytics_service has no Dockerfile because its src/main.py is an empty scaffold with no runnable ASGI app.'
Write-Output "Dockerfile static validation: $($rows.Count) checked, $errors blocking error(s). Image builds require a running Docker daemon."
if ($errors -gt 0) { return 1 }
return 0
