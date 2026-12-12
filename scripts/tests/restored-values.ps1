<#
.SYNOPSIS
    A -Check for load-check.ps1: the values restored from True Nukes 1.1 hold in the data dump.

.DESCRIPTION
    The dump is the final data, after every mod's data stages, so a later stage that changed
    these values again would show here. $fields lists each single value, with its ticket. Each
    thermobaric warhead size, 1 to 3, is read from every prototype Warheads generated from it, a
    prototype named <weapon>-thermobaric-<size>: at least one carries damage, and every damage
    they carry is 0.1 fire or 600 explosion (#118).

.EXAMPLE
    pwsh -NoProfile -File scripts/load-check.ps1 -Check scripts/tests/restored-values.ps1
#>
param([Parameter(Mandatory)] [object] $Harness, [Parameter(Mandatory)] [object] $Load)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$lib = Join-Path $PSScriptRoot '../../vendor/grado-factorio-tools/scripts/load-harness-lib.ps1'
. $lib

$waveFire = @{ Type = 'fire'; Name = 'thermobaric-wave-fire' }
$fields = @(
    $waveFire + @{ Path = 'damage_per_tick.amount'; Expected = 13 / 60; Ticket = 117 }
    $waveFire + @{ Path = 'damage_per_tick.type'; Expected = 'fire'; Ticket = 117 }
    $waveFire + @{ Path = 'initial_lifetime'; Expected = 5; Ticket = 117 }
)
$warheadDamage = @(@{ type = 'fire'; amount = 0.1 }, @{ type = 'explosion'; amount = 600 })

function Test-Same([object] $Actual, [object] $Expected) {
    if ($Expected -is [string]) { return $Actual -is [string] -and $Actual -eq $Expected }
    $Actual -is [System.ValueType] -and [math]::Abs([double] $Actual - [double] $Expected) -lt 1e-6
}

function Test-WarheadDamage([System.Collections.IDictionary] $Damage) {
    [bool] @($warheadDamage | Where-Object { $_.type -eq $Damage.type } |
            Where-Object { Test-Same $Damage.amount $_.amount })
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

$dump = Get-Content -LiteralPath (Invoke-HarnessDump -Harness $Harness -Tag 'restored') -Raw |
    ConvertFrom-Json -AsHashtable
$failures = [System.Collections.Generic.List[string]]::new()

foreach ($field in $fields) {
    $prototype = if ($dump.Contains($field.Type)) { $dump[$field.Type][$field.Name] } else { $null }
    if ($null -eq $prototype) { $failures.Add("no $($field.Type) $($field.Name) in the dump"); continue }
    $actual = Get-Field $prototype $field.Path
    if (-not (Test-Same $actual $field.Expected)) {
        $failures.Add("$($field.Name) $($field.Path) is '$actual', not '$($field.Expected)'" +
            " (#$($field.Ticket))")
    }
}

foreach ($size in 1..3) {
    $found = [System.Collections.Generic.List[object]]::new()
    $carriers = 0
    foreach ($type in $dump.Keys) {
        foreach ($name in $dump[$type].Keys) {
            if ($name -notlike "*-thermobaric-$size") { continue }
            $before = $found.Count
            Find-Damage $dump[$type][$name] $found
            if ($found.Count -gt $before) { $carriers++ }
        }
    }
    Write-Host "thermobaric warhead ${size}: $($found.Count) damage(s) in $carriers prototype(s)"
    if (-not $found.Count) {
        $failures.Add("no prototype of thermobaric warhead $size carries damage")
        continue
    }
    $wrong = @($found | Where-Object { -not (Test-WarheadDamage $_) } |
            ForEach-Object { "$($_.amount) $($_.type)" } | Sort-Object -Unique)
    if ($wrong) {
        $failures.Add("thermobaric warhead $size carries $($wrong -join ', ')," +
            ' where only 0.1 fire and 600 explosion belong')
    }
    foreach ($expected in $warheadDamage) {
        if (-not @($found | Where-Object { Test-Same $_.amount $expected.amount } |
                    Where-Object { $_.type -eq $expected.type })) {
            $failures.Add("thermobaric warhead $size carries no $($expected.amount) $($expected.type)")
        }
    }
}

if ($failures.Count) {
    $failures | ForEach-Object { Write-Host "CHECK FAILED: $_" }
    exit 1
}
Write-Host 'CHECK PASSED: the restored 1.1 values hold in the dump'
exit 0
