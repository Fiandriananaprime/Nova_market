[CmdletBinding()]
param([string]$EnvironmentPath)

. (Join-Path $PSScriptRoot '..\common.ps1')
$root = Get-NovaInfrastructureRoot
if (-not $EnvironmentPath) {
    $EnvironmentPath = Join-Path $root '.env'
    if (-not (Test-Path -LiteralPath $EnvironmentPath)) { $EnvironmentPath = Join-Path $root '.env.example' }
}
$failed = 0
$checks = @(
    @{ Name = 'base'; Files = @('-f', (Join-Path $root 'docker-compose.yml')); Env = $EnvironmentPath },
    @{ Name = 'base+dev'; Files = @('-f', (Join-Path $root 'docker-compose.yml'), '-f', (Join-Path $root 'docker-compose.dev.yml')); Env = $EnvironmentPath },
    @{ Name = 'test'; Files = @('-f', (Join-Path $root 'docker-compose.test.yml')); Env = $null }
)
foreach ($check in $checks) {
    $arguments = @('compose')
    if ($check.Env) { $arguments += @('--env-file', $check.Env) }
    $arguments += $check.Files
    $arguments += @('config', '--quiet')
    $output = & docker @arguments 2>&1
    if ($LASTEXITCODE -eq 0) {
        Write-Output "Compose [$($check.Name)]: valid"
    }
    else {
        $failed++
        Write-Output "Compose [$($check.Name)]: INVALID"
        $output | ForEach-Object { Write-Output "  $_" }
    }
}
if ($failed -gt 0) { return 1 }
return 0
