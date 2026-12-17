[CmdletBinding()]
param(
    [switch]$Volumes,
    [string]$EnvironmentPath,
    [string]$Service
)

. (Join-Path $PSScriptRoot '..\common.ps1')
$root = Get-NovaInfrastructureRoot
if (-not $EnvironmentPath) { $EnvironmentPath = Join-Path $root '.env' }
if ($Volumes) {
    Write-Output 'WARNING: -Volumes deletes named PostgreSQL, TimescaleDB, RabbitMQ and Redis volumes for this project.'
    $answer = Read-Host 'Type DELETE to confirm volume deletion'
    if ($answer -ne 'DELETE') {
        Write-Output 'Volume deletion cancelled. Running a normal stop instead.'
        $Volumes = $false
    }
}
if (-not (Test-DockerAvailable)) { return 1 }
if ($Service) {
    $exitCode = Invoke-NovaCompose -ComposeArguments @('rm', '-s', '-f', $Service) -EnvironmentPath $EnvironmentPath
    return $exitCode
}
$composeArgs = @('down', '--remove-orphans')
if ($Volumes) { $composeArgs += '--volumes' }
$exitCode = Invoke-NovaCompose -ComposeArguments $composeArgs -EnvironmentPath $EnvironmentPath
Write-Output "Stack stop finished with exit code $exitCode. Named volumes are retained unless -Volumes was confirmed."
return $exitCode
