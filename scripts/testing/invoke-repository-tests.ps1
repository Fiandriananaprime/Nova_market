[CmdletBinding()]
param(
    [ValidateSet('unit', 'integration', 'e2e')]
    [string]$TestKind = 'unit',
    [ValidateSet('all', 'backend', 'frontend')]
    [string]$Group = 'all',
    [string[]]$Repository,
    [string]$Destination,
    [switch]$KeepTestInfrastructure,
    [switch]$SkipTestInfrastructure
)

. (Join-Path $PSScriptRoot '..\repositories\repository-catalog.ps1')

$infrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
if (-not $Destination) {
    $Destination = Split-Path -Parent $infrastructureRoot
}
$destinationRoot = [System.IO.Path]::GetFullPath($Destination)

$selectedRepositories = @($NovaRepositoryCatalog)
if ($Group -ne 'all') {
    $selectedRepositories = @($selectedRepositories | Where-Object Group -eq $Group)
}
if ($Repository) {
    $selectedRepositories = @($selectedRepositories | Where-Object {
        ($Repository -contains $_.Name) -or ($Repository -contains $_.Directory)
    })
    if (-not $selectedRepositories) {
        Write-Error 'No catalog repositories matched the requested selection.'
        return 1
    }
}

$testScriptNames = switch ($TestKind) {
    'unit' { @('test:run', 'test') }
    'integration' { @('test:integration', 'integration') }
    'e2e' { @('test:e2e', 'e2e') }
}

$infrastructureStarted = $false
if ($TestKind -ne 'unit' -and -not $SkipTestInfrastructure) {
    $startOutput = & (Join-Path $PSScriptRoot 'start-test-infrastructure.ps1')
    $startOutput | Out-Host
    if ($startOutput -contains 1) {
        Write-Warning 'Test infrastructure is unavailable; repositories with explicit integration/e2e commands may fail.'
    }
    else {
        $infrastructureStarted = $true
        $env:TEST_POSTGRES_HOST = 'localhost'
        $env:TEST_POSTGRES_PORT = '55432'
        $env:TEST_POSTGRES_USER = 'nova_test'
        $env:TEST_POSTGRES_PASSWORD = 'nova_test_password'
        $env:TEST_DATABASE_URL = 'postgresql://nova_test:nova_test_password@localhost:55432/nova_auth_service'
        $env:TEST_RABBITMQ_HOST = 'localhost'
        $env:TEST_RABBITMQ_PORT = '55672'
        $env:TEST_RABBITMQ_USER = 'nova_test'
        $env:TEST_RABBITMQ_PASSWORD = 'nova_test_password'
        $env:TEST_RABBITMQ_URL = 'amqp://nova_test:nova_test_password@localhost:55672'
        $env:TEST_REDIS_URL = 'redis://localhost:56379'
        $env:TEST_SMTP_HOST = 'localhost'
        $env:TEST_SMTP_PORT = '51025'
    }
}

$results = @()
$reportDirectory = Join-Path $infrastructureRoot 'reports'
$logDirectory = Join-Path $reportDirectory 'logs'
New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null

