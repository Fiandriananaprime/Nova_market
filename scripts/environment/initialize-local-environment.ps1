[CmdletBinding()]
param(
    [string]$InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path,
    [switch]$Force,
    [switch]$UpdateMissing
)

$examplePath = Join-Path $InfrastructureRoot '.env.example'
$environmentPath = Join-Path $InfrastructureRoot '.env'
if (-not (Test-Path -LiteralPath $examplePath)) {
    Write-Error "Environment template not found: $examplePath"
    return 1
}
if ($Force -and $UpdateMissing) {
    Write-Error 'Choose either -Force or -UpdateMissing, not both.'
    return 1
}

$templateLines = Get-Content -LiteralPath $examplePath
$environmentExists = Test-Path -LiteralPath $environmentPath
$keysToGenerate = @()
if ($environmentExists -and -not $Force) {
    $existingLines = Get-Content -LiteralPath $environmentPath
    $existingKeys = @($existingLines | Where-Object { $_ -match '^\s*[A-Za-z_][A-Za-z0-9_]*=' } | ForEach-Object { ($_ -split '=', 2)[0] })
    $missingKeys = @($templateLines | Where-Object { $_ -match '^\s*[A-Za-z_][A-Za-z0-9_]*=' } | ForEach-Object { ($_ -split '=', 2)[0] } | Where-Object { $existingKeys -notcontains $_ } | Select-Object -Unique)
    if (-not $missingKeys) {
        Write-Output "Preserved existing .env at $environmentPath; it contains every template key."
        return 0
    }
    if (-not $UpdateMissing) {
        Write-Warning "Preserved existing .env. Missing template keys: $($missingKeys -join ', '). Rerun with -UpdateMissing to append only missing keys."
        return 0
    }

    $keysToGenerate = $missingKeys
    $lines = @($existingLines)
    foreach ($line in $templateLines) {
        if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)=' -and $missingKeys -contains $Matches[1]) {
            $lines += $line
        }
    }
}
else {
    $lines = @($templateLines)
    $keysToGenerate = @($templateLines | Where-Object { $_ -match '^\s*[A-Za-z_][A-Za-z0-9_]*=' } | ForEach-Object { ($_ -split '=', 2)[0] })
}

function New-RandomBytes([int]$Length) {
    $bytes = New-Object byte[] $Length
    $generator = [System.Security.Cryptography.RandomNumberGenerator]::Create()
    try {
        $generator.GetBytes($bytes)
    }
    finally {
        $generator.Dispose()
    }
    return ,$bytes
}

function New-UrlSafeSecret([int]$Length = 32) {
    $encoded = [Convert]::ToBase64String((New-RandomBytes $Length))
    return $encoded.TrimEnd('=').Replace('+', '-').Replace('/', '_')
}

$postgresPassword = New-UrlSafeSecret
$rabbitPassword = New-UrlSafeSecret
$rabbitUser = 'nova'
if ($environmentExists -and $UpdateMissing) {
    foreach ($line in $existingLines) {
        if ($line -match '^RABBITMQ_USER=(.*)$') { $rabbitUser = $Matches[1] }
        if ($line -match '^RABBITMQ_PASSWORD=(.*)$') { $rabbitPassword = $Matches[1] }
    }
}
$encodedRabbitUser = [System.Uri]::EscapeDataString($rabbitUser)
$encodedRabbitPassword = [System.Uri]::EscapeDataString($rabbitPassword)
$values = @{
    POSTGRES_PASSWORD = $postgresPassword
    RABBITMQ_PASSWORD = $rabbitPassword
    RABBITMQ_URL = "amqp://$encodedRabbitUser`:$encodedRabbitPassword@rabbitmq:5672"
    COOKIE_SECRET = New-UrlSafeSecret
    INTERNAL_SERVICE_TOKEN = New-UrlSafeSecret
    TOTP_ENCRYPTION_KEY = [Convert]::ToBase64String((New-RandomBytes 32))
    USER_AUTH_SECRET = New-UrlSafeSecret
    MOCK_ADMIN_TOKEN = New-UrlSafeSecret
    MOCK_PROVIDER_API_KEY = New-UrlSafeSecret
    MVOLA_CALLBACK_TOKEN = New-UrlSafeSecret
    OTP_SECRET = New-UrlSafeSecret
    PAYOUT_ENCRYPTION_KEY = [Convert]::ToBase64String((New-RandomBytes 32))
    STRIPE_WEBHOOK_SECRET = "whsec_$(New-UrlSafeSecret)"
}

foreach ($key in $values.Keys) {
    if ($keysToGenerate -notcontains $key) {
        continue
    }
    $matched = $false
    for ($index = 0; $index -lt $lines.Count; $index++) {
        if ($lines[$index] -match "^$key=") {
            $lines[$index] = "$key=$($values[$key])"
            $matched = $true
        }
    }
    if (-not $matched) {
        Write-Error "Required key is missing from the environment template: $key"
        return 1
    }
}

$encoding = New-Object System.Text.UTF8Encoding -ArgumentList $false
[System.IO.File]::WriteAllText($environmentPath, (($lines -join "`n") + "`n"), $encoding)
if ($environmentExists -and $UpdateMissing) {
    Write-Output "Appended $($missingKeys.Count) missing template keys to $environmentPath without changing existing values."
}
else {
    Write-Output "Created local development environment at $environmentPath. External credentials remain unset."
}
return 0
