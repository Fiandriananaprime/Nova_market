[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)][string]$BackupDirectory,
    [string[]]$Database,
    [string]$InfrastructureRoot = ''
)

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

. (Join-Path $InfrastructureRoot 'scripts\common.ps1')
if (-not (Test-DockerAvailable)) { return 1 }
$environmentPath = Join-Path $InfrastructureRoot '.env'
if (-not (Test-Path -LiteralPath $environmentPath)) {
    Write-Error 'Missing .env. Run scripts/environment/initialize-local-environment.ps1 first.'
    return 1
}
if (-not (Test-Path -LiteralPath $BackupDirectory)) {
    Write-Error "Backup directory not found: $BackupDirectory"
    return 1
}
$values = Get-NovaEnvironmentValues $environmentPath
$pgUser = $values['POSTGRES_USER']
if (-not $pgUser) { $pgUser = 'nova' }
$dumpFiles = @(Get-ChildItem -LiteralPath $BackupDirectory -Filter '*.dump' -File)
if ($Database) {
    $dumpFiles = @($dumpFiles | Where-Object { $Database -contains ($_.BaseName) })
}
if (-not $dumpFiles) {
    Write-Error 'No matching .dump files found in the backup directory.'
    return 1
}

Write-Output 'WARNING: restore uses pg_restore --clean --if-exists and will OVERWRITE tables/data in these databases:'
$dumpFiles | ForEach-Object { Write-Output "  - $($_.BaseName) from $($_.FullName)" }
$answer = Read-Host 'Type RESTORE to continue'
if ($answer -ne 'RESTORE') {
    Write-Output 'Restore cancelled. No database was changed.'
    return 0
}

$failures = 0
foreach ($dump in $dumpFiles) {
    $databaseName = $dump.BaseName
    $remoteFile = "/tmp/restore-$databaseName.dump"
    & docker cp $dump.FullName "nova-postgres`:$remoteFile"
    if ($LASTEXITCODE -ne 0) { $failures++; continue }
    & docker compose --env-file $environmentPath -f (Join-Path InfrastructureRoot 'docker-compose.yml') exec -T postgres pg_restore -U $pgUser -d $databaseName --clean --if-exists --no-owner $remoteFile
    if ($LASTEXITCODE -ne 0) {
        Write-Warning "pg_restore reported errors for $databaseName."
        $failures++
    }
    else { Write-Output "Restored $databaseName" }
    & docker compose --env-file $environmentPath -f (Join-Path InfrastructureRoot 'docker-compose.yml') exec -T postgres rm -f $remoteFile | Out-Null
}
if ($failures -gt 0) { return 1 }
return 0
