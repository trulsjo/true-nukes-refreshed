# Checks

The checks of the mods and of the repository, the tests of the scripts, and two benches,
`freeze-time.ps1` and `quality-freeze.ps1`. `CLAUDE.md` *Checks* has the setup every run needs: the
pinned `FACTORIO_EXE`, the submodule, the commit hook and `-NoProfile`.

**A change to what a check or a test fails on, or to whether it runs, shows a run that goes red
with the change and green with it reverted, on the same input, or the other way round for a change
that stops a false failure.** A run that fails the same way without the change shows nothing:
PR #79's first evidence, `load-check.ps1` with a `-FactorioExe` that names no file, exits 1
without the new call too. **For a step of a workflow in `.github/workflows/`, the red and the green
run are runs of the workflow on GitHub, quoted by their run IDs, with what differs between
them:** each is started by a push to the pull request's branch, by an edit of its title or body
where the workflow runs on `edited` (`body.yml` alone, today), or by a throwaway commit pushed and
then removed by force-push. A push or a throwaway commit can revert the step, or break the input it
reads; an edit changes only the title or body the step reads, never the step, so a pair of edits is
a red on a broken input and a green on a sound one, not a run with the change reverted. A local copy
of the step, such as a script copying GitHub's shell wrapper, is extra evidence at most: PR #108's
first such copy left out the line that makes a pwsh step exit with its last code, and two renames of
its title gave the red and green runs on GitHub, 48391051580 and 48391181996, in about a minute
(#110). **A new assertion in a test, or a new claim that a test or form covers something, goes in
with a run in which that assertion, or the assertion behind the claim, itself goes red:** on the
code before the change where that does it, otherwise with the checked code or its input broken for
one run. A failure elsewhere in the test is not that run. PR #83's "mod folders unchanged" assertion
and PR #84's claim to cover `-Disabled`, which no assertion read, went up for review without one.

**The code before the change runs as an untracked copy beside the file it changes**, in the same
folder, so `$PSScriptRoot` and each path the copy works out from it name this checkout. That gives
the "before" when the changed file is the one the run starts. A file reached by name runs from the
working tree, as changed, unless its caller is pointed at the copy for that run:
`scripts/freeze-time.ps1` from its test, or a test from `load-check.ps1`. Write the copy as the
commit stores it, byte for byte, with `git show <commit>:<path> > <copy>`, from Git Bash or from
`pwsh` 7.6.10, as measured. `Set-Content` writes CRLF on Windows, and piped to it `pwsh` decodes
git's output first as `[Console]::OutputEncoding` says, which was IBM437 in the `pwsh` measured,
started from Git Bash. Delete the copy right after the run, before another check: the shared
`help-check.ps1` and `strict-list-check.ps1`, as `load-check.ps1` and `check.yml` run them, and
`param-check.ps1` and `variable-case-check.ps1`, as `check.yml` runs them, read every `.ps1` under
`scripts/`, the copy too, and `pre-commit`'s comment-line check reads it once it is staged.
PR #95's "before" runs were such copies, run whole or with `Get-ModState`'s source loaded from them
on a throwaway repository.

**A scratch run quoted as evidence gives its script, its command and how to get every input.** A
scratch run is one that runs code, new or edited for the run, as no commit holds it, or reads an
input as no commit holds it: a script, an inline command, a committed test on code broken for one
run, or a committed script on such an input. The inputs are the checkout and each file or piece of
code the run reads from outside it. How the code, each input and what else the result depends on are
given:

- **The code, and any file edited for the run**, with the command that runs the code, each case that
  holds for the run:
  - a new script, or an inline command: its text;
  - an edit: the file and the change;
  - an unchanged committed script: its path;
  - a committed test run on code broken for one run: both of the last two (its path, and the broken
    file and the change).
- **The checkout:**
  - a commit on `main`: the commit;
  - a commit of the pull request, its head too: its subject, in quotes, or a command that prints it,
    as *A claim offered as evidence* in the shared
    [`pr-body-convention.md`](../../vendor/grado-factorio-tools/docs/pr-body-convention.md) says;
  - a repository built for the run: the steps that build it.
- **Each file or piece of code from outside the checkout:**
  - in another repository: the repository, the commit and the path;
  - any other: its text, the command that fetches it, with the date of the fetch, or the steps that
    rebuild it;
  - one that needs access, as a private repository does, or a local path changed: the evidence says
    so too.
- **A program's version, the game's build or a setting:** given where the result depends on it.

`.github/workflows/check.yml` runs what needs no game on every pull request and push to `main`:
the commit check, the mode of each `.githooks/` file, the shared `line-cite-check.ps1` and
`cited-commit-check.ps1`, the self-test of each session hook `.claude/settings.json` wires from
`vendor/` against that file, the shared lints `param-check.ps1` and `variable-case-check.ps1` on
each folder under `scripts/` that holds a `.ps1`, found as the step runs (#104), and two of the
three scripts `load-check.ps1` runs before the game: the shared lints `strict-list-check.ps1` and
`help-check.ps1` over `scripts/`, not the test. It also runs `scripts/tests/restored-values.ps1` on
its stub dump (#118), `scripts/tests/probe-names.ps1`, which checks that `port-probe.ps1` refuses
a `-Probe` that `control.lua` does not define and starts no game (#145), and the shared
`form-check.ps1`, which fails where a tools script a gate names literally, in `.githooks/`,
`.github/workflows/` or `.claude/settings.json`, has no form in `scripts/pin-forms.psd1`; a
`-SelfTest` form is enough (#109). A name a gate builds from a variable, as `check.yml`'s `$lint`
and `$hook` loops do, is not read, and stays with review. CI checks no asset path: that needs the
game, and `load-check.ps1` does it after the load (#75).
`.github/workflows/body.yml` checks a pull request's body with the shared `pr-body-check.ps1`, which
holds each prose line to 100 characters (#132) and fails on broken Markdown (#218), and its title
with `commit-check.ps1 -Title` against `commit-scopes.txt` (#106), again whenever either is edited,
in a workflow of its own so that an edit runs no skipped `check` job in front of the last real one.
A script added to those `load-check.ps1` runs before the game, check or test, gets a step in
`check.yml` too, unless it needs a game install, as the test `scripts/tests/harness-lib.ps1` does
for the install's data folder. `scripts/tests/ci-steps.ps1`, a step itself, holds that for this
repository's own scripts: it fails on a `scripts/tests/<name>.ps1` that `load-check.ps1` names and
that is neither a step nor on its own list of scripts CI cannot run, each with its reason, and on a
listed one CI runs anyway or `load-check.ps1` no longer names. A script that needs an install goes
on that list. It does not read the shared lints `load-check.ps1` runs from `vendor/`: their steps
are kept by hand.

## `scripts/load-check.ps1`

`pwsh -NoProfile -File scripts/load-check.ps1` loads the three mods and creates a map: every
prototype validates and every `on_init` runs. It runs no ticks. `-With quality` turns on a mod that
ships with the game, and what it requires, for the load, the asset dump and the locale dumps
(#190); several are separated by commas, in quotes under `-File` where a space follows one. A
`-Check` that builds harnesses of its own, as `scripts/tests/menu-simulations.ps1` does, runs those
on base alone, but for `scripts/tests/quality-tooltips.ps1`, which turns Quality on itself. A run
without `-With` is on base alone too.

- It first runs the shared `strict-list-check.ps1 -Path scripts`, which fails on a read strict
  mode can throw on only when a command finds nothing or one: `.Count` off a command result not
  wrapped in `@()`, and `.Id` or `.Name` off any command result, since an empty array has neither.
  The fixes are `@(...)` for `.Count` and `ForEach-Object Id` or `Name` for the others. A statement
  that always outputs exactly one object ends with the comment `# strict-lists: one`, which makes
  its `.Id` and `.Name` safe; one object still has no `.Count`. Then the shared
  `help-check.ps1 -Path scripts`, which fails unless the parser reads every comment-based help
  block, on a `#Requires` line straight after a help block's `#>`, which PowerShell reads as help
  text (a blank line between is the fix), and on any script that does not parse. A help line that
  starts with a dot but is no help keyword, such as one opening with `.Count`, makes PowerShell
  drop the whole block silently. Each one's header, in `vendor/grado-factorio-tools/scripts/`,
  says what it cannot see; their fixtures and `-SelfTest` are the tools repository's (#75). Then
  `scripts/tests/harness-lib.ps1`, which builds, lists and removes a harness for the three mods with
  three of the shared library's functions, `New-LoadHarness`, `Write-HarnessModList` and
  `Remove-LoadHarness`, and fails on what each leaves wrong (see its own entry below).
- After the load, `scripts/tests/missing-assets.ps1`, as the harness's `-Check`, starts the game
  again in the same harness for a data dump, and fails if a `.png` or `.ogg` the prototypes name,
  under one of the three mods or under `__base__` or `__core__`, is not on disk, by the shared
  `Find-MissingAssets` (#73). Reading the dump, it also sees a path built by joining strings, and it
  is the only check of asset paths here (#75); a headless load opens no image or sound (#30). It
  sees only what that load of the three mods names. A path only another mod's presence loads, as
  the sprites in `warheads-refreshed/prototypes/compatibility/SchallTankPlatoon-sprites.lua`, one
  behind a setting the load leaves at its default, one in commented-out Lua, and an extension other
  than `.png` or `.ogg`, or one in upper case, are checked nowhere. The asset-path check #75
  deleted read every literal path in the Lua; Truls accepted the loss on PR #102. A `-Check` given
  `load-check.ps1` runs after it, in the same harness. When that check exits non-zero or throws,
  a `FAILED - the given check <path> ...` line names it, above the harness's last line, which
  names `missing-assets.ps1` (#146).
- Then the shared `locale-check.ps1` runs twice, with `-Prefix TN-` and with `-Prefix detonation-`,
  the detonation recipes and items (#224). Each run, in a harness of its own, starts the
  game twice for two dumps, and creates no map. It fails if a prototype whose name starts with its
  prefix would show a player something other than its name. The second runs even if the first
  fails, and either failing fails `load-check.ps1`. Neither reads any other prototype: the
  warheads' generated items, as `shotgun-shell-slug-atomic-2t`, are not checked (#73), nor are the
  test sites and test packs. Both read the English names only, and only the prototypes that the
  default startup settings make: five of the 27 fission detonations are not made at those, so a
  missing name there is found nowhere. Both get `-Nameless mod-data`, as
  `TN-nuclear-tests` is shown to no player (#115). A run of `load-check.ps1` so starts the game six
  times: the load, the asset dump and two dumps for each prefix.
- `-Check scripts/tests/shotgun-items.ps1` also requires the six generated shotgun items.
- `-Check scripts/tests/crater-transitions.ps1` also requires the crater tiles' own edges (#113):
  `nuclear-shallow`, `nuclear-crater` and `nuclear-high` each with one transition from base's
  `nuclear-ground.png` and 1.1's `to_tiles`, shallow and crater with the seven water tiles too,
  and `nuclear-deep` with none.
- `-Check scripts/tests/cloud-speed.ps1` also requires the twelve `big-`, `huge-` and
  `really-huge-uranium-explosion-*` to have the same `animation_speed` with the graphics mod on and
  off (#161). It dumps twice more, and sees nothing of how a cloud looks. Nothing runs it unless
  it is named: run it after a change to those explosions in either mod.
- `-Check scripts/tests/menu-simulations.ps1` also requires the three menu simulations as ported
  (#31): each registered with `mods` naming the two mods; in its `init`, read with its block
  comments and the line comments that start a line taken out, no `--` after code (a trailing comment
  or a string's `--` is refused, as the check reads neither), no 1.1 call and no `script.on_event`,
  which stands in for the deleted copy of the runtime; `create_entity` called once for the 20 t,
  twice for the 2 t and never for the 1 kt; and each projectile an `init` fires a projectile in the
  dump carrying the mod's trigger of that yield, `Atomic Weapon hit 20t` or `2t`. It then dumps six
  times more, each in a harness of its own with a stub it writes from
  `scripts/tests/menu-simulations-off/info.json`, which turns one of the settings the gates in
  `data.lua` read off and keeps the value the data stage reads in a `mod-data` prototype:
  `enable-menu-backgrounds`, `enable-compact-medium-atomics`, `enable-medium-atomics`, Warheads'
  `enable-big-rocket` and `enable-cannon-shell`, and `enable-large-atomics`. Each time it requires
  that value false, exactly the menu simulations the other settings allow, and each projectile those
  fire a projectile in that dump. Two settings off at once are not tried. How a menu simulation
  plays is not checked: that needs the main menu.
- `-Check scripts/tests/restored-values.ps1` also requires the values restored from 1.1 in the
  final data: `thermobaric-wave-fire`'s damage and lifetime (#117), and the damage of every
  prototype Warheads generates from the three thermobaric warheads (#118), and the
  `nuclear-test-site`'s resistances, 70 % fire with no decrease and no other (#119), and
  `allow_productivity` on the nine recipes 1.1 let productivity modules reach (#114).
  `scripts/pin-forms.psd1` runs it as a form when the tools pin moves; nothing else runs it on the
  game's dump unless it is named. Run alone with `-DumpFile <file>`, it reads that file in place of
  the game's dump and starts no game: `scripts/tests/restored-values-dump.json` is a stub dump that
  passes, which `check.yml` reads so on every pull request and push to `main`, and a copy of it
  changed by hand is a failing case.
- `-Check scripts/tests/quality-tooltips.ps1` also requires the tooltip lines that say what quality
  does (#195). It dumps twice more, in a harness of its own with Quality on, whatever `-With` says,
  and with it off, beside the stub `scripts/tests/quality-tooltips-stub/`, which adds two qualities
  and two warheads, one of them without a blast. With Quality on, the blast damage line has to be on
  each nuclear and thermobaric warhead and weapon, found by name, and the energy line on the fire
  shield, on nothing else, with the values written out in the check for every quality but
  `quality-unknown`. A land mine and the fire shield have theirs on what is placed, not on the item.
  It reads the texts from the English and the German `locale.cfg`, the mod's and the game's own,
  which the locale check does not for these lines. A full fire shield's charge divided by those
  costs has to give the counts in `SHIELD_STOPS`, in `scripts/port-probe/control.lua`. With Quality
  off nothing may have either line. It runs at the default startup settings only. Nothing runs it
  unless it is named: run it after a change to the warheads, the weapon types, the fire shield's
  charge or costs, `SHIELD_STOPS` or either locale.
- `scripts/tests/recipe-category.ps1` loads Warheads alone under a mod that sets `recipe_category`.
- `scripts/tests/harness-lib.ps1` builds, lists and removes a harness for the three mods with the
  shared library's functions, and runs no game, but reads the install's data folder for the
  bundled mods, so it needs `FACTORIO_EXE`. It was written for `scripts/pin-forms.psd1`, where it
  checks what running `load-harness-lib.ps1` as a file cannot (#78), and `load-check.ps1` runs it
  before the game.
- `scripts/tests/bundled-with.ps1` checks how `load-check.ps1` and `port-probe.ps1` read `-With`: a
  name, each form of a list, an empty string and a misspelt name (#190). It runs both on an install
  of its own making, so it starts no game and needs none. Nothing runs it unless it is named, so run
  it after a change to `-With` in either script.

**Data-stage stubs.** Model a stub on that mod, `scripts/tests/warheads-user/`, but not on its
dependency on Warheads, and have its check assert that the stub's input reached the generated
prototype. Factorio orders mods by the depth of their dependency chains, then by the natural order
of their names (<https://lua-api.factorio.com/2.1.24/auxiliary/data-lifecycle.html>).
`warheads-refreshed` has no hard dependency, so a stub that must load before it declares
`"dependencies": []` and has a name sorting before `warheads-refreshed`. A stub declaring Warheads
or `base`, or omitting `dependencies`, which gives the default `["base"]`, loads after Warheads. The
runs behind this are on #32.

## `scripts/port-probe.ps1`

`pwsh -NoProfile -File scripts/port-probe.ps1 -Probe <name>` runs one port probe under
`--test-scenario`, which gives the game a player and runs ticks. It passes on exit 0,
which needs `PROBE RESULT PASS` and, for `crateredges`, its seven stills, for `testgui` its one, and
for `factoriopedia` its three.
The script is a check: a port probe that covers a change passes before the change is merged. A FAIL
blocks the merge, and so does a windowed run's TIMEOUT, which is no verdict, until a rerun passes
(#87).

**The probes** are `testsite`, `testsite15`, `fusionsite`, `shotgunclear`, `shellslots`, `big15`,
`big2s15`, `big100`, `big1M`, `blastdamage`, `basic`, `fixture`, `fixturesite`, `californium`,
`craters`, `landfill`, `productivity`, `testcount`, `qualitysite`, `qualitydamage`,
`centrifugequality`, `sitecountdown`, `siterecycle`, `fireshield`, `blasttargets`,
`blastsurface`, `fusionsmall`, `globals`, `savedglobals`, `achieve`, `achievecheat`,
`everything`, `crateredges`, `testgui`, `factoriopedia`, `multiforcea`, `multiforceb` and
`multiforcec`. The comment above each
in `scripts/port-probe/control.lua` says what it does and what it needs to pass. The runner checks
`-Probe` against that file, the lines that start `probes.<name> =`, before it builds anything or
starts the game, and refuses a name it does not define in exact case, as `Achieve` or `BIG1M`, since
the probe mod finds a probe by its exact name (#145).
`pwsh -NoProfile -File scripts/tests/probe-names.ps1` tests that check and starts no game;
`check.yml` runs it.

- `basic` is the one for startup settings. A hashtable cannot pass through `-File`, so `-Settings`
  goes through `-Command`, from the repository root:
  `pwsh -NoProfile -Command './scripts/port-probe.ps1 -Probe basic -Settings @{ "enable-nuclear-tests" = $false }'`.
- `-With quality` turns on a mod that ships with the game, as in `load-check.ps1`, for any probe,
  and the run prints a `with:` line naming what it turned on (#190). `qualitysite`, `qualitydamage`,
  `sitecountdown`, `siterecycle` and `factoriopedia` need it, and fail saying so without it:
  `pwsh -NoProfile -File scripts/port-probe.ps1 -Probe qualitysite -With quality`. It detonates
  warheads above normal quality in both test sites. `qualitydamage` compares the damage of normal,
  uncommon and legendary blasts (#191). `centrifugequality` tries modules in the californium,
  tritium extraction and advanced kovarex recipes. Without Quality it tries only the normal
  productivity modules, in advanced californium and advanced tritium extraction (#192, #209).
  `fireshield` runs with and without Quality too: without it, it tries only normal fire shields and
  vehicles (#194). `sitecountdown` times test
  sites of each quality from warhead to blast, and `siterecycle` puts both sites through a recycler
  (#193). With Quality on, the probe mod adds a quality of its own, `tn-probe-quality`, to every
  probe's run, for `sitecountdown`.
- **What the checks leave out with Quality on.** `qualitydamage` measures the damage of a 20 t and a
  thermobaric cannon shell, a thermobaric capsule and a 100 kt projectile, at normal and legendary,
  and of the 20 t shell at uncommon too. For every other weapon and quality, the damage rests on the
  code they share. It compares reach and crater for the 20 t shell only. `centrifugequality` uses
  normal ingredients only, and `siterecycle` normal test sites. No check runs the rest. Measured on
  #171: the radiation clouds, which the game itself scales, that a better turret leaves the shell's
  quality as it is, and the harm of a thermobaric's burning ground. Measured on #210: burning ground
  draining a fire shield. Measured on #206: a save losing its quality modules. Achievements were
  only read in the code.
- `blasttargets` checks what a large blast looks for to damage, and needs no Quality (#196).
- `blastsurface` sets off blasts with the thrower on another surface and on the blast's own, and
  needs no Quality (#215).
- `fusionsmall` detonates the three 3-stage atomic warheads with big fusion weapons off (#190), and
  fails saying so with the setting on. From the repository root:
  `pwsh -NoProfile -Command './scripts/port-probe.ps1 -Probe fusionsmall -Settings @{ "enable-big-fusion-weapons" = $false }'`.
- `fixture`, `fixturesite` and `californium` each load a Continued save from
  `scripts/port-probe/fixtures/` (see its `README.md`): the first two the one with every finite
  technology researched, `californium` the one that shows #36's fix (#158).

**Windowed probes.** `achieve`, `achievecheat` and `everything` each open a game window for about a
minute, because headless runs never report achievements, and so do `multiforcea` to `multiforcec`
(#116), for about three minutes each. `crateredges` opens one too, because a headless run draws
nothing: with `-OutputDir` it keeps stills of the crater tiles' edges, each tile named in the panel
and ring stills, for a person to judge (#113); `testgui` keeps a still of the technology screen on a
tested technology, showing its trigger description (#115); and `factoriopedia` keeps one of the
Factoriopedia page of a warhead, one of the fire shield's and one of a land mine's, showing the
lines on quality (#195).

- Run them alone, with `-TestTicks 60000`: beside another Factorio window they time out without a
  PROBE line, though the code is fine.
- `achieve`, `achievecheat`, `everything`, `multiforcea` to `multiforcec`, `testgui` and
  `factoriopedia` start the game at `video-memory-usage=low`, and still stall beside a window at the
  default setting. `crateredges` starts it at the default, `all`, as its stills are for judging how
  the tiles are drawn; no run has compared its stills at `low`.
- Windowed, `-TestTicks` never reaches the game; it only sets how long the runner waits,
  `TestTicks / 60 + 300` seconds.
- Windowed runs take turns on a machine-wide lock, so a second one waits and says so, but the lock
  covers no other Factorio, headless or played by hand. A run past its deadline prints `TIMEOUT` and
  exits 2, not FAIL's 1.

**Temp directories.** However a run ends, it removes its probe-mod copy (`tnp-*`), and it removes
its load harness (`load-harness-*`) too unless `-KeepTemp` keeps it. The exceptions, as the runner's
help also says: a game the runner could not close keeps its harness directory, with its junctions
removed and a warning naming it; and a run stopped mid-build names, without removing, each new
harness that does not link its own probe-mod copy, whether it has no link yet or one to another
run's copy (#61, #62, #85).

**Keeping what the game writes.** `-OutputDir <folder>` copies the game's `script-output` folder,
a probe's screenshots and a windowed run's `probe.txt`, into a new or empty folder before the
harness goes, so a run quoted as evidence keeps its stills without an edit to the runner (#130).
A folder already holding a file is refused before anything is built. A windowed run copies while
the game still runs, as the runner kills the window, once two looks at `script-output` 2 s apart
find the same files, sizes and last write times (30 s at most). That wait cannot see a paused
write whose time did not move, a write still going on whose size and time NTFS has left stale in
the folder's entry while the file is held open (known Windows behaviour, not run here), nor a
screenshot the game has not begun to write, so a probe that takes them prints `PROBE RESULT` a
second or more after its last one, but for `testgui`, which prints it in the tick that asks for its
still, as no tick follows once the technology screen is open; the help says the rest. A throwaway
windowed probe still adds its name to the runner's windowed list.

**Its test.** `pwsh -NoProfile -File scripts/tests/probe-runner-cleanup.ps1` checks those temp
directories and the windowed lock however a run ends: a setup failure, an error closing the window,
a stop mid-build, normal runs, `-KeepTemp`, `-OutputDir`, and Ctrl+C-style stops. It points `TMP`
and `TEMP` at a scratch folder of its own, so it can only close or delete what its runs made. It
opens game windows and takes about ten minutes, so run it with no other Factorio open.
`-Only setup,throws` picks cases. Run it after any change to the runner's setup, lock, `finally`
or output copy.

## Playing by hand

The shared [`dev-launch.ps1`](../../vendor/grado-factorio-tools/scripts/dev-launch.ps1) starts the
game with its window and the three mods junctioned into a mod directory of their own (#73), for
playing the port by hand, as Truls first did under #27, through a throwaway wizard rather than
this script:

```
pwsh -NoProfile -File vendor/grado-factorio-tools/scripts/dev-launch.ps1 -FactorioExe D:\factorio-2.1\bin\x64\factorio.exe ./true-nukes-refreshed ./warheads-refreshed ./true-nukes-graphics-refreshed
```

To play with Quality on, put `-With quality` before the mods; the recycler, which it requires, comes
with it.

Unlike the checks, it runs with the player's own write-data, so saves and settings are the
player's; its header says what it guards and what it cannot see. `-Clean` removes its mod
directory, junctions first.

## `scripts/freeze-time.ps1`

A bench, not a check: it times a 15 kt blast's freeze on 2.0 with Continued against 2.1 with these
mods (#25), judges none of the times, and blocks nothing.

- It needs a 2.0 install and the Continued zips, and **takes hours**: run it only to re-measure. Its
  numbers are on #25 and #29. #29 closed the slowdown it found as a base-game change in 2.1.7, not
  a bug in the mod; the windowed 11 s stall left over is #151.
- `-Logs` remakes the table from kept session logs without the game, and
  `scripts/tests/freeze-time.ps1` checks that reading on made-up logs in seconds.
- Its wall times hold only on a machine with no other Factorio running and memory to spare. On #33
  each slowed a session without a sign in the log.
- Each session removes its timer-mod copy (`tnf-*`) and its load harness (`load-harness-*`)
  however it ends, as its help says (#63). It keeps the probe runner's exceptions: a new harness
  linked to another run's timer copy is named, not removed, as the probe runner names one linked to
  another probe-mod copy. It needs pwsh 7.2.
  `pwsh -NoProfile -File scripts/tests/freeze-time-cleanup.ps1` checks that with stand-ins: a setup
  failure, an error after the harness is built, a removal that fails under
  `$WarningPreference = 'Stop'`, and a stop mid-build on either side of the session's own junction.
  It also checks that the save-creation session's mod list disables the Continued stand-ins and the
  timer, as `-Disabled` writes it. It needs `FACTORIO_EXE` but no 2.0 install, starts no game, and
  takes under a minute. Run it after any change to `Invoke-Session`'s setup or `finally`.
  `scripts/pin-forms.psd1` runs it as a form when the tools pin moves.

## `scripts/quality-freeze.ps1`

A bench, not a check: `pwsh -NoProfile -File scripts/quality-freeze.ps1` times a normal against a
legendary 15 kt blast on 2.1 (#196), five runs each on one save with trees, enemies and a built-up
area, and says whether the legendary medians are within Truls's limit of 25 % longer. It blocks
nothing, and exits 0 over the limit too.

- It takes 10 to 15 minutes, and refuses to start beside another Factorio, which would slow it.
- It holds two times to the limit, and the result is over if either is: the freeze, as
  `freeze-time.ps1` measures it, and the time lost against 60 UPS over the whole blast. The freeze
  can be over before the heat and the blast wave have killed much, so what they kill shows in the
  time lost.
- Its map ends at 1000 tiles or so, and a legendary blast kills farther out, so on a larger
  explored map it costs more than measured here.
- Trust its verdict only roughly. The lowest and highest run beside each median lie far apart, and
  sets of runs of the same blasts have come out on both sides of the limit (#196).
