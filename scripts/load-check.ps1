<#
.SYNOPSIS
    Loads the three mods on Factorio 2.1 through the shared load harness and creates a map.

.DESCRIPTION
    Exit 0 means every prototype validated, every on_init ran and a map was created. The harness
    runs no ticks and loads no sprites or sounds; its own header says what it cannot see.

    Before the game starts, the shared strict-list-check.ps1 stops the run if a strict-mode script
    under scripts/ reads .Count off a command result not wrapped in @(), or .Id or .Name off any
    command result. Then the shared help-check.ps1, which stops it if PowerShell cannot read a
    script's comment-based help under scripts/, if a #Requires line straight after a help block's
    closing line is read as help text, or if a script there does not parse. Then
    tests/harness-lib.ps1, which stops it if three of the shared library's functions,
    New-LoadHarness, Write-HarnessModList and Remove-LoadHarness, do not build, list and remove a
    harness for the three mods.

    After the load, tests/missing-assets.ps1 starts the game again in the same harness for a data
    dump, and fails if a .png or .ogg the prototypes name is not on disk, by the shared
    Find-MissingAssets, before any -Check given here. Then the shared locale-check.ps1 runs once
    with -Prefix TN- and once with -Prefix detonation-, the detonation recipes and items (#224).
    Each run, in a harness of its own, starts the game twice for two dumps and fails if a prototype
    with that prefix would show a player something other than its name (#73). It reads the English
    names of what the default startup settings make, and no other. The second runs even if the first
    fails, and either failing fails this script. So a run starts the game six times.

.PARAMETER FactorioExe
    Path to factorio.exe. Defaults to the harness's own lookup: $env:FACTORIO_EXE, then Steam.

.PARAMETER Check
    A script to run on the loaded game, as load-harness.ps1 -Check describes. It runs after
    tests/missing-assets.ps1, which calls it.

.PARAMETER With
    Mods that ship with the game to turn on, comma-separated, as -With quality, with what they
    require. The load, the asset dump and the locale dumps all run with them. Without it the game
    runs on base alone.

.PARAMETER KeepTemp
    Keep the harness's temp directory, with the save and the captured output.

.EXAMPLE
    pwsh -File scripts/load-check.ps1 -With quality
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [string] $FactorioExe,
    [string] $Check,
    [string[]] $With = @(),
    [switch] $KeepTemp
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$With = @($With -split ',' | ForEach-Object Trim | Where-Object { $_ })

$root = Split-Path $PSScriptRoot -Parent
$harness = Join-Path $root 'vendor/grado-factorio-tools/scripts/load-harness.ps1'
if (-not (Test-Path $harness)) { throw "No load harness at $harness. Run: git submodule update --init" }

$tools = Join-Path $root 'vendor/grado-factorio-tools/scripts'
& (Join-Path $tools 'strict-list-check.ps1') -Path $PSScriptRoot
if ($LASTEXITCODE) { exit $LASTEXITCODE }
& (Join-Path $tools 'help-check.ps1') -Path $PSScriptRoot
if ($LASTEXITCODE) { exit $LASTEXITCODE }
$libArguments = @{}
if ($FactorioExe) { $libArguments.FactorioExe = $FactorioExe }
& (Join-Path $PSScriptRoot 'tests/harness-lib.ps1') @libArguments
if ($LASTEXITCODE) { exit $LASTEXITCODE }

$mods = @('true-nukes-refreshed', 'warheads-refreshed', 'true-nukes-graphics-refreshed') |
    ForEach-Object { Join-Path $root $_ }

$arguments = @{ Check = Join-Path $PSScriptRoot 'tests/missing-assets.ps1' }
if ($FactorioExe) { $arguments.FactorioExe = $FactorioExe }
if ($With) { $arguments.With = $With -join ',' }
if ($KeepTemp) { $arguments.KeepTemp = $true }
# The harness runs one -Check, missing-assets.ps1, which calls the caller's after its own.
$env:TN_LOAD_CHECK_THEN = if ($Check) { (Resolve-Path -LiteralPath $Check).Path } else { '' }
try { & $harness @arguments -Mods $mods }
finally { Remove-Item Env:TN_LOAD_CHECK_THEN -ErrorAction SilentlyContinue }
if ($LASTEXITCODE) { exit $LASTEXITCODE }

# TN-nuclear-tests, the mod-data the nuclear tests are listed in (#115), is shown to no player.
$localeArguments = @('-Nameless', 'mod-data')
if ($FactorioExe) { $localeArguments += '-FactorioExe', $FactorioExe }
if ($With) { $localeArguments += '-With', ($With -join ',') }
# In a pwsh of its own: called with &, it would run under this script's strict mode, which it does
# not set, and a read it makes of a property a dump may lack throws there.
$localeCheck = Join-Path $tools 'locale-check.ps1'
$exitCode = 0
foreach ($prefix in 'TN-', 'detonation-') {
    pwsh -NoProfile -File $localeCheck -Prefix $prefix @localeArguments @mods
    if ($LASTEXITCODE) { $exitCode = $LASTEXITCODE }
}
exit $exitCode
