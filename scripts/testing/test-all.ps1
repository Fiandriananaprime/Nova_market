[CmdletBinding()]
param([string[]]$Repository, [string]$Destination, [switch]$SkipTestInfrastructure)

$arguments = @{ TestKind = 'unit' }
if ($Repository) { $arguments.Repository = $Repository }
if ($Destination) { $arguments.Destination = $Destination }
if ($SkipTestInfrastructure) { $arguments.SkipTestInfrastructure = $true }
$output = & (Join-Path $PSScriptRoot 'invoke-repository-tests.ps1') @arguments
$output | Out-Host
if ($output -contains 1) { return 1 }
return 0
