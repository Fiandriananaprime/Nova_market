[CmdletBinding()]
param()

. (Join-Path $PSScriptRoot '..\common.ps1')
if (-not (Get-Command docker -ErrorAction SilentlyContinue)) { return 0 }
& docker info *> $null
if ($LASTEXITCODE -ne 0) { return 0 }
$exitCode = Invoke-NovaCompose -Test -ComposeArguments @('down', '--remove-orphans')
if ($exitCode -eq 0) { Write-Output 'Test infrastructure stopped.' }
return $exitCode
