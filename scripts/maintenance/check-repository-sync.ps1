[CmdletBinding()]
param(
    [string]$Destination,
    [string]$InfrastructureRoot = ''
)

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

. (Join-Path $InfrastructureRoot 'scripts\repositories\repository-catalog.ps1')
if (-not $Destination) { $Destination = Split-Path -Parent $InfrastructureRoot }
$destinationRoot = [System.IO.Path]::GetFullPath($Destination)
$rows = @()
foreach ($item in $NovaRepositoryCatalog) {
    $path = Join-Path $destinationRoot $item.Directory
    if (-not (Test-Path -LiteralPath $path)) {
        $rows += [pscustomobject]@{ Repository = $item.Name; Status = 'Missing'; Branch = ''; Upstream = ''; LocalChanges = '' }
        continue
    }
    & git -C $path rev-parse --is-inside-work-tree *> $null
    if ($LASTEXITCODE -ne 0) {
        $rows += [pscustomobject]@{ Repository = $item.Name; Status = 'Not a Git repository'; Branch = ''; Upstream = ''; LocalChanges = '' }
        continue
    }
    $branch = (& git -C $path branch --show-current 2>$null | Out-String).Trim()
    $upstream = (& git -C $path rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null | Out-String).Trim()
    $changes = @(& git -C $path status --porcelain 2>$null)
    $status = if (-not $upstream) { 'No upstream' } else { 'Git present' }
    $rows += [pscustomobject]@{ Repository = $item.Name; Status = $status; Branch = $branch; Upstream = $upstream; LocalChanges = $changes.Count }
}
$rows | Format-Table -AutoSize
$missing = @($rows | Where-Object Status -eq 'Missing').Count
if ($missing -gt 0) { return 1 }
return 0
