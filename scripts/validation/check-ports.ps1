[CmdletBinding()]
param(
    [string]$EnvironmentPath,
    [string]$InfrastructureRoot = ''
)

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

. (Join-Path $InfrastructureRoot 'scripts\common.ps1')
if (-not $EnvironmentPath) { $EnvironmentPath = Join-Path $InfrastructureRoot '.env' }
if (-not (Test-Path -LiteralPath $EnvironmentPath)) { $EnvironmentPath = Join-Path $InfrastructureRoot '.env.example' }
$values = Get-NovaEnvironmentValues $EnvironmentPath
$portKeys = @('POSTGRES_PORT', 'TIMESCALE_PORT', 'RABBITMQ_PORT', 'RABBITMQ_MANAGEMENT_PORT', 'REDIS_PORT', 'MAILPIT_SMTP_PORT', 'MAILPIT_UI_PORT',
    'GATEWAY_PORT', 'AUTH_PORT', 'USER_PORT', 'PRODUCT_PORT', 'STORE_PORT', 'ORDER_PORT', 'PAYMENT_PORT', 'DELIVERY_PORT',
    'ADMIN_SERVICE_PORT', 'NOTIFICATION_PORT', 'EXPORT_PORT', 'MOCK_PROVIDER_PORT', 'MOCK_WALLET_PORT',
    'BUYER_FRONTEND_PORT', 'SELLER_FRONTEND_PORT', 'ADMIN_FRONTEND_PORT')
$seen = @{}
$rows = @()
foreach ($key in $portKeys) {
    if (-not $values.ContainsKey($key) -or -not $values[$key]) { continue }
    $port = [int]$values[$key]
    $conflictKey = ''
    if ($seen.ContainsKey($port)) { $conflictKey = $seen[$port] }
    else { $seen[$port] = $key }
    $listener = $false
    if (Get-Command Get-NetTCPConnection -ErrorAction SilentlyContinue) {
        $connection = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($connection) { $listener = $true }
    }
    $rows += [pscustomobject]@{ Key = $key; Port = $port; InUse = $listener; DuplicateOf = $conflictKey }
}
$rows | Format-Table -AutoSize
$duplicates = @($rows | Where-Object { $_.DuplicateOf -ne '' }).Count
$inUse = @($rows | Where-Object InUse).Count
Write-Output "Port check: $duplicates duplicate template port(s), $inUse port(s) currently listening on this host."
if ($duplicates -gt 0) { return 1 }
return 0
