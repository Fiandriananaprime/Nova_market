[CmdletBinding()]
param([string[]]$Repository, [string]$Destination, [switch]$KeepTestInfrastructure, [switch]$SkipTestInfrastructure)

$arguments = @{ TestKind = 'integration' }
if ($Repository) { $arguments.Repository = $Repository }
if ($Destination) { $arguments.Destination = $Destination }
if ($KeepTestInfrastructure) { $arguments.KeepTestInfrastructure = $true }
if ($SkipTestInfrastructure) { $arguments.SkipTestInfrastructure = $true }
$output = & (Join-Path $PSScriptRoot 'invoke-repository-tests.ps1') @arguments
$output | Out-Host
if ($output -contains 1) { return 1 }
return 0
