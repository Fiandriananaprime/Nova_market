[CmdletBinding()]
param(
    [string]$EnvironmentPath,
    [int]$TimeoutSeconds = 5
)

. (Join-Path $PSScriptRoot '..\common.ps1')
$root = Get-NovaInfrastructureRoot
if (-not $EnvironmentPath) { $EnvironmentPath = Join-Path $root '.env' }
if (-not (Test-Path -LiteralPath $EnvironmentPath)) { $EnvironmentPath = Join-Path $root '.env.example' }
$envValues = Get-NovaEnvironmentValues $EnvironmentPath
function Port([string]$key, [string]$default) {
    if ($envValues.ContainsKey($key) -and $envValues[$key]) { return $envValues[$key] }
    return $default
}

$checks = @(
    @{ Name = 'API Gateway'; Url = "http://localhost:$(Port 'GATEWAY_PORT' '3000')/health" },
    @{ Name = 'Auth service'; Url = "http://localhost:$(Port 'AUTH_PORT' '3001')/health" },
    @{ Name = 'User service'; Url = "http://localhost:$(Port 'USER_PORT' '3002')/health" },
    @{ Name = 'Product service'; Url = "http://localhost:$(Port 'PRODUCT_PORT' '3003')/health" },
    @{ Name = 'Store service'; Url = "http://localhost:$(Port 'STORE_PORT' '3004')/health" },
    @{ Name = 'Order service'; Url = "http://localhost:$(Port 'ORDER_PORT' '3005')/actuator/health" },
    @{ Name = 'Payment service'; Url = "http://localhost:$(Port 'PAYMENT_PORT' '3006')/actuator/health" },
    @{ Name = 'Delivery service'; Url = "http://localhost:$(Port 'DELIVERY_PORT' '3007')/actuator/health" },
    @{ Name = 'Admin service'; Url = "http://localhost:$(Port 'ADMIN_SERVICE_PORT' '3008')/health" },
    @{ Name = 'Notification service'; Url = "http://localhost:$(Port 'NOTIFICATION_PORT' '3009')/health" },
    @{ Name = 'MockMobileProvider'; Url = "http://localhost:$(Port 'MOCK_PROVIDER_PORT' '4010')/health" },
    @{ Name = 'Buyer frontend'; Url = "http://localhost:$(Port 'BUYER_FRONTEND_PORT' '5173')/" },
    @{ Name = 'Seller frontend'; Url = "http://localhost:$(Port 'SELLER_FRONTEND_PORT' '5174')/" },
    @{ Name = 'Admin frontend'; Url = "http://localhost:$(Port 'ADMIN_FRONTEND_PORT' '5175')/" },
    @{ Name = 'MockWallet'; Url = "http://localhost:$(Port 'MOCK_WALLET_PORT' '5176')/" },
    @{ Name = 'Mailpit UI'; Url = "http://localhost:$(Port 'MAILPIT_UI_PORT' '8025')/" }
)

$rows = @()
$failed = 0
foreach ($check in $checks) {
    try {
        $response = Invoke-WebRequest -Uri $check.Url -TimeoutSec $TimeoutSeconds -UseBasicParsing -ErrorAction Stop
        $status = if ($response.StatusCode -ge 200 -and $response.StatusCode -lt 500) { 'Reachable' } else { 'Unexpected' }
        if ($status -ne 'Reachable') { $failed++ }
        $rows += [pscustomobject]@{ Component = $check.Name; Url = $check.Url; HttpStatus = $response.StatusCode; Result = $status }
    }
    catch {
        $code = ''
        if ($_.Exception.Response) { $code = [int]$_.Exception.Response.StatusCode }
        $result = if ($code) { 'HTTP error' } else { 'Unreachable' }
        $failed++
        $rows += [pscustomobject]@{ Component = $check.Name; Url = $check.Url; HttpStatus = $code; Result = $result }
    }
}
$rows | Format-Table -AutoSize
Write-Output "Health summary: $($rows.Count - $failed) reachable, $failed unreachable or erroring."
if ($failed -gt 0) { return 1 }
return 0
