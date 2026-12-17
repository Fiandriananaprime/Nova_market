[CmdletBinding()]
param(
    [string]$InfrastructureRoot = '',
    [switch]$Force,
    [switch]$UpdateMissing,
    [switch]$SkipServiceEnvironments,
    [switch]$ForceServiceEnvironments
)

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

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
        $finalLines = @($existingLines)
    }
    elseif (-not $UpdateMissing) {
        Write-Warning "Preserved existing .env. Missing template keys: $($missingKeys -join ', '). Rerun with -UpdateMissing to append only missing keys."
        $finalLines = @($existingLines)
    }
    else {
        $keysToGenerate = $missingKeys
        $lines = @($existingLines)
        foreach ($line in $templateLines) {
            if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)=' -and $missingKeys -contains $Matches[1]) {
                $lines += $line
            }
        }
        $finalLines = $null
    }
}
else {
    $lines = @($templateLines)
    $keysToGenerate = @($templateLines | Where-Object { $_ -match '^\s*[A-Za-z_][A-Za-z0-9_]*=' } | ForEach-Object { ($_ -split '=', 2)[0] })
    $finalLines = $null
}

if ($null -ne $finalLines) {
    # Preserve mode succeeded; still generate per-service files below.
}
else {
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
            if ($line -match '^POSTGRES_PASSWORD=(.*)$') { $postgresPassword = $Matches[1] }
            if ($line -match '^RABBITMQ_USER=(.*)$') { $rabbitUser = $Matches[1] }
            if ($line -match '^RABBITMQ_PASSWORD=(.*)$') { $rabbitPassword = $Matches[1] }
        }
    }
    $encodedRabbitUser = [System.Uri]::EscapeDataString($rabbitUser)
    $encodedRabbitPassword = [System.Uri]::EscapeDataString($rabbitPassword)
    $values = @{
        POSTGRES_PASSWORD = $postgresPassword
        TIMESCALE_PASSWORD = $postgresPassword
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
    $finalLines = @($lines)
    if ($environmentExists -and $UpdateMissing) {
        Write-Output "Appended $($missingKeys.Count) missing template keys to $environmentPath without changing existing values."
    }
    else {
        Write-Output "Created local development environment at $environmentPath. External credentials remain unset."
    }
}

if ($SkipServiceEnvironments) {
    return 0
}

$envValues = @{}
foreach ($line in $finalLines) {
    if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)=(.*)$') {
        $envValues[$Matches[1]] = $Matches[2]
    }
}
function Get-Value([string]$Key, [string]$Default = '') {
    if ($envValues.ContainsKey($Key) -and $envValues[$Key] -ne '') { return $envValues[$Key] }
    return $Default
}

$parentRoot = Split-Path -Parent $InfrastructureRoot
$pgUser = [System.Uri]::EscapeDataString((Get-Value 'POSTGRES_USER' 'nova'))
$pgPass = [System.Uri]::EscapeDataString((Get-Value 'POSTGRES_PASSWORD' 'nova_local_password'))
$rbUser = [System.Uri]::EscapeDataString((Get-Value 'RABBITMQ_USER' 'nova'))
$rbPass = [System.Uri]::EscapeDataString((Get-Value 'RABBITMQ_PASSWORD' 'nova_local_password'))
$localRabbit = "amqp://$rbUser`:$rbPass@localhost:$(Get-Value 'RABBITMQ_PORT' '5672')"
$dbBase = "postgresql://$pgUser`:$pgPass@localhost:$(Get-Value 'POSTGRES_PORT' '5432')"
$gatewayPort = Get-Value 'GATEWAY_PORT' '3000'
$tsUser = [System.Uri]::EscapeDataString((Get-Value 'TIMESCALE_USER' 'nova_analytics'))
$tsPass = [System.Uri]::EscapeDataString((Get-Value 'TIMESCALE_PASSWORD' 'nova_local_password'))
$serviceVersion = Get-Value 'SERVICE_VERSION' '1.0.0'
$gitCommit = Get-Value 'GIT_COMMIT' 'local'
$smtpHost = 'localhost'
$smtpPort = Get-Value 'MAILPIT_SMTP_PORT' '1025'
$smtpUser = Get-Value 'SMTP_USER' 'nova-local'
$smtpPassword = Get-Value 'SMTP_PASSWORD' 'nova-local-password'
$smtpFrom = Get-Value 'SMTP_FROM' 'no-reply@novamarket.local'
$mockProviderPort = Get-Value 'MOCK_PROVIDER_PORT' '4010'
$buyerOrigin = "http://localhost:$(Get-Value 'BUYER_FRONTEND_PORT' '5173')"
$sellerOrigin = "http://localhost:$(Get-Value 'SELLER_FRONTEND_PORT' '5174')"
$adminOrigin = "http://localhost:$(Get-Value 'ADMIN_FRONTEND_PORT' '5175')"
$walletOrigin = "http://localhost:$(Get-Value 'MOCK_WALLET_PORT' '5176')"
$authUrl = "http://localhost:$(Get-Value 'AUTH_PORT' '3001')"
$userUrl = "http://localhost:$(Get-Value 'USER_PORT' '3002')"
$productUrl = "http://localhost:$(Get-Value 'PRODUCT_PORT' '3003')"
$storeUrl = "http://localhost:$(Get-Value 'STORE_PORT' '3004')"
$orderUrl = "http://localhost:$(Get-Value 'ORDER_PORT' '3005')"
$paymentUrl = "http://localhost:$(Get-Value 'PAYMENT_PORT' '3006')"
$deliveryUrl = "http://localhost:$(Get-Value 'DELIVERY_PORT' '3007')"
$adminUrl = "http://localhost:$(Get-Value 'ADMIN_SERVICE_PORT' '3008')"
$notificationUrl = "http://localhost:$(Get-Value 'NOTIFICATION_PORT' '3009')"
$exportUrl = "http://localhost:$(Get-Value 'EXPORT_PORT' '3010')"

