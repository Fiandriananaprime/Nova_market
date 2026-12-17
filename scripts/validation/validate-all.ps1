[CmdletBinding()]
param([string]$InfrastructureRoot = '')

if (-not $InfrastructureRoot) { $InfrastructureRoot = (Resolve-Path (Join-Path $PSScriptRoot '..\..')).Path }

$checks = [ordered]@{}
$envPath = Join-Path $InfrastructureRoot '.env'
if (Test-Path -LiteralPath $envPath) {
    $output = & (Join-Path $InfrastructureRoot 'scripts\environment\validate-environment.ps1') -EnvironmentPath $envPath
    $output | Out-Host
    $checks['environment'] = if ($output -contains 1) { 'FAILED' } else { 'PASSED' }
}
else {
    Write-Output 'Environment validation: SKIPPED (no local .env; .env.example can be validated separately)'
    $checks['environment'] = 'SKIPPED'
}
$output = & (Join-Path $InfrastructureRoot 'scripts\validation\validate-compose.ps1')
$output | Out-Host
$checks['compose'] = if ($output -contains 1) { 'FAILED' } else { 'PASSED' }
$output = & (Join-Path $InfrastructureRoot 'scripts\validation\validate-specs.ps1')
$output | Out-Host
$checks['specifications'] = if ($output -contains 1) { 'FAILED' } else { 'PASSED' }
$output = & (Join-Path $InfrastructureRoot 'scripts\validation\validate-dockerfiles.ps1')
$output | Out-Host
$checks['dockerfiles'] = if ($output -contains 1) { 'FAILED' } else { 'PASSED' }
$output = & (Join-Path $InfrastructureRoot 'scripts\validation\check-ports.ps1')
$output | Out-Host
$checks['ports'] = if ($output -contains 1) { 'FAILED' } else { 'PASSED' }
Write-Output '=== Validation summary ==='
$checks.GetEnumerator() | ForEach-Object { Write-Output "$($_.Key): $($_.Value)" }
if (@($checks.Values | Where-Object { $_ -eq 'FAILED' }).Count -gt 0) { return 1 }
return 0
