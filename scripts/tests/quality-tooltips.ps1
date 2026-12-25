<#
.SYNOPSIS
    A -Check for load-check.ps1: the tooltip lines that say what quality does (#195).

.DESCRIPTION
    Dumps the prototypes twice in a harness of its own, with Quality on whatever -With says, and
    with it off. The stub quality-tooltips-stub adds two qualities, one with a
    default_multiplier, and two warheads, one of them without a blast.

    With Quality on, the blast damage line has to be on every nuclear and thermobaric warhead and
    weapon, found by name, and the fire shield's line on the fire shield, each once and on nothing
    else. For a land mine and the fire shield that is what is placed, not the item. Each has to have
    a value for every quality but quality-unknown, and to read, in English and in German, as written
    out below. The texts come from the locale.cfg of true-nukes-refreshed
    and of the game's core, so a key missing from either language fails. A full shield's charge
    divided by what a fire costs has to give the counts of SHIELD_STOPS in port-probe/control.lua.
    With Quality off, nothing may have either line.

    It does not see how a tooltip looks: the port probe factoriopedia takes stills of three pages.
    That the scripts spend what the line says is the port probe fireshield's to show.

.EXAMPLE
    pwsh -File scripts/load-check.ps1 -Check scripts/tests/quality-tooltips.ps1
#>
param([Parameter(Mandatory)] [object] $Harness, [Parameter(Mandatory)] [object] $Load)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$lib = Join-Path $PSScriptRoot '../../vendor/grado-factorio-tools/scripts/load-harness-lib.ps1'
. $lib

$root = (Resolve-Path (Join-Path $PSScriptRoot '../..')).Path
$blastKey = 'true-nukes-tooltip.blast-damage'
$shieldKey = 'true-nukes-tooltip.fire-shield-cost'
$lines = @{
    $blastKey  = @{ en = 'Blast damage'; de = 'Explosionsschaden'; Header = 'quality-tooltip.increases' }
    $shieldKey = @{ en = 'Energy per fire stopped'; de = 'Energie pro verhindertem Brand'; Header = 'quality-tooltip.reduced-energy' }
}
$expected = [ordered]@{
    'normal'             = @{ Multiplier = 1; Percent = 100; Wave = 500; Flash = 1000 }
    'uncommon'           = @{ Multiplier = 1.3; Percent = 130; Wave = 385; Flash = 769 }
    'rare'               = @{ Multiplier = 1.6; Percent = 160; Wave = 313; Flash = 625 }
    'epic'               = @{ Multiplier = 1.9; Percent = 190; Wave = 263; Flash = 526 }
    'legendary'          = @{ Multiplier = 2.5; Percent = 250; Wave = 200; Flash = 400 }
    'tn-test-multiplier' = @{ Multiplier = 4; Percent = 400; Wave = 125; Flash = 250 }
    'tn-test-level'      = @{ Multiplier = 2.2; Percent = 220; Wave = 227; Flash = 455 }
}

$failed = 0
function Test-That([bool] $Ok, [string] $What) {
    if ($Ok) { Write-Host "ok: $What" } else { Write-Host "FAILED: $What"; $script:failed++ }
}
function Read-Dump([string] $Path) { Get-Content -LiteralPath $Path -Raw | ConvertFrom-Json -AsHashtable }

# A locale.cfg's texts by section.key, or by key alone above the first section.
function Read-Locale([string] $Path) {
    $texts = @{}
    $section = ''
    foreach ($line in Get-Content -LiteralPath $Path -Encoding utf8) {
        if ($line -match '^\[(.+)\]\s*$') { $section = $Matches[1] + '.' }
        elseif ($line -match '^([^=;#]+)=(.*)$') { $texts[$section + $Matches[1]] = $Matches[2] }
    }
    $texts
}
$data = Join-Path (Split-Path $Harness.FactorioExe) '../../data'
$locale = @{}
foreach ($language in 'en', 'de') {
    $locale[$language] = Read-Locale (Join-Path $data "core/locale/$language/core.cfg")
    $own = Read-Locale (Join-Path $root "true-nukes-refreshed/locale/$language/locale.cfg")
    foreach ($key in $own.Keys) { $locale[$language][$key] = $own[$key] }
}

# A LocalisedString as the game would show it.
function Get-Text([object] $Localised, [string] $Language) {
    if ($Localised -isnot [System.Collections.IList]) { return [string] $Localised }
    $key = $Localised[0]
    if (-not $locale[$Language].ContainsKey($key)) { return "Unknown key: $key" }
    $text = $locale[$Language][$key]
    for ($i = 1; $i -lt $Localised.Count; $i++) {
        $text = $text.Replace("__${i}__", (Get-Text $Localised[$i] $Language))
    }
    $text
}

# Each tooltip field of ours in a dump: its key, its prototype as type/name, and the field.
function Get-TooltipField([hashtable] $Dump) {
    foreach ($type in $Dump.Keys) {
        foreach ($name in $Dump[$type].Keys) {
            $prototype = $Dump[$type][$name]
            if ($prototype -isnot [hashtable] -or -not $prototype.ContainsKey('custom_tooltip_fields')) { continue }
            foreach ($field in $prototype['custom_tooltip_fields']) {
                $key = @($field['name'])[0]
                if ($key -like 'true-nukes-tooltip.*') {
                    [pscustomobject]@{ Key = $key; On = "$type/$name"; Field = $field }
                }
            }
        }
    }
}

function Test-Holder([object[]] $Fields, [string] $Key, [string[]] $Want) {
    $have = @($Fields | Where-Object Key -EQ $Key | ForEach-Object On)
    $missing = @($Want | Where-Object { $_ -notin $have })
    $extra = @($have | Where-Object { $_ -notin $Want })
    $twice = @($have | Group-Object | Where-Object Count -GT 1 | ForEach-Object Name)
    $detail = "missing: $($missing -join ', '); extra: $($extra -join ', '); twice: $($twice -join ', ')"
    Test-That ($Want.Count -gt 0 -and -not $missing -and -not $extra -and -not $twice) "$Key is once on each of $($Want.Count) ($detail)"
}

# The German format-percent of the game's core has a narrow no-break space, U+202F.
function Get-WantedText([string] $Key, [string] $Language, [hashtable] $Values) {
    switch ("$Key $Language") {
        "$blastKey en" { "$($Values.Percent)%" }
        "$blastKey de" { "$($Values.Percent)$([char]0x202F)%" }
        "$shieldKey en" { "$($Values.Wave) kJ thermobaric, $($Values.Flash) kJ nuclear" }
        "$shieldKey de" { "$($Values.Wave) kJ thermobar, $($Values.Flash) kJ nuklear" }
    }
}

# What is wrong with one field, a line each.
function Get-FieldError([object] $Found, [string[]] $Qualities) {
    $field = $Found.Field
    $values = $field['quality_values']
    $given = @($values.Keys | Sort-Object) -join ' '
    if ($given -ne ($Qualities -join ' ')) { "$($Found.On) has values for: $given" }
    $header = $field.ContainsKey('quality_header') ? $field['quality_header'] : 'none'
    if ($header -cne $lines[$Found.Key].Header) { "$($Found.On) has the header '$header', not '$($lines[$Found.Key].Header)'" }
    foreach ($language in 'en', 'de') {
        $name = Get-Text $field['name'] $language
        if ($name -cne $lines[$Found.Key][$language]) { "$($Found.On) in ${language} is named '$name'" }
        if (-not $locale[$language].ContainsKey($header)) { "$($Found.On) in ${language} has the unknown header $header" }
        foreach ($quality in $expected.Keys) {
            $want = Get-WantedText $Found.Key $language $expected[$quality]
            $got = Get-Text $values[$quality] $language
            if ($got -cne $want) { "$($Found.On) at $quality in ${language} is '$got', not '$want'" }
        }
        $plain = Get-Text $field['value'] $language
        $want = Get-WantedText $Found.Key $language $expected['normal']
        if ($plain -cne $want) { "$($Found.On) in ${language} has the value '$plain', not normal's '$want'" }
    }
}

$mods = @($Harness.Mods | ForEach-Object Path) + (Join-Path $PSScriptRoot 'quality-tooltips-stub')
$ownHarness = New-LoadHarness -Mods $mods -FactorioExe $Harness.FactorioExe -With 'quality'
try {
    $on = Read-Dump (Invoke-HarnessDump -Harness $ownHarness -Tag 'tips-on')
    $off = Read-Dump (Invoke-HarnessDump -Harness $ownHarness -Tag 'tips-off' -Disabled 'quality')
}
finally { Remove-LoadHarness -Harness $ownHarness }

$qualities = @($on['quality'].Keys | Where-Object { $_ -ne 'quality-unknown' } | Sort-Object)
$wanted = @($expected.Keys | Sort-Object)
Test-That (($qualities -join ' ') -eq ($wanted -join ' ')) "the qualities are the ones expected ($($qualities -join ', '))"

# A land mine's line is on the mine, not on its item: the item's page shows it too.
$armed = @(foreach ($type in 'ammo', 'capsule', 'land-mine') {
        $on[$type].Keys | Where-Object { $_ -match '^atomic-bomb$|-(atomic|thermobaric)-' } | ForEach-Object { "$type/$_" }
    }
    $on['item'].Keys | Where-Object { $_ -match '^TN-(warhead|thermobaric)-|^tn-test-armed$' -and $_ -ne 'TN-warhead-test-dud' } |
        ForEach-Object { "item/$_" })
$fields = @(Get-TooltipField $on)
Test-Holder $fields $blastKey $armed
Test-Holder $fields $shieldKey @('energy-shield-equipment/fire-shield-equipment')
foreach ($key in $blastKey, $shieldKey) {
    $found = @($fields | Where-Object Key -EQ $key)
    $wrong = @($found | ForEach-Object { Get-FieldError $_ $qualities })
    Test-That ($found.Count -gt 0 -and -not $wrong) "$key reads as expected on $($found.Count) ($($wrong.Count) wrong)"
    $wrong | Select-Object -First 5 | ForEach-Object { Write-Host "    $_" }
}

$source = $on['energy-shield-equipment']['fire-shield-equipment']['energy_source']
$charge = 1000 * [double] ($source['buffer_capacity'] -replace 'kJ$')
# What the scripts spend, unrounded: a cost of 500.4 kJ reads as 500, but stops one wave fewer.
$costs = @{}
$costFile = Get-Content -LiteralPath (Join-Path $root 'true-nukes-refreshed/scripts/fire-shield-costs.lua') -Raw
foreach ($m in [regex]::Matches($costFile, '(thermobaric|nuclear) = (\d+)')) { $costs[$m.Groups[1].Value] = [double] $m.Groups[2].Value }
$probe = Get-Content -LiteralPath (Join-Path $root 'scripts/port-probe/control.lua') -Raw
$stops = [regex]::Match($probe, '(?s)local SHIELD_STOPS = \{(.*?)\n\}').Groups[1].Value
$counted = [regex]::Matches($stops, '(\w+) = \{wave = (\d+), flash = (\d+)\}')
Test-That ($counted.Count -eq 5) "SHIELD_STOPS holds the five official qualities ($($counted.Count))"
foreach ($m in $counted) {
    $quality, $wave, $flash = $m.Groups[1..3].Value
    $multiplier = $expected[$quality].Multiplier
    $waves = [math]::Floor($charge / ($costs.thermobaric / $multiplier))
    $flashes = [math]::Floor($charge / ($costs.nuclear / $multiplier))
    Test-That ("$waves $flashes" -eq "$wave $flash") "a full $quality shield's $charge J stops $waves thermobaric and $flashes nuclear fires, and the port probe counts $wave and $flash"
}

Test-That (-not $off['quality'].ContainsKey('legendary')) 'the second dump is without Quality'
$left = @(Get-TooltipField $off)
Test-That (-not $left) "without Quality nothing has either line ($($left.Count))"

if ($failed) { Write-Host "CHECK FAILED: $failed expectation(s) unmet"; exit 1 }
Write-Host "CHECK PASSED: the lines are on $($armed.Count) warheads and weapons and on the fire shield, only with Quality on"
exit 0
