[CmdletBinding()]
param()

. (Join-Path $PSScriptRoot '..\common.ps1')
if (-not (Test-DockerAvailable)) { return 1 }
Write-Output 'Starting isolated test infrastructure (PostgreSQL, RabbitMQ, Redis, Mailpit)...'
$exitCode = Invoke-NovaCompose -Test -ComposeArguments @('up', '-d', '--wait')
if ($exitCode -ne 0) {
    Write-Warning "Test infrastructure failed to start (exit $exitCode)."
    return 1
}
Write-Output 'Test infrastructure is ready (project novamarket-test).'
return 0
