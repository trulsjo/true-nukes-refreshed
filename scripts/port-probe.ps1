<#
.SYNOPSIS
    Runs one port probe on Factorio 2.1 with the three mods and the port-probe mod, under
    --test-scenario, which gives the game a player and runs ticks.

.DESCRIPTION
    Exit 0 means the probe printed PROBE RESULT PASS and the game exited 0, or, for a windowed
    probe, that the game was still running when the runner closed it. Exits 1 and 2 are below.
    Every PROBE line and any error the game logged are printed.

    The game runs in the shared load harness's isolated write-data and mod directories, so the
    player's own mods, saves and settings are neither read nor written.

    What it cannot see: the game runs headless, so no sprite, sound or light is loaded or drawn,
    achievements are never reported, and nothing about how a blast looks or how long it freezes the
    game is measured. Each probe sees only what its own PASS condition names.

    The port was proved with these probes on Factorio 2.1.24, which added --test-scenario. Set
    $env:FACTORIO_EXE to that build.

    achieve, achievecheat, everything, crateredges, testgui, factoriopedia and multiforcea to
    multiforcec are the exceptions: achievements, and the stills of the crater tiles (#113), the
    technology screen (#115) and the Factoriopedia (#195), need a real game, so each creates a new
    save in the harness's write-data directory and loads it in a window, which stays open on the
    machine for about a minute (three for the multiforce probes) while the game loads its graphics
    and runs. The runner closes the window once the probe has printed its result; the probe also
    writes its lines to script-output/probe.txt, because the game buffers stdout.

    Windowed runs take turns. Before creating its save, a windowed run takes the named mutex
    Global\tn-port-probe-windowed, which every session on the machine shares, whichever worktree
    or shell started it. The exception is a mutex an elevated shell created: a normal shell cannot
    open it, and its run stops with an UnauthorizedAccessException (exit 1) instead of waiting.
    While another run holds the mutex, the run prints that it is waiting. The mutex is released
    however the run ends, and Windows frees it if the run's process is killed. Killing only the
    run's pwsh can leave its game window open, so once a run has the lock it warns if any
    factorio.exe is already running. Headless probes take no lock.

    Every run removes its probe-mod copy, and its load harness unless -KeepTemp, however it
    ends. The one exception is a game the runner could not close: it still holds files in its
    harness directory, so that directory stays, with its junctions removed and a warning
    ("load-harness: could not remove temp directory ...") naming it. A run stopped while its
    harness is being built removes it too, where a new harness links this run's own probe-mod
    copy. A new harness with no probe-mod link yet, or one linked to another run's copy, it only
    names in a warning, as a harness that may be left (#85).

    A windowed run whose deadline passes with no PROBE RESULT line prints TIMEOUT, how long it
    waited, the last PROBE line (or that the game printed none), and how many other factorio.exe
    processes are running, and exits 2. Exit 1 is FAIL: the probe printed PROBE RESULT FAIL, the
    game exited by itself, the run errored, or one of the stills a probe must leave, crateredges's
    seven, testgui's one or factoriopedia's three, is missing or empty in script-output/<probe>/
    after the wait -OutputDir describes.

.PARAMETER Probe
    The probe's name, passed as --test-arg: testsite, testsite15, fusionsite, shotgunclear,
    shellslots, big15, big2s15, big100, big1M, blastdamage, basic, fixture, fixturesite,
    californium, craters, landfill, productivity, testcount, qualitysite, qualitydamage,
    centrifugequality, sitecountdown, siterecycle, fireshield, blasttargets, blastsurface,
    fusionsmall, globals, savedglobals; or achieve, achievecheat, everything, crateredges,
    testgui, factoriopedia, multiforcea, multiforceb and multiforcec, which run windowed. The
    comment above each probe in
    port-probe/control.lua says what it does and what it needs to pass.

    A name control.lua does not define in exact case, as Achieve, is refused, exit 1, before
    anything is built or the game started (#145). The runner reads a probe only from a line that
    starts probes.<name> =, the way each probe there is defined, so a new probe is written so too.
    A line commented out with -- is not read, nor is one written probes["<name>"] =; a line that
    starts probes.<name> = inside a --[[ ]] block comment is read, though the mod never defines it.

    fixture, fixturesite and californium load a True Nukes Continued save (port-probe/fixtures)
    with --test-save instead of a new map, after checking its SHA-256.

.PARAMETER Settings
    Startup and runtime-global settings to change, as name = value. The probe mod's
    settings-final-fixes.lua sets each one's default_value, which is what a run with no
    mod-settings.dat uses. A hashtable cannot pass through pwsh -File, which hands every argument
    over as a string, so a run with -Settings goes through -Command, as in the example.

.PARAMETER With
    Mods that ship with the game to turn on, comma-separated, as -With quality, with what they
    require. Without it the game runs on base alone. qualitysite needs quality, and fails saying so
    without it.

.PARAMETER TestTicks
    The most ticks the game runs before it gives up on the probe. A windowed run (achieve,
    achievecheat, everything, crateredges, testgui, factoriopedia, multiforcea to multiforcec) never
    passes it to the game: there it only sets how long the runner waits for a PROBE RESULT line,
    TestTicks / 60 + 300 seconds, counted from the game's start, not from the wait for the lock.
    Past that the run is a TIMEOUT.

.PARAMETER KeepTemp
    Keep the harness's temp directory, with the captured output and log.

.PARAMETER OutputDir
    A folder to copy the game's script-output folder into, with every file the probe wrote there:
    screenshots from game.take_screenshot, and a windowed run's probe.txt (#130). The folder must
    not exist, and is then created, or be empty: one holding anything is refused before the run
    builds anything, so two runs' files never mix. A headless run copies once the game has exited.
    A windowed run copies once the probe has printed PROBE RESULT, while the game still runs, since
    the runner kills the window and a file still being written would be cut short: it first waits
    until the folder's files, sizes and last write times are the same across two looks 2 s apart,
    30 s at most, unless the game has already exited by itself, when nothing can still be writing.
    That wait cannot see a paused write whose time did not move, nor a write still going on whose
    size and time the folder's entry has not caught up with, as NTFS can leave them stale while the
    file is held open (known Windows behaviour, not run here). Nor can it see a screenshot the game
    has not begun to write, so a probe that takes them prints PROBE RESULT some ticks after its
    last game.take_screenshot call, a second (60 ticks) or more; how long the game takes to begin
    one was not measured. testgui cannot: no tick follows once the technology screen is open, so
    it prints its result in the tick that asks for its still (#115). A run that errors, times out
    or is stopped before then copies nothing. A copy that fails fails the run, exit 1.

.EXAMPLE
    pwsh -File scripts/port-probe.ps1 -Probe craters

.EXAMPLE
    pwsh -File scripts/port-probe.ps1 -Probe qualitysite -With quality

.EXAMPLE
    pwsh -File scripts/port-probe.ps1 -Probe achieve -OutputDir ../scratch/achieve-output

.EXAMPLE
    pwsh -Command './scripts/port-probe.ps1 -Probe basic -Settings @{ "enable-nuclear-tests" = $false }'

    From the repository root, in PowerShell or a POSIX shell. The single quotes keep $false from
    the calling shell.
#>

# 7.2 for LinkTarget (.NET 6), which the finally reads under strict mode (#85).
#Requires -Version 7.2
[CmdletBinding()]
param(
    [Parameter(Mandatory)] [string] $Probe,
    [hashtable] $Settings = @{},
    [string[]] $With = @(),
    [int] $TestTicks = 20000,
    [switch] $KeepTemp,
    [string] $OutputDir = ''
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$With = @($With -split ',' | ForEach-Object Trim | Where-Object { $_ })
$root = Split-Path $PSScriptRoot -Parent
$lib = Join-Path $root 'vendor/grado-factorio-tools/scripts/load-harness-lib.ps1'
if (-not (Test-Path $lib)) { throw "No load harness at $lib. Run: git submodule update --init" }
. $lib

# Throws unless $Name is, in exact case, a probe $ControlFile defines on a line that starts
# probes.<name> =, since the probe mod finds a probe by its exact name with probes[arg]. A file that
# cannot be read, or defines no probe that way, refuses every name. The test is
# tests/probe-names.ps1 (#145).
function Assert-ProbeName([string] $Name, [string] $ControlFile) {
    $names = @(Get-Content -LiteralPath $ControlFile | ForEach-Object {
            if ($_ -cmatch '^probes\.(\w+)\s*=') { $Matches[1] }
        })
    if (-not $names.Count) { throw "found no probe in $ControlFile, read as lines that start probes.<name> =" }
    # Ordinal, as probes[arg] compares bytes: -cnotin compares by culture, which ignores a soft
    # hyphen, so ba<U+00AD>sic would pass as basic.
    if (-not [Linq.Enumerable]::Contains([string[]] $names, $Name, [StringComparer]::Ordinal)) {
        $message = "no probe named '$Name' in ${ControlFile}; the probes are $($names -join ', ')"
        # Said as a line of its own too, as the error view wraps a long message across lines.
        Write-Host $message
        throw $message
    }
}

# Refused here, before anything is built or the game started, so a wrong name, as Achieve for
# achieve, never loads the game's graphics before the probe mod fails to find it (#145).
Assert-ProbeName -Name $Probe -ControlFile (Join-Path $PSScriptRoot 'port-probe/control.lua')

# Refused here, before anything is built, so a refused run leaves nothing behind (#130). The path
# is resolved against PowerShell's location, which .NET's current directory need not follow.
if ($OutputDir) {
    $OutputDir = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDir)
    if (Test-Path -LiteralPath $OutputDir -PathType Leaf) { throw "-OutputDir $OutputDir is a file, not a folder" }
    if (@(Get-ChildItem -LiteralPath $OutputDir -Force -ErrorAction SilentlyContinue).Count) {
        throw "-OutputDir $OutputDir already holds files; give a new or empty folder"
    }
}

# The files under $Folder, each as its path below it, its size and its last write time, so two
# looks can be compared.
function Get-FolderState([string] $Folder) {
    if (-not (Test-Path -LiteralPath $Folder)) { return '' }
    (@(Get-ChildItem -LiteralPath $Folder -Recurse -File -Force |
            ForEach-Object { "$($_.FullName.Substring($Folder.Length))|$($_.Length)|$($_.LastWriteTimeUtc.Ticks)" }) |
        Sort-Object) -join "`n"
}

# Waits, 30 s at most, until two looks 2 s apart find the same files, sizes and write times under
# $Folder, for a game still running that may still be writing a screenshot. It cannot see a write
# the game has not begun, which is why the help asks a probe to print PROBE RESULT some ticks after
# its last screenshot. Returns whether the folder settled.
function Wait-FolderSettled([string] $Folder) {
    $until = (Get-Date).AddSeconds(30)
    $before = Get-FolderState $Folder
    do {
        Start-Sleep -Seconds 2
        $now = Get-FolderState $Folder
        $settled = $now -eq $before
        $before = $now
    } until ($settled -or (Get-Date) -ge $until)
    $settled
}

# The stills a windowed probe must leave in script-output/<probe>/, each a PNG under its name. The
# runner checks them, because game.take_screenshot returning shows only that a still was asked for
# (#113).
$stillsFor = @{
    crateredges = @('panel', 'panel-close', 'rings', 'rings-close', 'blast', 'blast-bare', 'blast-close')
    testgui = @('technology')
    factoriopedia = @('warhead', 'shield', 'mine')
}

# Whether every still in $Names is in script-output/<probe>/ and not empty, after -Settle's wait as
# Wait-FolderSettled's; it prints the stills it misses.
function Test-Still($Harness, [string[]] $Names, [switch] $Settle) {
    $folder = Join-Path $Harness.Temp "write-data/script-output/$Probe"
    if ($Settle -and -not (Wait-FolderSettled $folder)) { Write-Host "stills: script-output/$Probe still changing after 30 s" }
    $missing = @($Names | Where-Object {
            $file = Get-Item -LiteralPath (Join-Path $folder "$_.png") -ErrorAction SilentlyContinue
            -not $file -or $file.Length -eq 0
        })
    if ($missing.Count) {
        Write-Host "stills: missing or empty in script-output/${Probe}: $($missing -join ', ')"
        return $false
    }
    Write-Host "stills: all $($Names.Count) in script-output/$Probe"
    $true
}

# Copies the harness's script-output folder into -OutputDir (#130), after -Settle's wait as
# Wait-FolderSettled's.
function Copy-ScriptOutput($Harness, [switch] $Settle) {
    $source = Join-Path $Harness.Temp 'write-data/script-output'
    if ($Settle -and -not (Wait-FolderSettled $source)) {
        Write-Host "output: script-output still changing after 30 s; copying it as it is"
    }
    try {
        New-Item -ItemType Directory -Path $OutputDir -Force | Out-Null
        # New-Item -Force returns without an error and makes nothing for a path under a file, seen
        # on PowerShell 7.6.11.
        if (-not (Test-Path -LiteralPath $OutputDir -PathType Container)) { throw 'the folder could not be made' }
        $files = @(if (Test-Path -LiteralPath $source) { Get-ChildItem -LiteralPath $source -Recurse -File -Force })
        if ($files.Count) {
            Copy-Item -Path (Join-Path $source '*') -Destination $OutputDir -Recurse -Force
            Write-Host "output: copied $($files.Count) file(s) from script-output to $OutputDir"
        }
        else { Write-Host "output: the game wrote nothing to script-output, so $OutputDir is empty" }
    }
    catch {
        # Said as a line of its own too, as the error view wraps a long message across lines.
        Write-Host "output: could not copy script-output to ${OutputDir}: $_"
        throw "could not copy script-output to ${OutputDir}: $_"
    }
}

$probeCopy = Join-Path ([IO.Path]::GetTempPath()) ('tnp-' + [guid]::NewGuid().ToString('N').Substring(0, 6))
$harness = $null
$harnessesBefore = $null
$code = 1
$proc = $null
$lock = $null
$held = $false
# Everything that makes a temp directory is inside the try, so the finally removes it whatever
# fails (#61).
try {
    Copy-Item (Join-Path $PSScriptRoot 'port-probe') (Join-Path $probeCopy 'tn-port-probe') -Recurse
    $lines = foreach ($k in $Settings.Keys) {
        $v = $Settings[$k]
        $lua = if ($v -is [bool]) { "$v".ToLower() } elseif ($v -is [string]) { "`"$v`"" } else { "$v" }
        "for _, t in pairs({'bool-setting', 'string-setting', 'int-setting', 'double-setting'}) do"
        "  if data.raw[t] and data.raw[t]['$k'] then data.raw[t]['$k'].default_value = $lua end"
        "end"
    }
    ($lines -join "`n") | Set-Content (Join-Path $probeCopy 'tn-port-probe/settings-final-fixes.lua')

    # Probes that load a Continued save rather than a new map, and the saves' SHA-256.
    $saveFor = @{
        fixture     = 'tn-continued-fixture.zip'
        fixturesite = 'tn-continued-fixture.zip'
        californium = 'tn-continued-californium.zip'
    }
    $saveHash = @{
        'tn-continued-fixture.zip'     = '98ec59f472c85d11989a7a0152e678cc99de990e7482e9fdae14f626ac80cc28'
        'tn-continued-californium.zip' = 'baa4f157f31f17f2ef84dfd26ebcafe16230522317aabe75a5ae3ff49c284082'
    }
    $scenario = @('--test-scenario', 'tn-port-probe/p')
    if ($saveFor.ContainsKey($Probe)) {
        $saveName = $saveFor[$Probe]
        $fixture = Join-Path $PSScriptRoot "port-probe/fixtures/$saveName"
        $hash = (Get-FileHash $fixture -Algorithm SHA256).Hash.ToLower()
        if ($hash -ne $saveHash[$saveName]) { throw "$saveName has hash $hash, expected $($saveHash[$saveName])" }
        # The game is given a copy, so the committed fixture is never written.
        Copy-Item $fixture (Join-Path $probeCopy $saveName)
        $scenario = @('--test-save', (Join-Path $probeCopy $saveName))
    }

    $windowed = $Probe -in 'achieve', 'achievecheat', 'everything', 'crateredges', 'testgui',
        'factoriopedia', 'multiforcea', 'multiforceb', 'multiforcec'
    if ($windowed) { "return `"$Probe`"" | Set-Content (Join-Path $probeCopy 'tn-port-probe/windowed.lua') }

    $mods = @('true-nukes-refreshed', 'warheads-refreshed', 'true-nukes-graphics-refreshed' |
        ForEach-Object { Join-Path $root $_ }) + (Join-Path $probeCopy 'tn-port-probe')
    # Recorded so that finally can find this run's harness if the run is stopped while it is built.
    # ForEach-Object rather than .Name, which strict mode refuses on an empty list.
    $harnessesBefore = @(Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'load-harness-*' -ErrorAction SilentlyContinue |
        ForEach-Object Name)
    $harness = New-LoadHarness -Mods $mods -With $With
    # Printed first, so a run can be told apart from other sessions' runs while it is still going.
    Write-Host "harness: $($harness.Temp)"
    if ($harness.EnabledBundled) { Write-Host "with: $($harness.EnabledBundled -join ', ')" }
    Write-HarnessModList -Harness $harness
    if ($windowed) {
        # Windowed runs take turns (#42): side by side they load graphics slowly and can stall. The
        # Global\ name is shared by every session on the machine. WaitOne is given 2 s at a time so
        # that Ctrl+C can stop the wait. A mutex whose owner ended without releasing it goes to the
        # next WaitOne; Windows may report that as AbandonedMutexException, which still gives this
        # run the mutex. After a killed pwsh it did not on 2026-11-05: WaitOne just returned true.
        $lockName = 'Global\tn-port-probe-windowed'
        $lock = [Threading.Mutex]::new($false, $lockName)
        $waitStart = Get-Date
        $waiting = $false
        while (-not $held) {
            try { $held = $lock.WaitOne(2000) }
            catch {
                if ($_.Exception -is [Threading.AbandonedMutexException] -or
                    $_.Exception.InnerException -is [Threading.AbandonedMutexException]) {
                    $held = $true
                    Write-Host 'took over the lock from a run that ended without releasing it'
                }
                else { throw }
            }
            if (-not $held -and -not $waiting) {
                Write-Host "waiting for another windowed run to finish (lock $lockName)"
                $waiting = $true
            }
        }
        if ($waiting) { Write-Host "lock taken after $([int]((Get-Date) - $waitStart).TotalSeconds) s" }
        # A run whose pwsh was killed frees the lock but can leave its game open, and Windows does
        # not always report the mutex as abandoned then, so any game already running is named here.
        $strays = @(Get-Process -Name factorio -ErrorAction SilentlyContinue).Count
        if ($strays) { Write-Host "warning: $strays factorio.exe already running beside this windowed run" }
        # Headless runs never report achievements, so this one is a real game. --create makes a
        # new save that no /c has touched, in the harness's own write-data directory, and the game
        # loads it in a window. It never exits by itself: script.finish_test works only in a test
        # run, so the window is closed once PROBE RESULT is printed.
        $save = Join-Path $harness.Temp 'achieve.zip'
        $created = Invoke-Factorio -FactorioExe $harness.FactorioExe -ModDirectory $harness.ModDirectory `
            -Arguments @('--create', $save) -OutputDirectory $harness.Temp -Tag 'create'
        if ($created.Code -ne 0 -or -not (Test-Path $save)) {
            Get-FactorioErrorText -Result $created | Select-Object -First 30 | ForEach-Object { Write-Host $_ }
            throw "--create failed with exit $($created.Code)"
        }
        # The windowed probes but crateredges start at video-memory-usage=low.
        # With the default video-memory-usage=all, Factorio 2.1.24 estimates 1737 MB of textures for
        # these mods. On a 6 GB card, a third window open at once stalls after "Parallel sprite
        # loader initialized" and cannot be closed until the others free theirs.
        # video-memory-usage=low lets three load only when the other windows use low too: beside two
        # at the default, this one still stalls.
        # crateredges keeps the default, all: its stills are looked at for how the tiles are drawn
        # (#113), and the lock keeps it from running beside another windowed probe.
        $config = Join-Path $harness.Temp 'factorio-config.ini'
        $memory = if ($Probe -eq 'crateredges') { 'all' } else { 'low' }
        Add-Content $config "[graphics]`nvideo-memory-usage=$memory"
        $outFile = Join-Path $harness.Temp 'achieve-stdout.txt'
        $line = (@('--config', $config, '--mod-directory', $harness.ModDirectory,
                '--load-game', $save, '--disable-audio', '--window-size', '1280x720', '--disable-migration-window') |
            ForEach-Object { ConvertTo-NativeArgument $_ }) -join ' '
        $gameStart = Get-Date
        $proc = Start-Process -FilePath $harness.FactorioExe -ArgumentList $line -PassThru -NoNewWindow `
            -RedirectStandardOutput $outFile -RedirectStandardError (Join-Path $harness.Temp 'achieve-stderr.txt')  # strict-lists: one
        # The game buffers stdout, so the probe's lines are read from the file it also writes.
        $probeFile = Join-Path $harness.Temp 'write-data/script-output/probe.txt'
        $deadline = (Get-Date).AddSeconds($TestTicks / 60 + 300)
        $out = @()
        while (-not $proc.HasExited -and (Get-Date) -lt $deadline) {
            Start-Sleep -Seconds 2
            $out = @(Get-Content $probeFile -ErrorAction SilentlyContinue)
            if ($out -match '^PROBE RESULT ') { break }
        }
        # The window is closed in finally, so an error or Ctrl+C here can't leave it running.
        $exited = $proc.HasExited
        $out = @(Get-Content $probeFile -ErrorAction SilentlyContinue)
        $out | ForEach-Object { Write-Host $_ }
        Get-Content (Join-Path $harness.Temp 'write-data/factorio-current.log') -ErrorAction SilentlyContinue |
            Where-Object { $_ -match 'Error' } | Select-Object -First 30 | ForEach-Object { Write-Host $_ }
        $passed = [bool]($out -match '^PROBE RESULT PASS')
        if ($passed -and $stillsFor.ContainsKey($Probe)) { $passed = Test-Still $harness $stillsFor[$Probe] -Settle:(-not $exited) }
        if (-not $exited -and -not ($out -match '^PROBE RESULT ')) {
            # The deadline passed with no result: a slow or stalled game, not a failed assertion.
            $probeLines = @($out | Where-Object { $_ -match '^PROBE ' })
            $last = if ($probeLines.Count) { "last PROBE line: $($probeLines[-1])" } else { 'the game printed no PROBE line' }
            $others = @(Get-Process -Name factorio -ErrorAction SilentlyContinue | Where-Object Id -ne $proc.Id).Count
            Write-Host "game closed by the runner, TIMEOUT: no PROBE RESULT after $([int]((Get-Date) - $gameStart).TotalSeconds) s; $last; other factorio.exe running: $others"
            $code = 2
        }
        else {
            Write-Host "$(if ($exited) { "game exited by itself with $($proc.ExitCode)" } else { 'game closed by the runner' }), $(if ($passed) { 'PASS' } else { 'FAIL' })"
            if ($passed -and -not $exited) { $code = 0 }
        }
        # After the verdict line, so a failed copy cannot lose it, and before finally kills the
        # window, which would cut short a file still being written.
        if ($OutputDir -and ($out -match '^PROBE RESULT ')) { Copy-ScriptOutput $harness -Settle:(-not $exited) }
    }
    else {
        $result = Invoke-Factorio -FactorioExe $harness.FactorioExe -ModDirectory $harness.ModDirectory `
            -Arguments ($scenario + @('--test-arg', $Probe, '--test-ticks', "$TestTicks")) `
            -OutputDirectory $harness.Temp -Tag $Probe
        $out = Get-Content $result.OutFile
        $out | Where-Object { $_ -match '^PROBE ' } | ForEach-Object { Write-Host $_ }
        $err = Get-FactorioErrorText -Result $result
        if ($err) { Write-Host '--- error ---'; $err | Select-Object -First 30 | ForEach-Object { Write-Host $_ } }
        $passed = [bool]($out -match '^PROBE RESULT PASS')
        Write-Host "exit $($result.Code), $(if ($passed) { 'PASS' } else { 'FAIL' })"
        if ($OutputDir) { Copy-ScriptOutput $harness }
        if ($result.Code -eq 0 -and $passed) { $code = 0 }
    }
}
finally {
    try {
        # The shared Stop-LaunchedGame (#73) kills the game and waits for it to go, two minutes at
        # most, then warns; a game that exits before the kill is no error. It is given no harness:
        # that is removed below, after the lock is released. Past its two minutes the wait goes on
        # here, without limit, so the lock is never released under a window still open. A kill
        # that throws skips that wait, as before.
        if ($proc) {
            Stop-LaunchedGame -Process $proc -Label 'port-probe'
            if (-not $proc.HasExited) { $proc.WaitForExit() }
        }
    }
    finally {
        # Released only once the window is closed, so the next windowed run never overlaps this
        # one, and in a finally of its own, so an error closing the window cannot skip it. Released
        # whether or not $held was set, since Ctrl+C can land after WaitOne has taken the mutex but
        # before $held records it. In a shell that lives on, a mutex left owned would block every
        # later windowed run. ReleaseMutex throws ApplicationException if this thread does not own
        # it, as when the run never got the lock.
        try {
            if ($lock) {
                try { $lock.ReleaseMutex() }
                catch {
                    if (-not ($_.Exception -is [ApplicationException] -or
                            $_.Exception.InnerException -is [ApplicationException])) { throw }
                }
                $lock.Dispose()
            }
        }
        finally {
            # Removed in a finally of their own, so neither an error closing the window nor one
            # releasing the lock can skip them (#61). Each removal only warns if it fails, so it
            # never replaces the error that ended the run.
            # -WarningAction Continue, because a caller's $WarningPreference = 'Stop' would
            # otherwise make the warning throw and replace the run's own error.
            if (-not $harness -and $null -ne $harnessesBefore) {
                # Stopped while New-LoadHarness was building the harness, so it never returned it.
                # A new harness is this run's if it links this run's own probe-mod copy, whose
                # path no other run shares. Any other new one, with no probe-mod link yet or a
                # link to another copy, may belong to another run, so it is named, not removed
                # (#85).
                $ownLink = (Join-Path $probeCopy 'tn-port-probe').TrimEnd('\')
                $new = @(Get-ChildItem ([IO.Path]::GetTempPath()) -Directory -Filter 'load-harness-*' -ErrorAction SilentlyContinue |
                    Where-Object Name -notin $harnessesBefore)
                foreach ($dir in $new) {
                    $link = Get-Item -LiteralPath (Join-Path $dir.FullName 'mods\tn-port-probe') -Force -ErrorAction SilentlyContinue
                    if ($link -and $link.LinkType -eq 'Junction' -and "$($link.LinkTarget)".TrimEnd('\') -eq $ownLink) {
                        $harness = [pscustomobject]@{ Temp = $dir.FullName; ModDirectory = Join-Path $dir.FullName 'mods' }
                    }
                    else {
                        Write-Warning -WarningAction Continue "a load harness may be left at $($dir.FullName); unlink the junctions in its mods folder with rmdir before deleting it"
                    }
                }
            }
            if ($harness) {
                try { Remove-LoadHarness -Harness $harness -Keep:$KeepTemp }
                catch {
                    Write-Warning -WarningAction Continue "could not remove the load harness at $($harness.Temp): $_; junctions may remain in its mods folder, so unlink them with rmdir before deleting it"
                }
            }
            if (Test-Path $probeCopy) {
                try { Remove-Item $probeCopy -Recurse -Force }
                catch { Write-Warning -WarningAction Continue "could not remove the probe-mod copy at ${probeCopy}: $_" }
            }
        }
    }
}
exit $code