try {
    foreach ($item in $selectedRepositories) {
        $repositoryPath = Join-Path $destinationRoot $item.Directory
        if (-not (Test-Path -LiteralPath $repositoryPath)) {
            $results += [pscustomobject]@{ Repository = $item.Name; Group = $item.Group; Kind = $TestKind; Status = 'Skipped'; ExitCode = ''; Detail = 'Repository is not cloned'; Log = '' }
            continue
        }

        $command = $null
        $arguments = @()
        $packagePath = Join-Path $repositoryPath 'package.json'
        $pomPath = Join-Path $repositoryPath 'pom.xml'
        $pythonProjectPath = Join-Path $repositoryPath 'pyproject.toml'

        if (Test-Path -LiteralPath $packagePath) {
            $package = Get-Content -LiteralPath $packagePath -Raw | ConvertFrom-Json
            $scriptName = $testScriptNames | Where-Object { $package.scripts.PSObject.Properties.Name -contains $_ } | Select-Object -First 1
            if (-not $scriptName) {
                $results += [pscustomobject]@{ Repository = $item.Name; Group = $item.Group; Kind = $TestKind; Status = 'Unsupported'; ExitCode = ''; Detail = "No explicit $TestKind test script"; Log = '' }
                continue
            }
            if ($package.scripts.$scriptName -match 'no test specified') {
                $results += [pscustomobject]@{ Repository = $item.Name; Group = $item.Group; Kind = $TestKind; Status = 'Unsupported'; ExitCode = ''; Detail = 'Package manifest declares no tests'; Log = '' }
                continue
            }
            $manager = 'npm'
            if (Test-Path (Join-Path $repositoryPath 'package-lock.json')) { $manager = 'npm' }
            elseif (Test-Path (Join-Path $repositoryPath 'pnpm-lock.yaml')) { $manager = 'pnpm' }
            elseif (Test-Path (Join-Path $repositoryPath 'yarn.lock')) { $manager = 'yarn' }
            $command = $manager
            $arguments = @('run', $scriptName)
        }
        elseif ((Test-Path -LiteralPath $pomPath) -and $TestKind -eq 'unit') {
            if (Test-Path (Join-Path $repositoryPath 'mvnw.cmd')) {
                $command = Join-Path $repositoryPath 'mvnw.cmd'
            }
            elseif (Test-Path (Join-Path $repositoryPath 'mvnw')) {
                $command = 'bash'
                $arguments = @((Join-Path $repositoryPath 'mvnw'))
            }
            else {
                $command = 'mvn'
            }
            if ($command -ne 'bash') { $arguments = @('-B', 'test') }
            else { $arguments += @('-B', 'test') }
        }
        elseif ((Test-Path -LiteralPath $pythonProjectPath) -and ($TestKind -eq 'unit')) {
            $testDirectory = Join-Path $repositoryPath 'tests'
            if (-not (Test-Path -LiteralPath $testDirectory)) {
                $results += [pscustomobject]@{ Repository = $item.Name; Group = $item.Group; Kind = $TestKind; Status = 'Unsupported'; ExitCode = ''; Detail = 'No tests directory or declared test command'; Log = '' }
                continue
            }
            $command = 'python'
            $arguments = @('-m', 'pytest')
        }
        elseif ((Test-Path -LiteralPath $pomPath) -and $TestKind -ne 'unit') {
            $results += [pscustomobject]@{ Repository = $item.Name; Group = $item.Group; Kind = $TestKind; Status = 'Unsupported'; ExitCode = ''; Detail = "Maven repository has no declared $TestKind command"; Log = '' }
            continue
        }
        else {
            $results += [pscustomobject]@{ Repository = $item.Name; Group = $item.Group; Kind = $TestKind; Status = 'Unsupported'; ExitCode = ''; Detail = 'No supported manifest or test command'; Log = '' }
            continue
        }

        if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
            $results += [pscustomobject]@{ Repository = $item.Name; Group = $item.Group; Kind = $TestKind; Status = 'Failed'; ExitCode = 127; Detail = "Required command is unavailable: $command"; Log = '' }
            continue
        }

        Push-Location $repositoryPath
        $logPath = Join-Path $logDirectory "$($item.Directory)-$TestKind.log"
        & $command @arguments 2>&1 | Tee-Object -FilePath $logPath | Out-Host
        $exitCode = $LASTEXITCODE
        Pop-Location
        if ($exitCode -eq 0) {
            $results += [pscustomobject]@{ Repository = $item.Name; Group = $item.Group; Kind = $TestKind; Status = 'Passed'; ExitCode = $exitCode; Detail = "$command $($arguments -join ' ')"; Log = $logPath }
        }
        else {
            $results += [pscustomobject]@{ Repository = $item.Name; Group = $item.Group; Kind = $TestKind; Status = 'Failed'; ExitCode = $exitCode; Detail = "$command $($arguments -join ' ')"; Log = $logPath }
        }
    }
}
finally {
    if ($infrastructureStarted -and -not $KeepTestInfrastructure) {
        & (Join-Path $PSScriptRoot 'stop-test-infrastructure.ps1') | Out-Host
    }
    elseif ($infrastructureStarted -and $KeepTestInfrastructure) {
        Write-Output 'Test infrastructure kept running (novamarket-test). Stop it with scripts/testing/stop-test-infrastructure.ps1.'
    }
}

$reportPath = Join-Path $reportDirectory 'test-report.csv'
$results | Export-Csv -LiteralPath $reportPath -NoTypeInformation -Encoding UTF8
$markdownPath = Join-Path $reportDirectory 'test-report.md'
$markdown = @("# NovaMarket test report - $TestKind", '', "Generated: $(Get-Date -Format o)", '', '| Repository | Group | Kind | Status | Exit | Detail |', '|---|---|---|---|---|---|')
foreach ($result in $results) {
    $detail = ($result.Detail -replace '\|', '/')
    $markdown += "| $($result.Repository) | $($result.Group) | $($result.Kind) | $($result.Status) | $($result.ExitCode) | $detail |"
}
$markdown | Set-Content -LiteralPath $markdownPath -Encoding UTF8
$results | Format-Table -AutoSize
Write-Output "Test report: $reportPath"
Write-Output "Test report (Markdown): $markdownPath"
Write-Output "Summary: $(@($results | Where-Object Status -eq 'Passed').Count) passed, $(@($results | Where-Object Status -eq 'Failed').Count) failed, $(@($results | Where-Object Status -eq 'Skipped').Count) skipped, $(@($results | Where-Object Status -eq 'Unsupported').Count) unsupported."

if (@($results | Where-Object Status -eq 'Failed').Count -gt 0) { return 1 }
return 0
