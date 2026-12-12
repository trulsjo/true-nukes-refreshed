<#
.SYNOPSIS
    A -Check for load-check.ps1: the values restored from True Nukes 1.1 hold in the data dump.

.DESCRIPTION
    The dump is the final data, after every mod's data stages, so a later stage that changed
    these values again would show here. Each single value is checked with its ticket: the
    thermobaric-wave-fire's damage and lifetime (#117). Each thermobaric warhead size, 1 to 3, is
    read from every prototype Warheads generated from it, a prototype named
    <weapon>-thermobaric-<size>: at least one carries damage, every damage they carry is 0.1 fire
    or 600 explosion, and both are there (#118).

.PARAMETER Harness
    New-LoadHarness's object, from load-harness.ps1, whose dump is read.

.PARAMETER Load
    Invoke-HarnessLoad's object, from load-harness.ps1. Not read.

.PARAMETER DumpFile
    A dump file to read in place of the game's, as restored-values-dump.json beside this script,
    a stub dump that passes, which a copy changed by hand turns into a failing case. Runs no game.

.EXAMPLE
    pwsh -NoProfile -File scripts/load-check.ps1 -Check scripts/tests/restored-values.ps1

.EXAMPLE
    pwsh -File scripts/tests/restored-values.ps1 -DumpFile scripts/tests/restored-values-dump.json
#>
[CmdletBinding(DefaultParameterSetName = 'Load')]
param(
    [Parameter(Mandatory, ParameterSetName = 'Load')] [object] $Harness,
    [Parameter(Mandatory, ParameterSetName = 'Load')] [object] $Load,
    [Parameter(Mandatory, ParameterSetName = 'File')] [string] $DumpFile
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($PSCmdlet.ParameterSetName -eq 'Load') {
    . (Join-Path $PSScriptRoot '../../vendor/grado-factorio-tools/scripts/load-harness-lib.ps1')
    $DumpFile = Invoke-HarnessDump -Harness $Harness -Tag 'restored'
}

$waveFire = @{ Type = 'fire'; Name = 'thermobaric-wave-fire' }
$fields = @(
    $waveFire + @{ Path = 'damage_per_tick.amount'; Expected = 13 / 60; Ticket = 117 }
    $waveFire + @{ Path = 'damage_per_tick.type'; Expected = 'fire'; Ticket = 117 }
    $waveFire + @{ Path = 'initial_lifetime'; Expected = 5; Ticket = 117 }
)
$warheadDamage = @(@{ type = 'fire'; amount = 0.1 }, @{ type = 'explosion'; amount = 600 })
$warheadTicket = 118

function Test-Same([object] $Actual, [object] $Expected) {
    if ($Expected -is [string]) { return $Actual -is [string] -and $Actual -ceq $Expected }
    $Actual -is [System.ValueType] -and $Actual -isnot [bool] -and
        [math]::Abs([double] $Actual - [double] $Expected) -lt 1e-6
}

function Test-DamageIs([System.Collections.IDictionary] $Damage, [hashtable] $Expected) {
    (Test-Same $Damage.type $Expected.type) -and (Test-Same $Damage.amount $Expected.amount)
}

function Format-Damage([System.Collections.IDictionary] $Damage) {
    "$($Damage.amount) $($Damage.type)"
}

# The value at a dotted path, as damage_per_tick.amount; $null where a step is missing.
function Get-Field([object] $Node, [string] $Path) {
    foreach ($step in $Path.Split('.')) {
        if ($Node -isnot [System.Collections.IDictionary] -or -not $Node.Contains($step)) {
            return $null
        }
        $Node = $Node[$step]
    }
    , $Node
}

# Every damage table under a prototype, as { amount, type }, from its effects at any depth.
function Find-Damage([object] $Node, [System.Collections.Generic.List[object]] $Found) {
    if ($Node -is [System.Collections.IDictionary]) {
        $damage = $Node['damage']
        if ($damage -is [System.Collections.IDictionary] -and $damage.Contains('amount')) {
            $Found.Add($damage)
        }
        foreach ($child in $Node.Values) { Find-Damage $child $Found }
    } elseif ($Node -is [System.Collections.IList]) {
        foreach ($child in $Node) { Find-Damage $child $Found }
    }
}

$dump = Get-Content -LiteralPath $DumpFile -Raw | ConvertFrom-Json -AsHashtable
$failures = [System.Collections.Generic.List[string]]::new()

foreach ($field in $fields) {
    $prototypes = $dump[$field.Type]
    $prototype = if ($prototypes -is [System.Collections.IDictionary]) { $prototypes[$field.Name] }
    if ($null -eq $prototype) {
        $failures.Add("no $($field.Type) $($field.Name) in the dump (#$($field.Ticket))")
        continue
    }
    $actual = Get-Field $prototype $field.Path
    if (-not (Test-Same $actual $field.Expected)) {
        $failures.Add("$($field.Name) $($field.Path) is '$actual', not '$($field.Expected)'" +
            " (#$($field.Ticket))")
    }
}

$allowed = ($warheadDamage | ForEach-Object { Format-Damage $_ }) -join ' and '
foreach ($size in 1..3) {
    $found = [System.Collections.Generic.List[object]]::new()
    $carriers = 0
    foreach ($prototypes in $dump.Values) {
        if ($prototypes -isnot [System.Collections.IDictionary]) { continue }
        foreach ($name in $prototypes.Keys) {
            if ($name -notlike "*-thermobaric-$size") { continue }
            $before = $found.Count
            Find-Damage $prototypes[$name] $found
            if ($found.Count -gt $before) { $carriers++ }
        }
    }
    Write-Host "thermobaric warhead ${size}: $($found.Count) damage(s) in $carriers prototype(s)"
    if (-not $found.Count) {
        $failures.Add("no prototype of thermobaric warhead $size carries damage (#$warheadTicket)")
        continue
    }
    $wrong = @($found | Where-Object {
            $damage = $_
            -not @($warheadDamage | Where-Object { Test-DamageIs $damage $_ })
        } | ForEach-Object { Format-Damage $_ } | Sort-Object -Unique)
    if ($wrong) {
        $failures.Add("thermobaric warhead $size carries $($wrong -join ', '), where only" +
            " $allowed belong (#$warheadTicket)")
    }
    foreach ($expected in $warheadDamage) {
        if (-not @($found | Where-Object { Test-DamageIs $_ $expected })) {
            $failures.Add("thermobaric warhead $size carries no $(Format-Damage $expected)" +
                " (#$warheadTicket)")
        }
    }
}

if ($failures.Count) {
    $failures | ForEach-Object { Write-Host "CHECK FAILED: $_" }
    exit 1
}
Write-Host 'CHECK PASSED: the restored 1.1 values hold in the dump'
exit 0
