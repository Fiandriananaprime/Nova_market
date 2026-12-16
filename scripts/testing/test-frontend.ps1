[CmdletBinding()]
param([string[]]$Repository, [string]$Destination)

$arguments = @{ TestKind = 'unit'; Group = 'frontend' }
if ($Repository) { $arguments.Repository = $Repository }
if ($Destination) { $arguments.Destination = $Destination }
& (Join-Path $PSScriptRoot 'invoke-repository-tests.ps1') @arguments
