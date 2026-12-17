[CmdletBinding()]
param(
    [string[]]$Service,
    [switch]$Follow,
    [int]$Tail = 200,
    [string]$EnvironmentPath
)

. (Join-Path $PSScriptRoot '..\common.ps1')
$root = Get-NovaInfrastructureRoot
if (-not $EnvironmentPath) { $EnvironmentPath = Join-Path $root '.env' }
if (-not (Test-DockerAvailable)) { return 1 }
$composeArgs = @('logs', "--tail=$Tail")
if ($Follow) { $composeArgs += '--follow' }
if ($Service) { $composeArgs += $Service }
return (Invoke-NovaCompose -ComposeArguments $composeArgs -EnvironmentPath $EnvironmentPath)
