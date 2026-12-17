[CmdletBinding()]
param(
    [string[]]$Service,
    [switch]$Dev,
    [switch]$NoBuild,
    [switch]$Pull,
    [string]$EnvironmentPath
)

. (Join-Path $PSScriptRoot '..\common.ps1')
$root = Get-NovaInfrastructureRoot
if (-not $EnvironmentPath) { $EnvironmentPath = Join-Path $root '.env' }
if (-not (Test-Path -LiteralPath $EnvironmentPath)) {
    Write-Output 'No local .env found; generating one from .env.example.'
    $initOutput = & (Join-Path $root 'scripts\environment\initialize-local-environment.ps1')
    $initOutput | Out-Host
    if ($initOutput -contains 1) { return 1 }
}
$validationOutput = & (Join-Path $root 'scripts\environment\validate-environment.ps1') -EnvironmentPath $EnvironmentPath
$validationOutput | Out-Host
if ($validationOutput -contains 1) {
    Write-Error 'Environment validation failed. Fix .env before starting the stack.'
    return 1
}
if (-not (Test-DockerAvailable)) { return 1 }

$composeArgs = @('up', '-d')
if ($Pull) { $composeArgs += '--pull', 'always' }
if (-not $NoBuild) { $composeArgs += '--build' }
if ($Service) { $composeArgs += $Service }
$exitCode = Invoke-NovaCompose -ComposeArguments $composeArgs -EnvironmentPath $EnvironmentPath -Dev:$Dev
if ($exitCode -ne 0) {
    Write-Error "docker compose up failed with exit code $exitCode."
    return $exitCode
}
Write-Output 'Stack started. Run scripts/development/status.ps1 and scripts/development/health.ps1 for details.'
return 0
