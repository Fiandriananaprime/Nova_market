[CmdletBinding()]
param(
    [string]$InfrastructureRoot = '',
    [string]$EnvironmentPath
)

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

$errors = New-Object System.Collections.Generic.List[string]
$warnings = New-Object System.Collections.Generic.List[string]
if (-not $EnvironmentPath) { $EnvironmentPath = Join-Path $InfrastructureRoot '.env' }
$examplePath = Join-Path $InfrastructureRoot '.env.example'

if (-not (Test-Path -LiteralPath $EnvironmentPath)) {
    Write-Error "Environment file not found: $EnvironmentPath. Run scripts/environment/initialize-local-environment.ps1 first."
    return 1
}

$values = @{}
foreach ($line in Get-Content -LiteralPath $EnvironmentPath) {
    if ($line -match '^\s*#' -or $line -notmatch '=') { continue }
    $parts = $line -split '=', 2
    $key = $parts[0].Trim()
    if ($key -match '^[A-Za-z_][A-Za-z0-9_]*$') {
        $values[$key] = $parts[1].Trim()
    }
}

$requiredKeys = @(
    'POSTGRES_USER', 'POSTGRES_PASSWORD', 'POSTGRES_PORT',
    'RABBITMQ_USER', 'RABBITMQ_PASSWORD', 'RABBITMQ_URL',
    'COOKIE_SECRET', 'INTERNAL_SERVICE_TOKEN', 'TOTP_ENCRYPTION_KEY',
    'USER_AUTH_SECRET', 'MOCK_ADMIN_TOKEN', 'MOCK_PROVIDER_API_KEY',
    'MVOLA_CALLBACK_TOKEN', 'OTP_SECRET', 'PAYOUT_ENCRYPTION_KEY'
)
$secretKeys = @(
    'COOKIE_SECRET', 'INTERNAL_SERVICE_TOKEN', 'USER_AUTH_SECRET', 'MOCK_ADMIN_TOKEN',
    'MOCK_PROVIDER_API_KEY', 'MVOLA_CALLBACK_TOKEN', 'OTP_SECRET'
)
foreach ($key in $requiredKeys) {
    if (-not $values.ContainsKey($key) -or [string]::IsNullOrWhiteSpace($values[$key])) {
        $errors.Add("Missing required key: $key")
    }
    elseif ($values[$key] -match 'replace-with|changeme|\[TEMPLATE\]') {
        $errors.Add("Placeholder retained for: $key")
    }
}
foreach ($key in $secretKeys) {
    if ($values.ContainsKey($key) -and $values[$key].Length -lt 32) {
        $errors.Add("Secret value is shorter than 32 characters: $key")
    }
}
foreach ($key in @('TOTP_ENCRYPTION_KEY', 'PAYOUT_ENCRYPTION_KEY')) {
    if ($values.ContainsKey($key)) {
        try {
            $bytes = [Convert]::FromBase64String($values[$key])
            if ($bytes.Length -ne 32) { $errors.Add("Key must decode to 32 bytes: $key") }
        }
        catch { $errors.Add("Key is not valid base64: $key") }
    }
}

if (Test-Path -LiteralPath $examplePath) {
    $templateKeys = @(Get-Content -LiteralPath $examplePath | Where-Object { $_ -match '^\s*[A-Za-z_][A-Za-z0-9_]*=' } | ForEach-Object { ($_ -split '=', 2)[0].Trim() })
    $missingTemplateKeys = @($templateKeys | Where-Object { -not $values.ContainsKey($_) } | Select-Object -Unique)
    if ($missingTemplateKeys) {
        $warnings.Add("Template keys absent from local .env (optional or newly added): $($missingTemplateKeys -join ', ')")
    }
}

if ($values.ContainsKey('RABBITMQ_URL') -and $values.ContainsKey('RABBITMQ_USER') -and $values.ContainsKey('RABBITMQ_PASSWORD')) {
    try {
        $uri = [System.Uri]$values['RABBITMQ_URL']
        $escapedUser = [System.Uri]::EscapeDataString($values['RABBITMQ_USER'])
        $escapedPass = [System.Uri]::EscapeDataString($values['RABBITMQ_PASSWORD'])
        $expected = "amqp://$escapedUser`:$escapedPass@"
        if (-not $values['RABBITMQ_URL'].StartsWith($expected)) {
            $warnings.Add('RABBITMQ_URL credentials do not match RABBITMQ_USER/RABBITMQ_PASSWORD; services using the URL may fail to authenticate.')
        }
    }
    catch { $errors.Add('RABBITMQ_URL is not a valid AMQP URL') }
}

$portKeys = @('POSTGRES_PORT', 'TIMESCALE_PORT', 'RABBITMQ_PORT', 'RABBITMQ_MANAGEMENT_PORT', 'REDIS_PORT', 'MAILPIT_SMTP_PORT', 'MAILPIT_UI_PORT',
    'GATEWAY_PORT', 'AUTH_PORT', 'USER_PORT', 'PRODUCT_PORT', 'STORE_PORT', 'ORDER_PORT', 'PAYMENT_PORT', 'DELIVERY_PORT',
    'ADMIN_SERVICE_PORT', 'NOTIFICATION_PORT', 'EXPORT_PORT', 'MOCK_PROVIDER_PORT', 'MOCK_WALLET_PORT',
    'BUYER_FRONTEND_PORT', 'SELLER_FRONTEND_PORT', 'ADMIN_FRONTEND_PORT')
$seenPorts = @{}
foreach ($key in $portKeys) {
    if (-not $values.ContainsKey($key) -or -not $values[$key]) { continue }
    $port = 0
    if (-not [int]::TryParse($values[$key], [ref]$port) -or $port -lt 1 -or $port -gt 65535) {
        $errors.Add("Invalid TCP port for $key`: $($values[$key])")
        continue
    }
    if ($seenPorts.ContainsKey($port)) {
        $errors.Add("Port conflict: $key and $($seenPorts[$port]) both use $port")
    }
    else { $seenPorts[$port] = $key }
}

if ($values.ContainsKey('POSTGRES_HOST') -and $values['POSTGRES_HOST'] -match '\.novamarket\.mg|production') {
    $errors.Add('Local environment points to a production database host.')
}
if ($values.ContainsKey('SMTP_HOST') -and [string]::IsNullOrWhiteSpace($values['SMTP_HOST'])) {
    $warnings.Add('SMTP_HOST is empty; nova-notification-service will fail required-env validation at startup.')
}

foreach ($warning in $warnings) { Write-Warning $warning }
foreach ($errorItem in $errors) { Write-Error $errorItem -ErrorAction Continue }
Write-Output "Environment validation: $($errors.Count) error(s), $($warnings.Count) warning(s). Checked $($values.Count) keys in $EnvironmentPath."
if ($errors.Count -gt 0) { return 1 }
return 0
