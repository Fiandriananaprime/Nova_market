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
        Write-Error "One or more repository selectors are not in the repository catalog."
        return 1
    }
}
else {
    $selectedRepositories = $NovaRepositoryCatalog
}

$results = @()
foreach ($item in $selectedRepositories) {
    $target = Join-Path $destinationRoot $item.Directory
    if (-not (Test-Path -LiteralPath $target)) {
        $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Failed'; Detail = 'Repository is missing; run clone-all.ps1 first' }
        continue
    }

    git -C $target rev-parse --is-inside-work-tree 2>$null | Out-Null
    if ($LASTEXITCODE -ne 0) {
        $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Failed'; Detail = 'Directory is not a Git repository' }
        continue
    }

    $changes = git -C $target status --porcelain
    if ($LASTEXITCODE -ne 0) {
        $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Failed'; Detail = 'Could not read Git status' }
        continue
    }
    if ($changes) {
        $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Skipped'; Detail = 'Working tree is dirty; local changes preserved' }
        continue
    }

    git -C $target fetch --prune origin
    if ($LASTEXITCODE -ne 0) {
        $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Failed'; Detail = 'Fetch failed; verify repository access and authentication' }
        continue
    }

    $targetBranch = $Branch
    if ($targetBranch) {
        $currentBranch = git -C $target branch --show-current
        if ($currentBranch -ne $targetBranch) {
            git -C $target switch $targetBranch 2>$null
            if ($LASTEXITCODE -ne 0) {
                git -C $target switch --track -c $targetBranch "origin/$targetBranch"
            }
            if ($LASTEXITCODE -ne 0) {
                $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Failed'; Detail = "Branch does not exist locally or on origin: $targetBranch" }
                continue
            }
        }
    }
    else {
        $upstream = git -C $target rev-parse --abbrev-ref --symbolic-full-name '@{u}' 2>$null
        if ($LASTEXITCODE -ne 0 -or -not $upstream) {
            $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Failed'; Detail = 'Current branch has no upstream; specify -Branch explicitly' }
            continue
        }
        $targetBranch = $upstream.Substring($upstream.IndexOf('/') + 1)
    }

    git -C $target pull --ff-only origin $targetBranch
    if ($LASTEXITCODE -eq 0) {
        $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Updated'; Detail = $targetBranch }
    }
    else {
        $results += [pscustomobject]@{ Repository = $item.Name; Status = 'Failed'; Detail = 'Fast-forward update failed; inspect the repository manually' }
    }
}

$results | Format-Table -AutoSize
$failed = @($results | Where-Object Status -eq 'Failed').Count
Write-Output "Update summary: $(@($results | Where-Object Status -eq 'Updated').Count) updated, $(@($results | Where-Object Status -eq 'Skipped').Count) skipped, $failed failed."
if ($failed) { return 1 }
return 0
