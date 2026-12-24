<#
.SYNOPSIS
    Times the freeze of a normal and of a legendary 15 kt blast on Factorio 2.1, on one save, and
    prints each run, the medians and whether the legendary ones are within the limit (#196).

.DESCRIPTION
    A bench, not a check. It makes one save, with trees, enemies and a built-up area around the
    blast (quality-freeze/control.lua), and loads it for every run, one at a time and headless. Runs
    go in pairs, normal first in one pair and legendary first in the next, so that a machine slowing
    down does not favour one of them.

    For each run it gives, as scripts/freeze-time.ps1 does: the hit tick; the freeze, the summed
    time of the ticks over 50 ms from the hit tick up to the first later one of 50 ms or less; and
    the time lost against 60 UPS, the summed time over 16.7 ms of every logged tick from the hit on.
    The freeze can be over before the heat and the blast wave have killed much, so what they kill
    shows in the time lost. Beside them stand the trees, enemies and buildings the blast killed,
    counted before and after.

    The limit is Truls's, on #196: the legendary median may be up to 25 % longer than the normal
    one. The script holds the freeze and the time lost to it, and the result is over the limit if
    either is.

    Exit 0 means every run set off its blast at its quality and logged its whole window, whichever
    way the limit went. Anything else stops it with an error, and no median is printed.

    Trust the result only roughly. Beside each median stand the lowest and highest run, which lie
    far apart, and sets of runs of the same blasts have come out on both sides of the limit (#196).

    What it cannot see: anything the renderer or sound adds, as it is headless; ground the mod has
    to generate as the blast goes off; and what dies beyond the 1000 tiles or so the map has, where
    a legendary blast still kills, so on a larger explored map it costs more than measured here.

    Its times hold only with no other Factorio running. It refuses to start beside one, and stops
    with an error at a run that had one beside it as it began or ended.

    It runs in the shared load harness's isolated directories, and removes them and its save when it
    ends, by an error too. Stopped in the moment it builds them, it names what may be left. It
    prints the free memory before each run, as memory pressure slows a run without a sign in the
    game's log. FACTORIO_EXE names the game.

.PARAMETER Runs
    Runs per quality.

.PARAMETER LogDirectory
    Where each run's factorio-current.log is kept, named <quality>-<n>.log. The logs an earlier set
    left there under those names, and its create.log, are removed first.

.EXAMPLE
    pwsh -NoProfile -File scripts/quality-freeze.ps1
#>

#Requires -Version 7
[CmdletBinding()]
param(
    [ValidateRange(1, 100)] [int] $Runs = 5,
    [string] $LogDirectory = (Join-Path ([IO.Path]::GetTempPath()) 'tn-quality-freeze-logs')
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
[Threading.Thread]::CurrentThread.CurrentCulture = [Globalization.CultureInfo]::InvariantCulture
$root = Split-Path $PSScriptRoot -Parent
$lib = Join-Path $root 'vendor/grado-factorio-tools/scripts/load-harness-lib.ps1'
if (-not (Test-Path $lib)) { throw "No load harness at $lib. Run: git submodule update --init" }
. $lib
if (-not $env:FACTORIO_EXE) { throw 'FACTORIO_EXE is not set' }

function Assert-Alone([string] $When) {
    if (Get-Process factorio -ErrorAction SilentlyContinue) { throw "Another Factorio was running $When, so the times do not hold" }
}

Assert-Alone 'at the start'
New-Item -ItemType Directory -Force $LogDirectory | Out-Null
Get-ChildItem -LiteralPath $LogDirectory -File |
    Where-Object Name -match '^(create|(normal|legendary)-\d+)\.log$' | Remove-Item

# One run of the game, its log kept as $Tag.log. Returns the log's lines.
function Invoke-Run([string[]] $Arguments, [string] $Tag) {
    $result = Invoke-Factorio -FactorioExe $harness.FactorioExe -ModDirectory $harness.ModDirectory `
        -Arguments $Arguments -OutputDirectory $harness.Temp -Tag $Tag
    $err = Get-FactorioErrorText -Result $result
    if ($result.Code -ne 0 -or $err) {
        Write-FactorioTail $result
        throw "Factorio exited $($result.Code) in $Tag"
    }
    $log = Join-Path $LogDirectory "$Tag.log"
    Copy-Item (Join-Path $harness.Temp 'write-data/factorio-current.log') $log
    Get-Content $log
}

# The run's times in seconds and its kills. Throws if the blast or its window is not all there.
function Read-Run([string[]] $Lines, [string] $Quality, [int] $Number) {
    $text = $Lines -join "`n"
    if ($text -notmatch 'FREEZE start version \S+ quality (\S+) hit (\d+) after (\d+)') { throw 'no FREEZE start line' }
    $hit, $after = [int]$Matches[2], [int]$Matches[3]
    if ($text -notmatch "FREEZE hit Atomic Weapon hit 15kt quality $Quality\b") { throw "no 15 kt hit at $Quality quality" }
    $window = @(foreach ($l in $Lines) {
            if ($l -match 'FREEZE dt (\d+) (?:Duration|Elapsed): ([\d.]+) ?ms' -and [int]$Matches[1] -ge $hit) {
                [pscustomobject]@{ t = [int]$Matches[1]; ms = [double]$Matches[2] }
            }
        })
    if ($window.Count -ne $after) { throw "logged $($window.Count) of $after ticks from the hit on" }
    $freeze = 0
    foreach ($row in $window) { if ($row.ms -gt 50) { $freeze += $row.ms } elseif ($row.t -gt $hit) { break } }
    $left = @{}
    foreach ($at in 'before', 'after') {
        if ($text -notmatch "FREEZE counts $at trees (\d+) enemies (\d+) buildings (\d+)") { throw "no counts $at the blast" }
        $left[$at] = [int]$Matches[1], [int]$Matches[2], [int]$Matches[3]
    }
    $killed = 0..2 | ForEach-Object { $left.before[$_] - $left.after[$_] }
    [pscustomobject]@{
        Quality = $Quality; Run = $Number; Hit = $window[0].ms / 1000; Freeze = $freeze / 1000
        Lost = ($window | ForEach-Object { [math]::Max(0.0, $_.ms - 1000 / 60) } | Measure-Object -Sum).Sum / 1000
        Trees = $killed[0]; Enemies = $killed[1]; Buildings = $killed[2]; Killed = ($killed | Measure-Object -Sum).Sum
    }
}

function Get-Median($Values) {
    $s = @($Values | Sort-Object)
    ($s[[math]::Floor(($s.Count - 1) / 2)] + $s[[math]::Floor($s.Count / 2)]) / 2
}

# The median in seconds, with the lowest and highest in brackets.
function Format-Spread($Values) {
    $s = @($Values | Sort-Object)
    '{0:N2} s ({1:N2}-{2:N2})' -f (Get-Median $s), $s[0], $s[-1]
}

$benchCopy = Join-Path ([IO.Path]::GetTempPath()) ('tnq-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$harness = $null
$harnessesBefore = $null
try {
    $bench = Join-Path $benchCopy 'tn-quality-freeze'
    New-Item -ItemType Directory $bench | Out-Null
    Copy-Item (Join-Path $PSScriptRoot 'quality-freeze/control.lua') $bench
    @{ name = 'tn-quality-freeze'; version = '0.0.1'; title = 'True Nukes quality freeze bench'
        author = 'true-nukes-refreshed'; description = 'Test-only mod for scripts/quality-freeze.ps1. Never shipped.'
        factorio_version = '2.1'; dependencies = @('base', 'quality', 'true-nukes-refreshed') } |
        ConvertTo-Json | Set-Content (Join-Path $bench 'info.json')
    $harnessesBefore = @(Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'load-harness-*' | ForEach-Object Name)
    $harness = New-LoadHarness -With quality -Mods (@('true-nukes-refreshed', 'warheads-refreshed' |
                ForEach-Object { Join-Path $root $_ }) + $bench)
    Write-HarnessModList -Harness $harness

    $save = Join-Path $harness.Temp 'bench.zip'
    $made = Invoke-Run -Arguments @('--create', $save, '--map-gen-seed', '20261102') -Tag 'create'
    Write-Host "map: $(@($made -match 'FREEZE counts made')[0] -replace '^.*counts made ', '')"

    $rows = foreach ($n in 1..$Runs) {
        $pair = if ($n % 2) { 'normal', 'legendary' } else { 'legendary', 'normal' }
        foreach ($quality in $pair) {
            "return `"$quality`"" | Set-Content (Join-Path $bench 'quality.lua')
            $freeMb = [math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory / 1024)
            Assert-Alone "as $quality run $n began"
            $lines = Invoke-Run -Arguments @('--benchmark', $save, '--benchmark-ticks', '1300') -Tag "$quality-$n"
            try { $row = Read-Run $lines $quality $n } catch { throw "$quality run ${n}: $_" }
            Write-Host ('{0} {1}: freeze {2:N2} s, lost {3:N2} s, free memory before {4} MB' -f $quality, $n, $row.Freeze, $row.Lost, $freeMb)
            Assert-Alone "as $quality run $n ended"
            $row
        }
    }
}
finally {
    # The harness may be left half built, or be another run's, so it is named and not removed.
    if (-not $harness -and $null -ne $harnessesBefore) {
        Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'load-harness-*' |
            Where-Object Name -notin $harnessesBefore | ForEach-Object {
                Write-Warning -WarningAction Continue "a load harness may be left at $($_.FullName); unlink the junctions in its mods folder with rmdir before deleting it"
            }
    }
    # Each removal only warns if it fails, so it never replaces the error that ended the bench.
    if ($harness) {
        try { Remove-LoadHarness -Harness $harness }
        catch {
            Write-Warning -WarningAction Continue "could not remove the load harness at $($harness.Temp): $_; unlink the junctions in its mods folder with rmdir before deleting it"
        }
    }
    if (Test-Path $benchCopy) {
        try { Remove-Item $benchCopy -Recurse -Force }
        catch { Write-Warning -WarningAction Continue "could not remove the bench-mod copy at ${benchCopy}: $_" }
    }
}

Write-Host "`n| Quality | Run | Hit tick, s | Freeze, s | Lost vs 60 UPS, s | Trees | Enemies | Buildings | All killed |"
Write-Host '|---|---|---|---|---|---|---|---|---|'
foreach ($r in $rows | Sort-Object { $_.Quality -ne 'normal' }, Run) {
    Write-Host ('| {0} | {1} | {2:N2} | {3:N2} | {4:N2} | {5} | {6} | {7} | {8} |' -f $r.Quality, $r.Run, $r.Hit,
        $r.Freeze, $r.Lost, $r.Trees, $r.Enemies, $r.Buildings, $r.Killed)
}
Write-Host ''
$over = $false
foreach ($measure in 'Freeze', 'Lost') {
    $normal = ($rows | Where-Object Quality -eq 'normal').$measure
    $legendary = ($rows | Where-Object Quality -eq 'legendary').$measure
    $more = 100 * ((Get-Median $legendary) / (Get-Median $normal) - 1)
    if ($more -gt 25) { $over = $true }
    Write-Host ('median {0}: normal {1}, legendary {2}, {3:+0.0;-0.0} %: {4}' -f $measure.ToLower(),
        (Format-Spread $normal), (Format-Spread $legendary), $more, $(if ($more -gt 25) { 'over 25 %' } else { 'within 25 %' }))
}
Write-Host "result: $(if ($over) { 'OVER THE LIMIT' } else { 'pass' })"
Write-Host "logs: $LogDirectory"
exit 0
