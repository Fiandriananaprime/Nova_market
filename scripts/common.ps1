function Get-NovaInfrastructureRoot {
    return (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
}

function Get-NovaEnvironmentValues([string]$EnvironmentPath) {
    $values = @{}
    if (Test-Path -LiteralPath $EnvironmentPath) {
        foreach ($line in Get-Content -LiteralPath $EnvironmentPath) {
            if ($line -match '^\s*([A-Za-z_][A-Za-z0-9_]*)=(.*)$') {
                $values[$Matches[1]] = $Matches[2].Trim()
            }
        }
    }
    return $values
}

function Test-DockerAvailable {
    $docker = Get-Command docker -ErrorAction SilentlyContinue
    if (-not $docker) {
        Write-Error 'Docker CLI is not installed or not on PATH.'
        return $false
    }
    & docker info *> $null
    if ($LASTEXITCODE -ne 0) {
        Write-Error 'Docker daemon is not reachable. Start Docker Desktop / the Docker engine, then retry.'
        return $false
    }
    return $true
}

function Invoke-NovaCompose {
    param(
        [Parameter(Mandatory = $true)][string[]]$ComposeArguments,
        [string]$EnvironmentPath,
        [switch]$Dev,
        [switch]$Test,
        [string]$InfrastructureRoot
    )
    if (-not $InfrastructureRoot) { $InfrastructureRoot = Get-NovaInfrastructureRoot }
    $argsList = @()
    if ($Test) {
        $argsList += @('-f', (Join-Path $InfrastructureRoot 'docker-compose.test.yml'))
    }
    else {
        if (-not $EnvironmentPath) { $EnvironmentPath = Join-Path $InfrastructureRoot '.env' }
        if (-not (Test-Path -LiteralPath $EnvironmentPath)) {
            $EnvironmentPath = Join-Path $InfrastructureRoot '.env.example'
        }
        $argsList += @('--env-file', $EnvironmentPath, '-f', (Join-Path $InfrastructureRoot 'docker-compose.yml'))
        if ($Dev) {
            $argsList += @('-f', (Join-Path $InfrastructureRoot 'docker-compose.dev.yml'))
        }
    }
    & docker compose @argsList @ComposeArguments | Out-Host
    return $LASTEXITCODE
}
