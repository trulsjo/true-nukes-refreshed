<#
.SYNOPSIS
    A -Check for load-check.ps1: the values restored from True Nukes 1.1 hold in the data dump.

.DESCRIPTION
    The dump is the final data, after every mod's data stages, so a later stage that changed these
    values again would show here. Each single value is checked with its ticket: the
    thermobaric-wave-fire's damage and lifetime (#117), and the nuclear-test-site's one resistance,
    fire at 70 percent with no decrease, left out or 0 (#119); and allow_productivity true on each
    of the nine recipes 1.1 let productivity modules reach (#114). Each thermobaric warhead size, 1
    to 3, is read from every prototype Warheads generated from it, a prototype named
    <weapon>-thermobaric-<size>: at least one carries damage, and each that carries any carries 0.1
    fire and 600 explosion and no other damage (#118). A damage table counts with or without its
    amount and type. One of that name with no damage table, as the warhead's item and recipe, is not
    read, so a weapon that lost its whole effect passes. The match is by the name's end alone:
    another mod's prototype that ends so is read too, one with a longer end, as -thermobaric-10 or
    -thermobaric-1-x, is not, and a weapon Warheads renames through warheadWeaponNameMap is read
    only where its new name still ends so.

.PARAMETER Harness
    New-LoadHarness's object, from load-harness.ps1, whose dump is read.

.PARAMETER Load
    Invoke-HarnessLoad's object, from load-harness.ps1. Not read.

.PARAMETER DumpFile
    A dump file to read in place of the game's, as restored-values-dump.json beside this script, a
    stub dump that passes, which a copy changed by hand turns into a failing case. Runs no game.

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
$testSite = @{ Type = 'furnace'; Name = 'nuclear-test-site' }
$fields = @(
    $waveFire + @{ Path = 'damage_per_tick.amount'; Expected = 13 / 60; Ticket = 117 }
    $waveFire + @{ Path = 'damage_per_tick.type'; Expected = 'fire'; Ticket = 117 }
    $waveFire + @{ Path = 'initial_lifetime'; Expected = 5; Ticket = 117 }
    $testSite + @{ Path = 'resistances.count'; Expected = 1; Ticket = 119 }
    $testSite + @{ Path = 'resistances.0.type'; Expected = 'fire'; Ticket = 119 }
    $testSite + @{ Path = 'resistances.0.percent'; Expected = 70; Ticket = 119 }
    # Missing: what the field counts as where the dump leaves it out, as 1.1's block does.
    $testSite + @{ Path = 'resistances.0.decrease'; Expected = 0; Missing = 0; Ticket = 119 }
)
# The recipes 1.1 put on every productivity module's limitation list, which take productivity
# again through allow_productivity (#114). All nine exist under the default startup settings.
foreach ($recipe in 'californium-processing', 'advanced-californium-processing',
    'tritium-breeder-fuel-cell', 'advanced-tritium-breeder-fuel-cell', 'tritium-extraction',
    'advanced-tritium-extraction', 'advanced-kovarex-enrichment-process', 'FOGBANK',
    'neutron-reflector') {
    $fields += @{ Type = 'recipe'; Name = $recipe; Path = 'allow_productivity'; Expected = $true
        Ticket = 114 }
}
$warheadDamage = @(@{ type = 'fire'; amount = 0.1 }, @{ type = 'explosion'; amount = 600 })
$warheadTicket = 118

function Test-Same([object] $Actual, [object] $Expected) {
    if ($Expected -is [string]) { return $Actual -is [string] -and $Actual -ceq $Expected }
    if ($Expected -is [bool]) { return $Actual -is [bool] -and $Actual -eq $Expected }
    # The number types ConvertFrom-Json gives; not a bool, nor a date it reads from a string.
    if (-not ($Actual -is [long] -or $Actual -is [int] -or $Actual -is [double] -or
            $Actual -is [decimal])) { return $false }
    # A whole number, as a lifetime in ticks, holds exactly; a fraction within the dump's rounding.
    if ($Expected -is [int]) { return [double] $Actual -eq $Expected }
    [math]::Abs([double] $Actual - [double] $Expected) -lt 1e-6
}

function Test-DamageIs([System.Collections.IDictionary] $Damage, [hashtable] $Expected) {
    (Test-Same $Damage['type'] $Expected['type']) -and
        (Test-Same $Damage['amount'] $Expected['amount'])
}

function Format-Damage([System.Collections.IDictionary] $Damage) {
    "$($Damage['amount']) $($Damage['type'])"
}

# The value at a dotted path, as damage_per_tick.amount; $null where a step is missing. In a list,
# a step is a 0-based index, as resistances.0.type, or count, the list's length.
function Get-Field([object] $Node, [string] $Path) {
    foreach ($step in $Path.Split('.')) {
        if ($Node -is [System.Collections.IDictionary] -and $Node.Contains($step)) {
            $Node = $Node[$step]
        } elseif ($Node -is [System.Collections.IList] -and $step -ceq 'count') {
            $Node = $Node.Count
        } elseif ($Node -is [System.Collections.IList] -and $step -match '^[0-9]{1,9}$' -and
            [int] $step -lt $Node.Count) {
            $Node = $Node[[int] $step]
        } else {
            return $null
        }
    }
    , $Node
}

# Every damage table under a prototype, from its effects at any depth, with or without its amount
# and type, so one that lost either is read and fails.
function Find-Damage([object] $Node, [System.Collections.Generic.List[object]] $Found) {
    if ($Node -is [System.Collections.IDictionary]) {
        $damage = $Node['damage']
        if ($damage -is [System.Collections.IDictionary]) { $Found.Add($damage) }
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
        $line = "no $($field.Type) $($field.Name) in the dump (#$($field.Ticket))"
        if (-not $failures.Contains($line)) { $failures.Add($line) }
        continue
    }
    $actual = Get-Field $prototype $field.Path
    if ($null -eq $actual -and $field.ContainsKey('Missing')) { $actual = $field.Missing }
    if (-not (Test-Same $actual $field.Expected)) {
        $failures.Add("$($field.Name) $($field.Path) is '$actual', not '$($field.Expected)'" +
            " (#$($field.Ticket))")
    }
}

$allowed = ($warheadDamage | ForEach-Object { Format-Damage $_ }) -join ' and '
foreach ($size in 1..3) {
    $carriers = [System.Collections.Generic.List[object]]::new()
    $damages = 0
    foreach ($prototypes in $dump.Values) {
        if ($prototypes -isnot [System.Collections.IDictionary]) { continue }
        foreach ($name in $prototypes.Keys) {
            if ($name -notlike "*-thermobaric-$size") { continue }
            $found = [System.Collections.Generic.List[object]]::new()
            Find-Damage $prototypes[$name] $found
            if ($found.Count) {
                $carriers.Add(@{ Name = $name; Found = $found })
                $damages += $found.Count
            }
        }
    }
    Write-Host "thermobaric warhead ${size}: $damages damage(s) in $($carriers.Count) prototype(s)"
    if (-not $carriers.Count) {
        $failures.Add("no prototype of thermobaric warhead $size carries damage (#$warheadTicket)")
        continue
    }
    # Each prototype that carries damage carries the warhead's whole effect, so both damages.
    foreach ($carrier in $carriers) {
        $wrong = @($carrier.Found | Where-Object {
                $damage = $_
                -not @($warheadDamage | Where-Object { Test-DamageIs $damage $_ })
            } | ForEach-Object { Format-Damage $_ } | Sort-Object -Unique)
        if ($wrong) {
            $failures.Add("$($carrier.Name) carries $($wrong -join ', '), where only" +
                " $allowed belong (#$warheadTicket)")
        }
        foreach ($expected in $warheadDamage) {
            if (-not @($carrier.Found | Where-Object { Test-DamageIs $_ $expected })) {
                $failures.Add("$($carrier.Name) carries no $(Format-Damage $expected)" +
                    " (#$warheadTicket)")
            }
        }
    }
}

if ($failures.Count) {
    $failures | ForEach-Object { Write-Host "CHECK FAILED: $_" }
    exit 1
}
Write-Host 'CHECK PASSED: the restored 1.1 values hold in the dump'
exit 0
