[CmdletBinding()]
param(
    [string]$Destination,
    [string]$InfrastructureRoot = ''
)

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

. (Join-Path $InfrastructureRoot 'scripts\common.ps1')
. (Join-Path $InfrastructureRoot 'scripts\repositories\repository-catalog.ps1')
if (-not $Destination) { $Destination = Split-Path -Parent $InfrastructureRoot }
$destinationRoot = [System.IO.Path]::GetFullPath($Destination)

Write-Output '=== NovaMarket ecosystem status ==='
Write-Output "Infrastructure: $InfrastructureRoot"
Write-Output "Repositories root: $destinationRoot"
$dockerOk = $false
if (Get-Command docker -ErrorAction SilentlyContinue) {
    & docker info *> $null
    $dockerOk = ($LASTEXITCODE -eq 0)
    Write-Output "Docker daemon: $(if ($dockerOk) { 'reachable' } else { 'NOT reachable (image builds/startup blocked)' })"
}
else { Write-Output 'Docker daemon: Docker CLI not found' }

$rows = @()
foreach ($item in $NovaRepositoryCatalog) {
    $path = Join-Path $destinationRoot $item.Directory
    if (-not (Test-Path -LiteralPath $path)) {
        $rows += [pscustomobject]@{ Repository = $item.Name; Present = 'no'; Branch = ''; Dirty = '' }
        continue
    }
    $branch = ''
    $dirty = 'no'
    & git -C $path rev-parse --is-inside-work-tree *> $null
    if ($LASTEXITCODE -eq 0) {
        $branch = (& git -C $path branch --show-current 2>$null | Out-String).Trim()
        $status = & git -C $path status --porcelain 2>$null
        if ($status) { $dirty = 'yes' }
    }
    $rows += [pscustomobject]@{ Repository = $item.Name; Present = 'yes'; Branch = $branch; Dirty = $dirty }
}
$rows | Format-Table -AutoSize
$missing = @($rows | Where-Object Present -eq 'no').Count
$dirty = @($rows | Where-Object Dirty -eq 'yes').Count
Write-Output "Repositories: $($rows.Count) catalogued, $missing missing, $dirty with uncommitted changes."

$environmentPath = Join-Path $InfrastructureRoot '.env'
if (Test-Path -LiteralPath $environmentPath) {
    & (Join-Path $InfrastructureRoot 'scripts\environment\validate-environment.ps1') -EnvironmentPath $environmentPath | Out-Host
    Write-Output "Environment validation exit: $LASTEXITCODE"
}
else { Write-Output 'Local .env: not generated yet' }

$envForCompose = if (Test-Path -LiteralPath $environmentPath) { $environmentPath } else { Join-Path $InfrastructureRoot '.env.example' }
& docker compose --env-file $envForCompose -f (Join-Path $InfrastructureRoot 'docker-compose.yml') config --quiet
Write-Output "Base Compose config check exit: $LASTEXITCODE"
& docker compose --env-file $envForCompose -f (Join-Path $InfrastructureRoot 'docker-compose.yml') -f (Join-Path $InfrastructureRoot 'docker-compose.dev.yml') config --quiet
Write-Output "Dev Compose config check exit: $LASTEXITCODE"
& docker compose -f (Join-Path $InfrastructureRoot 'docker-compose.test.yml') config --quiet
Write-Output "Test Compose config check exit: $LASTEXITCODE"
