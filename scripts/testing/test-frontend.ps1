[CmdletBinding()]
param([string[]]$Repository, [string]$Destination)

$arguments = @{ TestKind = 'unit'; Group = 'frontend' }
if ($Repository) { $arguments.Repository = $Repository }
if ($Destination) { $arguments.Destination = $Destination }
$output = & (Join-Path $PSScriptRoot 'invoke-repository-tests.ps1') @arguments
$output | Out-Host
if ($output -contains 1) { return 1 }
return 0
