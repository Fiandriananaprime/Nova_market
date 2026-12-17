[CmdletBinding()]
param(
    [switch]$Images,
    [switch]$Volumes,
    [string]$InfrastructureRoot = ''
)

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

. (Join-Path $InfrastructureRoot 'scripts\common.ps1')
if (-not (Test-DockerAvailable)) { return 1 }
$environmentPath = Join-Path $InfrastructureRoot '.env'
if (-not (Test-Path -LiteralPath $environmentPath)) { $environmentPath = Join-Path $InfrastructureRoot '.env.example' }

Write-Output 'This will stop and remove NovaMarket development containers and the Compose network.'
if ($Images) { Write-Output 'Images built with a local tag for this Compose project will also be removed.' }
if ($Volumes) { Write-Output 'Named volumes will be DELETED (local databases, RabbitMQ and Redis data).' }
$answer = Read-Host 'Type CLEAN to continue'
if ($answer -ne 'CLEAN') {
    Write-Output 'Cleanup cancelled. Nothing was removed.'
    return 0
}

$composeArgs = @('down', '--remove-orphans')
if ($Images) { $composeArgs += '--rmi', 'local' }
if ($Volumes) { $composeArgs += '--volumes' }
$exitCode = Invoke-NovaCompose -ComposeArguments $composeArgs -EnvironmentPath $environmentPath
if ($exitCode -eq 0) { Write-Output 'Cleanup completed.' }
return $exitCode