$serviceEnvironments = [ordered]@{
    'nova_auth_service' = @(
        'NODE_ENV=development'
        "PORT=$(Get-Value 'AUTH_PORT' '3001')"
        "SERVICE_VERSION=$serviceVersion"
        "GIT_COMMIT=$gitCommit"
        "DATABASE_URL=$dbBase/nova_auth_service"
        "REDIS_URL=redis://localhost:$(Get-Value 'REDIS_PORT' '6379')"
        "USER_SERVICE=$userUrl"
        "RABBITMQ_URL=$localRabbit"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
        "TOTP_ENCRYPTION_KEY=$(Get-Value 'TOTP_ENCRYPTION_KEY')"
        "COOKIE_SECRET=$(Get-Value 'COOKIE_SECRET')"
        "GOOGLE_OAUTH_CLIENT_ID=$(Get-Value 'GOOGLE_OAUTH_CLIENT_ID')"
        "GOOGLE_OAUTH_CLIENT_SECRET=$(Get-Value 'GOOGLE_OAUTH_CLIENT_SECRET')"
        "GOOGLE_OAUTH_REDIRECT_URI=$(Get-Value 'GOOGLE_OAUTH_REDIRECT_URI' 'http://localhost:3000/auth/oauth/google/callback')"
        "FACEBOOK_OAUTH_CLIENT_ID=$(Get-Value 'FACEBOOK_OAUTH_CLIENT_ID')"
        "FACEBOOK_OAUTH_CLIENT_SECRET=$(Get-Value 'FACEBOOK_OAUTH_CLIENT_SECRET')"
        "FACEBOOK_OAUTH_REDIRECT_URI=$(Get-Value 'FACEBOOK_OAUTH_REDIRECT_URI' 'http://localhost:3000/auth/oauth/facebook/callback')"
        "FACEBOOK_GRAPH_VERSION=$(Get-Value 'FACEBOOK_GRAPH_VERSION' 'v20.0')"
        "OAUTH_SUCCESS_REDIRECT_URL=$(Get-Value 'OAUTH_SUCCESS_REDIRECT_URL' 'http://localhost:5173/')"
        "OAUTH_FAILURE_REDIRECT_URL=$(Get-Value 'OAUTH_FAILURE_REDIRECT_URL' 'http://localhost:5173/login')"
        "OAUTH_ALLOWED_REDIRECT_ORIGINS=$(Get-Value 'OAUTH_ALLOWED_REDIRECT_ORIGINS' 'http://localhost:5173,http://localhost:5174')"
    )
    'Nova_user_service' = @(
        'NODE_ENV=development'
        "PORT=$(Get-Value 'USER_PORT' '3002')"
        "SERVICE_VERSION=$serviceVersion"
        "GIT_COMMIT=$gitCommit"
        "DATABASE_URL=$dbBase/nova_user_service"
        'PRODUCT_GRPC_HOST=localhost'
        "PRODUCT_GRPC_PORT=$(Get-Value 'PRODUCT_GRPC_PORT' '50051')"
        "ORDER_GRPC_ADDRESS=localhost:$(Get-Value 'BUYER_DETAILS_GRPC_PORT' '9094')"
        "DELIVERY_GRPC_ADDRESS=localhost:$(Get-Value 'DELIVERY_GRPC_PORT' '9096')"
        "DATA_EXPORT_GRPC_PORT=$(Get-Value 'DATA_EXPORT_GRPC_PORT' '50052')"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
    )
    'Nova_product_service' = @(
        'NODE_ENV=development'
        "PORT=$(Get-Value 'PRODUCT_PORT' '3003')"
        "SERVICE_VERSION=$serviceVersion"
        "GIT_COMMIT=$gitCommit"
        "PRODUCT_GRPC_PORT=$(Get-Value 'PRODUCT_GRPC_PORT' '50051')"
        'STORE_GRPC_ADDRESS=localhost:9095'
        "DATABASE_URL=$dbBase/nova_product_service"
        "RABBITMQ_URL=$localRabbit"
        "RABBITMQ_EXCHANGE=$(Get-Value 'RABBITMQ_EXCHANGE' 'nova.events')"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
        "FIREBASE_STORAGE_BUCKET=$(Get-Value 'FIREBASE_STORAGE_BUCKET')"
    )
    'Nova_store_service' = @(
        'NODE_ENV=development'
        "PORT=$(Get-Value 'STORE_PORT' '3004')"
        "SERVICE_VERSION=$serviceVersion"
        "GIT_COMMIT=$gitCommit"
        'STORE_GRPC_PORT=9095'
        "DATABASE_URL=$dbBase/nova_store_service"
        "ADMIN_GRPC_ADDRESS=localhost:$(Get-Value 'ADMIN_GRPC_PORT' '50052')"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
    )
    'Nova_order_service' = @(
        "SERVER_PORT=$(Get-Value 'ORDER_PORT' '3005')"
        'DB_URL=jdbc:postgresql://localhost:5432/nova_order_service'
        "DB_USERNAME=$(Get-Value 'POSTGRES_USER' 'nova')"
        "DB_PASSWORD=$(Get-Value 'POSTGRES_PASSWORD')"
        'SPRING_DATASOURCE_URL=jdbc:postgresql://localhost:5432/nova_order_service'
        "SPRING_DATASOURCE_USERNAME=$(Get-Value 'POSTGRES_USER' 'nova')"
        "SPRING_DATASOURCE_PASSWORD=$(Get-Value 'POSTGRES_PASSWORD')"
        'SPRING_RABBITMQ_HOST=localhost'
        "SPRING_RABBITMQ_PORT=$(Get-Value 'RABBITMQ_PORT' '5672')"
        "SPRING_RABBITMQ_USERNAME=$(Get-Value 'RABBITMQ_USER' 'nova')"
        "SPRING_RABBITMQ_PASSWORD=$(Get-Value 'RABBITMQ_PASSWORD')"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
        'PRODUCT_GRPC_HOST=localhost'
        "PRODUCT_GRPC_PORT=$(Get-Value 'PRODUCT_GRPC_PORT' '50051')"
        "PAYMENT_SERVICE_URL=$paymentUrl"
        "DELIVERY_SERVICE_URL=$deliveryUrl"
    )
    'Nova_payment_service' = @(
        "SERVER_PORT=$(Get-Value 'PAYMENT_PORT' '3006')"
        'DB_URL=jdbc:postgresql://localhost:5432/nova_payment_service'
        "DB_USERNAME=$(Get-Value 'POSTGRES_USER' 'nova')"
        "DB_PASSWORD=$(Get-Value 'POSTGRES_PASSWORD')"
        'RABBITMQ_HOST=localhost'
        "RABBITMQ_PORT=$(Get-Value 'RABBITMQ_PORT' '5672')"
        "RABBITMQ_USERNAME=$(Get-Value 'RABBITMQ_USER' 'nova')"
        "RABBITMQ_PASSWORD=$(Get-Value 'RABBITMQ_PASSWORD')"
        "SPRING_RABBITMQ_HOST=localhost"
        "SPRING_RABBITMQ_PORT=$(Get-Value 'RABBITMQ_PORT' '5672')"
        "SPRING_RABBITMQ_USERNAME=$(Get-Value 'RABBITMQ_USER' 'nova')"
        "SPRING_RABBITMQ_PASSWORD=$(Get-Value 'RABBITMQ_PASSWORD')"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
        "ORDER_SERVICE_BASE_URL=$orderUrl/api"
        "MOBILE_PROVIDER_BASE_URL=http://localhost:$mockProviderPort"
        "MOBILE_PROVIDER_API_KEY=$(Get-Value 'MOCK_PROVIDER_API_KEY')"
        "MOBILE_PROVIDER_PAYOUT_CALLBACK_URL=$paymentUrl/internal/webhooks/mock-payout"
        "MVOLA_CALLBACK_TOKEN=$(Get-Value 'MVOLA_CALLBACK_TOKEN')"
        "MVOLA_CALLBACK_URL=$paymentUrl/webhooks/mvola/$(Get-Value 'MVOLA_CALLBACK_TOKEN')"
        "MVOLA_MERCHANT_MSISDN=$(Get-Value 'MVOLA_MERCHANT_MSISDN' '0343500001')"
        "ORANGE_MONEY_MERCHANT_MSISDN=$(Get-Value 'ORANGE_MONEY_MERCHANT_MSISDN' '0321234567')"
        "ORANGE_MONEY_NOTIFICATION_URL=$paymentUrl/webhooks/orange-money"
        "ORANGE_MONEY_RETURN_URL=http://localhost:$gatewayPort/checkout/complete"
        "ORANGE_MONEY_CANCEL_URL=http://localhost:$gatewayPort/checkout/cancelled"
        "SMS_WEBHOOK_URL=http://localhost:$mockProviderPort"
        "SMS_API_KEY=$(Get-Value 'MOCK_PROVIDER_API_KEY')"
        "OTP_SECRET=$(Get-Value 'OTP_SECRET')"
        "PAYOUT_ENCRYPTION_KEY=$(Get-Value 'PAYOUT_ENCRYPTION_KEY')"
        "STRIPE_WEBHOOK_SECRET=$(Get-Value 'STRIPE_WEBHOOK_SECRET')"
    )
    'Nova_delivery_service' = @(
        "SERVER_PORT=$(Get-Value 'DELIVERY_PORT' '3007')"
        'SPRING_DATASOURCE_URL=jdbc:postgresql://localhost:5432/nova_delivery_service'
        "SPRING_DATASOURCE_USERNAME=$(Get-Value 'POSTGRES_USER' 'nova')"
        "SPRING_DATASOURCE_PASSWORD=$(Get-Value 'POSTGRES_PASSWORD')"
        'SPRING_RABBITMQ_HOST=localhost'
        "SPRING_RABBITMQ_PORT=$(Get-Value 'RABBITMQ_PORT' '5672')"
        "SPRING_RABBITMQ_USERNAME=$(Get-Value 'RABBITMQ_USER' 'nova')"
        "SPRING_RABBITMQ_PASSWORD=$(Get-Value 'RABBITMQ_PASSWORD')"
        'SPRING_DATA_REDIS_HOST=localhost'
        "SPRING_DATA_REDIS_PORT=$(Get-Value 'REDIS_PORT' '6379')"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
        "ORDER_SERVICE_BASE_URL=$orderUrl/api"
    )
    'Nova_notification_service' = @(
        'NODE_ENV=development'
        "PORT=$(Get-Value 'NOTIFICATION_PORT' '3009')"
        "SERVICE_VERSION=$serviceVersion"
        "GIT_COMMIT=$gitCommit"
        "DATABASE_URL=$dbBase/nova_notification_service"
        "RABBITMQ_URL=$localRabbit"
        "RABBITMQ_EXCHANGE=$(Get-Value 'RABBITMQ_EXCHANGE' 'nova.events')"
        "RABBITMQ_EMAIL_QUEUE=$(Get-Value 'RABBITMQ_EMAIL_QUEUE' 'nova.notification.email')"
        "RABBITMQ_PHONE_QUEUE=$(Get-Value 'RABBITMQ_PHONE_QUEUE' 'nova.notification.phone')"
        "RABBITMQ_PUSH_QUEUE=$(Get-Value 'RABBITMQ_PUSH_QUEUE' 'nova.notification.push')"
        "SMTP_HOST=$smtpHost"
        "SMTP_PORT=$smtpPort"
        "SMTP_USER=$smtpUser"
        "SMTP_PASSWORD=$smtpPassword"
        "SMTP_FROM=$smtpFrom"
        "SMS_WEBHOOK_URL=http://localhost:$mockProviderPort/__mock/verification/sendVerification"
        "SMS_API_KEY=$(Get-Value 'MOCK_PROVIDER_API_KEY')"
        "MOCK_PROVIDER_API_KEY=$(Get-Value 'MOCK_PROVIDER_API_KEY')"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
    )
    'nova_admin_service' = @(
        'NODE_ENV=development'
        "PORT=$(Get-Value 'ADMIN_SERVICE_PORT' '3008')"
        "GRPC_PORT=$(Get-Value 'ADMIN_GRPC_PORT' '50052')"
        'GRPC_BIND_ADDRESS=0.0.0.0'
        "DATABASE_URL=$dbBase/nova_admin_service"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
        "AUTH_SERVICE_URL=$authUrl"
        "STORE_SERVICE_URL=$storeUrl"
        "FIREBASE_STORAGE_BUCKET=$(Get-Value 'FIREBASE_STORAGE_BUCKET')"
    )
    'NovaApiGateway' = @(
        'NODE_ENV=development'
        'HOST=0.0.0.0'
        "PORT=$gatewayPort"
        'LOG_LEVEL=info'
        "SERVICE_VERSION=$serviceVersion"
        "GIT_COMMIT=$gitCommit"
        "COOKIE_SECRET=$(Get-Value 'COOKIE_SECRET')"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
        "REDIS_URL=redis://localhost:$(Get-Value 'REDIS_PORT' '6379')"
        "AUTH_SERVICE_URL=$authUrl"
        "USER_SERVICE_URL=$userUrl"
        "PRODUCT_SERVICE_URL=$productUrl"
        "STORE_SERVICE_URL=$storeUrl"
        "ORDER_SERVICE_URL=$orderUrl"
        "PAYMENT_SERVICE_URL=$paymentUrl"
        "DELIVERY_SERVICE_URL=$deliveryUrl"
        "ADMIN_SERVICE_URL=$adminUrl"
        "NOTIFICATION_SERVICE_URL=$notificationUrl"
        "EXPORT_SERVICE_URL=$exportUrl"
        "CLIENT_FRONTEND_URL=$buyerOrigin"
        "SELLER_FRONTEND_URL=$sellerOrigin"
        "ADMIN_FRONTEND_URL=$adminOrigin"
    )
    'Nova-Market-Buyer' = @(
        "VITE_API_URL=http://localhost:$gatewayPort"
        "VITE_STRIPE_PUBLISHABLE_KEY=$(Get-Value 'VITE_STRIPE_PUBLISHABLE_KEY' 'pk_test_local_placeholder')"
    )
    'Nova-Market-Seller' = @(
        "VITE_API_URL=http://localhost:$gatewayPort"
    )
    'Nova-Market-Admin' = @(
        "VITE_API_URL=http://localhost:$gatewayPort"
        "VITE_FIREBASE_API_KEY=$(Get-Value 'VITE_FIREBASE_API_KEY')"
        "VITE_FIREBASE_AUTH_DOMAIN=$(Get-Value 'VITE_FIREBASE_AUTH_DOMAIN')"
        "VITE_FIREBASE_PROJECT_ID=$(Get-Value 'VITE_FIREBASE_PROJECT_ID')"
        "VITE_FIREBASE_STORAGE_BUCKET=$(Get-Value 'VITE_FIREBASE_STORAGE_BUCKET')"
        "VITE_FIREBASE_MESSAGING_SENDER_ID=$(Get-Value 'VITE_FIREBASE_MESSAGING_SENDER_ID')"
        "VITE_FIREBASE_APP_ID=$(Get-Value 'VITE_FIREBASE_APP_ID')"
    )
    'MockProvider/mock-mobile-money-service' = @(
        'NODE_ENV=development'
        "PORT=$mockProviderPort"
        'HOST=0.0.0.0'
        'LOG_LEVEL=info'
        'DATABASE_URL=postgresql://' + "$pgUser`:$pgPass@localhost:$(Get-Value 'POSTGRES_PORT' '5432')/mock_mobile_provider"
        "USER_AUTH_SECRET=$(Get-Value 'USER_AUTH_SECRET')"
        "MAX_BALANCE=$(Get-Value 'MAX_BALANCE' '10000000')"
        "MOCK_PROVIDER_API_KEY=$(Get-Value 'MOCK_PROVIDER_API_KEY')"
        "MVOLA_MSISDN_PREFIXES=$(Get-Value 'MVOLA_MSISDN_PREFIXES' '034,038')"
        "ORANGE_MONEY_MSISDN_PREFIXES=$(Get-Value 'ORANGE_MONEY_MSISDN_PREFIXES' '032,037')"
        "USER_FRONTEND_ORIGINS=$buyerOrigin,$walletOrigin"
        "ADMIN_FRONTEND_ORIGINS=$adminOrigin"
        "PUBLIC_BASE_URL=http://localhost:$mockProviderPort"
        "MOCK_ADMIN_TOKEN=$(Get-Value 'MOCK_ADMIN_TOKEN')"
        "MVOLA_CLIENT_KEY=$(Get-Value 'MVOLA_CLIENT_KEY' 'local-mock-client-key')"
        "MVOLA_CLIENT_SECRET=$(Get-Value 'MVOLA_CLIENT_SECRET' 'local-mock-client-secret')"
        "ORANGE_BASIC_AUTH=$(Get-Value 'ORANGE_BASIC_AUTH' 'Basic bm92YS1sb2NhbDpsb2NhbC1vcmFuZ2Utc2VjcmV0')"
        "CALLBACK_ALLOWED_HOSTS=$(Get-Value 'CALLBACK_ALLOWED_HOSTS' 'localhost,nova-payment-service')"
    )
    'frontProvider' = @(
        "VITE_API_URL=http://localhost:$mockProviderPort"
    )
    'Nova_analytics_service' = @(
        'APP_ENV=development'
        "DATABASE_URL=postgresql://$tsUser`:$tsPass@localhost:$(Get-Value 'TIMESCALE_PORT' '5433')/$(Get-Value 'TIMESCALE_DB' 'nova_analytics')"
        "RABBITMQ_URL=$localRabbit"
        "REDIS_URL=redis://localhost:$(Get-Value 'REDIS_PORT' '6379')"
        '# Status: scaffold only (empty src/main.py); do not assume a runnable API.'
    )
    'Nova_export_service' = @(
        'NODE_ENV=development'
        'HOST=0.0.0.0'
        "PORT=$(Get-Value 'EXPORT_PORT' '3010')"
        "DATABASE_URL=$dbBase/novamarket_exports"
        "INTERNAL_SERVICE_TOKEN=$(Get-Value 'INTERNAL_SERVICE_TOKEN')"
        "RABBITMQ_URL=$localRabbit"
        "RABBITMQ_EXCHANGE=$(Get-Value 'RABBITMQ_EXPORT_EXCHANGE' 'nova.data-export')"
        'RABBITMQ_REQUESTED_ROUTING_KEY=data.export.requested'
        "FIREBASE_STORAGE_BUCKET=$(Get-Value 'FIREBASE_STORAGE_BUCKET')"
        "GOOGLE_APPLICATION_CREDENTIALS=$(Get-Value 'GOOGLE_APPLICATION_CREDENTIALS')"
        "EXPORT_STORAGE_PREFIX=$(Get-Value 'EXPORT_STORAGE_PREFIX' 'data-exports')"
        "EXPORT_TTL_HOURS=$(Get-Value 'EXPORT_TTL_HOURS' '24')"
        "EXPORT_SIGNED_URL_TTL_MS=$(Get-Value 'EXPORT_SIGNED_URL_TTL_MS' '600000')"
    )
}

$createdCount = 0
$skippedCount = 0
$utf8NoBom = New-Object System.Text.UTF8Encoding -ArgumentList $false
foreach ($relativeDirectory in $serviceEnvironments.Keys) {
    $targetDirectory = Join-Path $parentRoot $relativeDirectory
    if (-not (Test-Path -LiteralPath $targetDirectory -PathType Container)) {
        continue
    }
    $targetEnvironment = Join-Path $targetDirectory '.env'
    if ((Test-Path -LiteralPath $targetEnvironment) -and -not $ForceServiceEnvironments) {
        $skippedCount++
        continue
    }
    $contentLines = @($serviceEnvironments[$relativeDirectory] | ForEach-Object { "$_" })
    $header = @('# Generated by nova_infrastructure local setup. Local development defaults only.', '# Existing files are preserved unless -ForceServiceEnvironments is passed.')
    [System.IO.File]::WriteAllText($targetEnvironment, ((@($header) + $contentLines) -join "`n") + "`n", $utf8NoBom)
    $createdCount++
}
Write-Output "Service environment files: $createdCount created, $skippedCount preserved."
return 0
