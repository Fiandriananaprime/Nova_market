[CmdletBinding()]
param(
    [ValidateSet('unit', 'integration', 'e2e')]
    [string]$TestKind = 'unit',
    [ValidateSet('all', 'backend', 'frontend')]
    [string]$Group = 'all',
    [string[]]$Repository,
    [string]$Destination
)

. (Join-Path $PSScriptRoot '..\repositories\repository-catalog.ps1')

$infrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path
if (-not $Destination) {
    $Destination = Split-Path -Parent $infrastructureRoot
}
$destinationRoot = [System.IO.Path]::GetFullPath($Destination)

$selectedRepositories = @($NovaRepositoryCatalog)
if ($Group -ne 'all') {
    $selectedRepositories = @($selectedRepositories | Where-Object Group -eq $Group)
}
if ($Repository) {
    $selectedRepositories = @($selectedRepositories | Where-Object {
        ($Repository -contains $_.Name) -or ($Repository -contains $_.Directory)
    })
    if (-not $selectedRepositories) {
        Write-Error 'No catalog repositories matched the requested selection.'
        return 1
    }
}

$testScriptNames = switch ($TestKind) {
    'unit' { @('test:run', 'test') }
    'integration' { @('test:integration', 'integration') }
    'e2e' { @('test:e2e', 'e2e') }
}
$results = @()
$reportDirectory = Join-Path $infrastructureRoot 'reports'
$logDirectory = Join-Path $reportDirectory 'logs'
New-Item -ItemType Directory -Path $logDirectory -Force | Out-Null

foreach ($item in $selectedRepositories) {
    $repositoryPath = Join-Path $destinationRoot $item.Directory
    if (-not (Test-Path -LiteralPath $repositoryPath)) {
        $results += [pscustomobject]@{ Repository = $item.Name; Kind = $TestKind; Status = 'Skipped'; ExitCode = ''; Detail = 'Repository is not cloned' }
        continue
    }

    $command = $null
    $arguments = @()
    $manager = $null
    $packagePath = Join-Path $repositoryPath 'package.json'
    $pomPath = Join-Path $repositoryPath 'pom.xml'
    $pythonProjectPath = Join-Path $repositoryPath 'pyproject.toml'

    if (Test-Path -LiteralPath $packagePath) {
        $package = Get-Content -LiteralPath $packagePath -Raw | ConvertFrom-Json
        $scriptName = $testScriptNames | Where-Object { $package.scripts.PSObject.Properties.Name -contains $_ } | Select-Object -First 1
        if (-not $scriptName) {
            $results += [pscustomobject]@{ Repository = $item.Name; Kind = $TestKind; Status = 'Unsupported'; ExitCode = ''; Detail = "No explicit $TestKind test script" }
            continue
        }
        if ($package.scripts.$scriptName -match 'no test specified') {
            $results += [pscustomobject]@{ Repository = $item.Name; Kind = $TestKind; Status = 'Unsupported'; ExitCode = ''; Detail = 'Package manifest declares no tests' }
            continue
        }

        if (Test-Path (Join-Path $repositoryPath 'pnpm-lock.yaml')) { $manager = 'pnpm' }
        elseif (Test-Path (Join-Path $repositoryPath 'yarn.lock')) { $manager = 'yarn' }
        else { $manager = 'npm' }
        $command = $manager
        $arguments = @('run', $scriptName)
    }
    elseif ((Test-Path -LiteralPath $pomPath) -and $TestKind -eq 'unit') {
        if (Test-Path (Join-Path $repositoryPath 'mvnw.cmd')) {
            $command = Join-Path $repositoryPath 'mvnw.cmd'
        }
        elseif (Test-Path (Join-Path $repositoryPath 'mvnw')) {
            $command = Join-Path $repositoryPath 'mvnw'
        }
        else {
            $command = 'mvn'
        }
        $arguments = @('-B', 'test')
    }
    elseif ((Test-Path -LiteralPath $pythonProjectPath) -and ($TestKind -eq 'unit')) {
        $testDirectory = Join-Path $repositoryPath 'tests'
        if (-not (Test-Path -LiteralPath $testDirectory)) {
            $results += [pscustomobject]@{ Repository = $item.Name; Kind = $TestKind; Status = 'Unsupported'; ExitCode = ''; Detail = 'No tests directory or declared test command' }
            continue
        }
        $command = 'python'
        $arguments = @('-m', 'pytest')
    }
    else {
        $results += [pscustomobject]@{ Repository = $item.Name; Kind = $TestKind; Status = 'Unsupported'; ExitCode = ''; Detail = 'No supported manifest or test command' }
        continue
    }

    if (-not (Get-Command $command -ErrorAction SilentlyContinue)) {
        $results += [pscustomobject]@{ Repository = $item.Name; Kind = $TestKind; Status = 'Failed'; ExitCode = 127; Detail = "Required command is unavailable: $command" }
        continue
    }

    Push-Location $repositoryPath
    $logPath = Join-Path $logDirectory "$($item.Directory)-$TestKind.log"
    & $command @arguments 2>&1 | Tee-Object -FilePath $logPath
    $exitCode = $LASTEXITCODE
    Pop-Location
    if ($exitCode -eq 0) {
        $results += [pscustomobject]@{ Repository = $item.Name; Kind = $TestKind; Status = 'Passed'; ExitCode = $exitCode; Detail = "$command $($arguments -join ' ')"; Log = $logPath }
    }
    else {
        $results += [pscustomobject]@{ Repository = $item.Name; Kind = $TestKind; Status = 'Failed'; ExitCode = $exitCode; Detail = "$command $($arguments -join ' ')"; Log = $logPath }
    }
}

foreach ($result in $results) {
    if (-not ($result.PSObject.Properties.Name -contains 'Log')) {
        Add-Member -InputObject $result -NotePropertyName Log -NotePropertyValue ''
    }
}
$reportPath = Join-Path $reportDirectory 'test-report.csv'
$results | Export-Csv -LiteralPath $reportPath -NoTypeInformation -Encoding UTF8
$results | Format-Table -AutoSize
Write-Output "Test report: $reportPath"
Write-Output "Summary: $(@($results | Where-Object Status -eq 'Passed').Count) passed, $(@($results | Where-Object Status -eq 'Failed').Count) failed, $(@($results | Where-Object Status -eq 'Skipped').Count) skipped, $(@($results | Where-Object Status -eq 'Unsupported').Count) unsupported."

if (@($results | Where-Object Status -eq 'Failed').Count -gt 0) { return 1 }
return 0
