[CmdletBinding()]
param([string]$EnvironmentPath)

. (Join-Path $PSScriptRoot '..\common.ps1')
$root = Get-NovaInfrastructureRoot
if (-not $EnvironmentPath) { $EnvironmentPath = Join-Path $root '.env' }
if (-not (Test-DockerAvailable)) { return 1 }
return (Invoke-NovaCompose -ComposeArguments @('ps', '-a') -EnvironmentPath $EnvironmentPath)
