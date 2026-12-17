[CmdletBinding()]
param([string]$InfrastructureRoot = '')

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

$scriptPath = Join-Path $InfrastructureRoot 'scripts\validation\validate_specs.py'
$python = Get-Command python -ErrorAction SilentlyContinue
if (-not $python) { $python = Get-Command python3 -ErrorAction SilentlyContinue }
if (-not $python) {
    Write-Error 'Python 3 is required to validate YAML specifications.'
    return 1
}
& $python.Source $scriptPath
return $LASTEXITCODE
