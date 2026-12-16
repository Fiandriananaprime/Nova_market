[CmdletBinding()]
param(
    [string[]]$Repository,
    [string]$Destination,
    [string]$Branch,
    [switch]$ForceEnvironment,
    [switch]$UpdateMissingEnvironment
)

$cloneScript = Join-Path $PSScriptRoot '..\repositories\clone-all.ps1'
$environmentScript = Join-Path $PSScriptRoot '..\environment\initialize-local-environment.ps1'
$cloneArguments = @{}
if ($Repository) { $cloneArguments.Repository = $Repository }
if ($Destination) { $cloneArguments.Destination = $Destination }
if ($Branch) { $cloneArguments.Branch = $Branch }

$cloneResult = & $cloneScript @cloneArguments
if ($cloneResult -contains 1) {
    Write-Error 'Repository setup did not complete; review clone failures above.'
    return 1
}

$environmentArguments = @{}
if ($ForceEnvironment) { $environmentArguments.Force = $true }
if ($UpdateMissingEnvironment) { $environmentArguments.UpdateMissing = $true }
$environmentResult = & $environmentScript @environmentArguments
if ($environmentResult -contains 1) {
    Write-Error 'Environment setup did not complete.'
    return 1
}

Write-Output 'Setup finished. Review docs/config/local-development.md before starting services.'
return 0
