[CmdletBinding()]
param(
    [string[]]$Repository,
    [string]$Destination,
    [string]$Branch
)

. (Join-Path $PSScriptRoot 'repository-catalog.ps1')

$infrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
if (-not $Destination) {
    $Destination = Split-Path -Parent $infrastructureRoot
}
$destinationRoot = [System.IO.Path]::GetFullPath($Destination)

if ($Repository) {
    $selectedRepositories = @($NovaRepositoryCatalog | Where-Object {
        ($Repository -contains $_.Name) -or ($Repository -contains $_.Directory)
    })
    if ($selectedRepositories.Count -ne $Repository.Count) {
        $knownNames = @($NovaRepositoryCatalog | ForEach-Object { $_.Name; $_.Directory })
        $unknown = @($Repository | Where-Object { $knownNames -notcontains $_ })
        Write-Error "Unknown repository selector(s): $($unknown -join ', ')"
        return 1
    }
}
else {
    $selectedRepositories = $NovaRepositoryCatalog
}

if (-not (Test-Path -LiteralPath $destinationRoot)) {
    New-Item -ItemType Directory -Path $destinationRoot -Force | Out-Null
}

$results = @()
foreach ($item in $selectedRepositories) {
    $target = Join-Path $destinationRoot $item.Directory
    if (Test-Path -LiteralPath $target) {
        $isRepository = git -C $target rev-parse --is-inside-work-tree 2>$null
        if ($LASTEXITCODE -eq 0 -and $isRepository -eq 'true') {
            $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Skipped'; Detail = 'Already cloned; local state preserved' }
        }
        else {
            $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Failed'; Detail = "Destination exists and is not a Git repository: $target" }
        }
        continue
    }

    $gitArguments = @('clone')
    $cloneBranch = if ($Branch) { $Branch } elseif ($item.Branch) { $item.Branch } else { $null }
    if ($cloneBranch) {
        $gitArguments += @('--branch', $cloneBranch)
    }
    $gitArguments += @($item.Url, $target)
    & git @gitArguments
    if ($LASTEXITCODE -eq 0) {
        $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Cloned'; Detail = $target }
    }
    else {
        $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Failed'; Detail = 'Git clone failed; verify repository access and authentication' }
    }
}

$results | Format-Table -AutoSize
$failed = @($results | Where-Object Status -eq 'Failed').Count
Write-Output "Clone summary: $(@($results | Where-Object Status -eq 'Cloned').Count) cloned, $(@($results | Where-Object Status -eq 'Skipped').Count) skipped, $failed failed."
if ($failed) { return 1 }
return 0
