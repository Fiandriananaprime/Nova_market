[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$Service,
    [switch]$Dev,
    [switch]$NoBuild,
    [string]$EnvironmentPath
)

. (Join-Path $PSScriptRoot '..\common.ps1')
$root = Get-NovaInfrastructureRoot
if (-not $EnvironmentPath) { $EnvironmentPath = Join-Path $root '.env' }
if (-not (Test-DockerAvailable)) { return 1 }
$composeArgs = @('up', '-d', '--force-recreate')
if (-not $NoBuild) { $composeArgs += '--build' }
$composeArgs += $Service
$exitCode = Invoke-NovaCompose -ComposeArguments $composeArgs -EnvironmentPath $EnvironmentPath -Dev:$Dev
if ($exitCode -ne 0) { Write-Error "Failed to restart $Service (exit $exitCode)." }
return $exitCode
