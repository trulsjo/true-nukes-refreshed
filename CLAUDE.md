# True Nukes Refreshed — agent notes

Factorio mod project. Goal: bring the **True Nukes** mod to **Factorio 2.1**. See `README.md` for
what the mod does; this file is how to work in the repo.

## State

**Ported to Factorio 2.1.24, base game (2026-11-02), and played by hand by Truls (2026-12-23,
#27).** This repository is a GitHub fork of
[True Nukes Continued](https://github.com/Daimonfire1/Factorio-True-Nukes_Continued) (Daimonfire),
which is a mostly complete port to Factorio 2.0 of the original
[True Nukes](https://github.com/More-Wrong/Factorio-True-Nukes) (BicycleEater / More-Wrong, last
released for 1.1). `main` is the Continued history up to `80d32eb` (2026-01-17); the port is
built on `port/2-1` from the spec in #18, one branch per ticket.

The tree holds three mods, each in a directory named exactly as its `info.json` `name` (#8):

- `true-nukes-refreshed/` (0.3.37) — the mod itself (`control.lua`, `data*.lua`, `prototypes/`,
  `scripts/`, `compatibility/`, `migrations/`, `menu-simulations/`, locales `en` and `de`).
- `warheads-refreshed/` (0.0.22) — the shared warhead layer True Nukes depends on.
- `true-nukes-graphics-refreshed/` (0.0.4) — optional large explosion graphics.

Until #19 they were `True-Nukes_Continued_0.3.36/`, `Warheads_Continued_0.0.21/` and
`True-Nukes-Graphics_Continued_0.0.3/`, and older issues and commits use those paths.

All three declare `"factorio_version": "2.1"` and are incompatible (`!`) with the three Continued
mods. The 2.1 data-stage breaks found by the spike (#12) are fixed (#20, #21), and so are the
runtime bugs chosen in #17 (#23, #24). A Continued save keeps its world: items, entities and
research, and `on_init` finds the test sites already built (#22). Blasts still running and crater
healing are lost, as #8 accepted. So is `optimisedNukes`, the record a blast of 100 kt or more
keeps so that `on_chunk_generated` (`true-nukes-refreshed/control.lua`) carves its crater into
chunks generated later: ground first explored after the port, next to such a crater, generates
untouched. #8 did not cover that loss; the review of #28 found it. `nuclearTests` held nothing
to lose: Continued's `testDetonation` (`true-nukes-refreshed/scripts/nuclear-test-system.lua`)
counts no test, so a Continued save starts counting from zero now that the port counts them
again (#115).

**The official `quality` mod is supported** (see *Decisions*). Port probes and a tooltip check cover
most of it; `docs/agents/checks.md` says what they leave out. Truls played it by hand on 2026-12-26
and found nothing wrong with it (#198).

Played by hand, the Continued fixture loaded and the blasts looked right (#27). **Still open from
it:** whether the windowed 11 s stall still happens. It did not appear after the one 15 kt blast
timed, which does not settle it (#151).

## Checks

Set `FACTORIO_EXE` to the pinned **2.1.24 zip install, `D:\factorio-2.1\bin\x64\factorio.exe`**,
for every run. Steam can update its install, and `port-probe.ps1` needs `--test-scenario`, which
is new in 2.1.24. All four scripts below, two checks and two benches (`GLOSSARY.md`, and the shared
one it names), run in the shared load harness's isolated directories, so the player's own mods,
saves and settings are neither read nor written. They need
`git submodule update --init`. A new worktree runs it again, since a worktree checks out its own
copy of the submodule. `git config core.hooksPath .githooks`, from *Commit messages*, is once per
clone: in a worktree it writes to the main checkout's shared `.git/config`, so it already covers
every worktree. The commands pass `-NoProfile` because the checks need nothing from a PowerShell
profile, and one started from Git Bash can print errors before the script runs. A leftover
`load-harness-*` in `%TEMP%` can hold junctions into the mods' source folders, and through a set of
`.mod-cache/` into the mod store that projects share, which a recursive
delete follows: unlink each junction in its `mods` folder with `rmdir <link>` in cmd, without
`/s`, then delete the folder (#61).

- **`pwsh -NoProfile -File scripts/load-check.ps1`** loads the three mods and creates a map.
- **`pwsh -NoProfile -File scripts/port-probe.ps1 -Probe <name>`** runs one port probe; it passes
  on exit 0, which needs `PROBE RESULT PASS` and, for `crateredges`, `testgui` and `factoriopedia`,
  their stills. `achieve`, `achievecheat`, `everything`, `crateredges`, `testgui`, `factoriopedia`
  and `multiforcea` to `multiforcec` open a game window and take `-TestTicks 60000`;
  `docs/agents/checks.md` says why.
- **`scripts/freeze-time.ps1`**, a bench, times a 15 kt blast's freeze on 2.0 against 2.1, and
  **takes hours**.
- **`pwsh -NoProfile -File scripts/quality-freeze.ps1`**, a bench too, times a normal 15 kt blast
  against a legendary one, in 10 to 15 minutes.

**Before running, changing or adding a check, read `docs/agents/checks.md`:** each script's options
and tests, the port probes, windowed runs and their lock, temp directories, and data-stage stubs.

Headless runs load no sprites, sounds or lights, and nothing here measures how a blast looks.
A claim about those needs a run with graphics.

## Decisions

**Settled by Truls** (#8, 2026-10-31, and #17): all three mods carry forward, with `Warheads` a
separate mod, under the names above and the `TN-` prefix; the target is Factorio 2.1, base game,
and Space Age comes later; the optional integrations stay dormant, untested, and are touched only
if they break a load without those mods; Continued saves survive at world level; and the fix-or-keep
list below.

**Quality** (Truls, 2026-12-24): supported, without Space Age. The rules are in the comment on #172
and in the spec, #189. Two later decisions change what #172 says. A legendary large blast may slow
the game for longer, and making it cheaper by turning buildings to wrecks without explosions was
turned down (#196, 2026-12-24). The fire shield's tooltip shows the energy each fire costs, not a
count of fires (#195, 2026-12-25).

**Still open, and Truls's to make:** whether and when this ships to the mod portal, Space Age, which
optional integrations to test or drop, and how far to diverge from Continued beyond the port.

### Left deliberately

From #17, through the spec (#18). These stay as Continued has them. Do not "fix" them without a
new decision:

- **`keep-atomic-bomb-without-changes`:** tested without `.value` in
  `true-nukes-refreshed/prototypes/nukes/data-nukes-technology.lua` and
  `data-nukes-warheads-create.lua` beside it, and a straight fix makes the default delete
  `atomic-bomb`, which would vanish from saves silently.
- **`nuke-self`:** left unchanged. `nukedSelf`
  (`true-nukes-refreshed/scripts/achievement-system.lua`) is called from `full_fireball` and
  `partial_fireball` (`true-nukes-refreshed/scripts/fireball-system.lua`), so the spec's "nothing
  calls it" was wrong. Whether a real blast unlocks it has not been measured.
- **Birdshot** (`shotgun-shell-birdshot` in
  `warheads-refreshed/prototypes/basegame-weapontype-add.lua`): no base-game warhead fits it.
- **The stray `1`** in the detonation recipe's `test-pack` result, in
  `true-nukes-refreshed/prototypes/nukes/data-nukes-buildings.lua`.
- **`on_init` in `true-nukes-refreshed/MushroomCloudInBuilt/control.lua`**, overwritten by the
  later registration.
- **`originPos` in `atomic_weapon_hit`** (`true-nukes-refreshed/control.lua`): dormant without
  Space Exploration.
- **Shotgun aiming:** no change to `force_clamp_to_max_range` or the `"position"` target type
  (`target_type` in `true-nukes-refreshed/prototypes/nukes/data-nukes-warheads-create.lua`). With
  a clear path every item hit. A shell going off on a tree in its path is the mod's design.

The fix-or-keep rule from the spec still applies to anything new: fix a bug only if the intent is
clear, the fix is a line or two, and saves are unaffected. Anything else gets a note on an issue.

## The rule that matters most here

**The open decisions above are Truls's to make.**

Do not settle any of these as a side effect of other work — no "I picked X to get started". If a
task cannot proceed without one, say so and ask. Recording options with trade-offs is welcome;
choosing between them is not.

## Factorio specifics

**Check the game's facts, never remember them:** the stages, the installed build, the per-build API
docs and the pinned build a recorded fact names are on
[`factorio-facts.md`](vendor/grado-factorio-tools/docs/factorio-facts.md), in the tools submodule
at its pin
([on GitHub](https://github.com/trulsjo/grado-factorio-tools/blob/main/docs/factorio-facts.md),
whose `main` may be ahead of the pin) (#74). This repository's own:

- **Two version breaks run through the code**: the original is **1.1**, Continued is **2.0**, and
  this project targets **2.1**. The 1.1 → 2.0 port is "mostly" done according to Truls. Where
  Continued still carries 1.1-era code, diff the 1.1 and 2.0 API pages for the call rather than
  guessing.

## Upstream material

- **Both ancestors are MIT** (`LICENSE` here is the original's; GitHub reports MIT for both repos,
  checked 2026-10-31). Keep the copyright notices, and credit **BicycleEater** (the original) and
  **Daimonfire** (the 2.0 port) wherever this project credits anyone.
- **`true-nukes-refreshed/MushroomCloudInBuilt/` is not the authors' own art.** The original README
  says the graphics and sounds come from the MushroomCloud mod by Arcitos, and each file carries
  its own licence (checked 2026-10-31): the code and the explosion pictures are MIT, one sound is
  CC BY, and five sounds are **CC BY-NC**. **NonCommercial material is acceptable in this
  project** (Truls, 2026-10-31), so those files stay: keep the project non-commercial, and credit
  Arcitos, BicycleEater, Fatmice, GowlerMusic, Robinhood76 and Innominatus.
- **Two sounds in `MushroomCloudInBuilt/sound/` are not the files MushroomCloud has under those
  names**, because MushroomCloud's two had no licence we could rely on (Truls, 2026-10-31, on #4).
  Their earlier versions stay in git history, and the count of licences above is of MushroomCloud's
  own files.
  - `radiation_ticking.ogg` is 26.88 s of *Geiger_Tick_Low.wav* by JustLaz (CC0,
    <https://freesound.org/s/616516/>). Its level is right in the game (Truls, #5).
  - `nuclear_detonation_in_vincinity_2.ogg` is a softened, compressed 16 s cut of the close-up blast
    beside it, `nuclear_detonation_close_proximity.ogg`: *Atomic Explosion and Sub Rumble.wav* by
    GowlerMusic (CC BY 4.0, <https://freesound.org/s/265459/>). Its level is right in the game
    (Truls, #162).
- When code is taken from either ancestor or another mod, name the author and the mod in the
  commit body.

## Conventions

- Default branch `main` (renamed from Continued's `master` on 2026-10-31). Commit email is set
  per-repo — do not change it.
- `CLAUDE.local.md` is personal and kept out of git by `.git/info/exclude`. Never commit it, and
  never move its contents into a tracked file.
- **Ask Truls before a session downloads a program and runs it on this machine** (#71), and say
  the same in a brief written for a subagent.
  [`ask-before-download.ps1`](vendor/grado-factorio-tools/scripts/ask-before-download.ps1), the
  shared script in the pin, is a hook in `.claude/settings.json` that refuses a package install or
  a fetched program, which Truls then runs with `!` after saying yes; its header says what it
  cannot see. It is one of nine session hooks that file wires from `vendor/`.
- **Cite our own code by symbol, never by line number** — the function, field, constant or
  prototype, with a repo-relative path. Ancestor, vanilla and third-party citations keep their line
  numbers. The reason and the rule in full are
  [`writing-agent-docs.md`](vendor/grado-factorio-tools/docs/writing-agent-docs.md)'s *Cite our own
  code by symbol, never by line number*, and `check.yml`'s `line-cite-check.ps1` fails a citation of
  our own files by line (#73, #74).

## Commit messages

[Conventional Commits](https://www.conventionalcommits.org/) with a [gitmoji](https://gitmoji.dev/)
prefix, the format the other mod projects use:

```
<emoji> <type>(<scope>): <subject>

<body>

<footer>
```

The rules are shared, in
[`vendor/grado-factorio-tools/docs/commit-convention.md`](vendor/grado-factorio-tools/docs/commit-convention.md),
the version this repository's pin checks. If the submodule is not initialised, read it at
<https://github.com/trulsjo/grado-factorio-tools/blob/main/docs/commit-convention.md>, but that
shows `main`, which may be ahead of the pin. This repository's own parts:

- **Scope vocabulary:** the mod a change is to, or the area it is in. The scopes are
  [`commit-scopes.txt`](commit-scopes.txt), which the hook below hands the check as `-ScopeFile`,
  so a scope it does not list is refused.
- **What counts as a breaking change:** anything that breaks an existing save or another mod's use
  of `Warheads`. Save compatibility breaks silently.
- **What a body names:** the Factorio API version when a change depends on one, and the author and
  mod when code is taken from elsewhere.

**A hook checks this, and it is not installed by default.** `.githooks/commit-msg` runs the shared
`commit-check.ps1` from the tools submodule on the message before the commit is written. Git tracks
neither `.git/hooks` nor a submodule's contents, so every clone opts in twice:

```
git submodule update --init
git config core.hooksPath .githooks
```

Skipping either step is loud rather than silent: the hook says the message was not checked and
lets the commit through. `commit-check.ps1 -Range origin/main..HEAD -ScopeFile commit-scopes.txt`
checks a branch's commits as the hook and CI do; without `-ScopeFile` it passes any scope.

**The same opt-in installs `.githooks/pre-commit`** (#73), which holds each file a commit stages,
whole, to the shared checks its header lists: the Markdown check and the comment-line check at 100
characters, and four lints of a script. Staging an old file holds all of it to them.

**It also installs three more hooks** (#72): `.githooks/post-checkout`, `post-merge` and
`post-rewrite` run the shared
[`follow-pin.ps1`](vendor/grado-factorio-tools/scripts/follow-pin.ps1) after a branch checkout, a
merge and a rebase. Where the pin changed, it brings `vendor/grado-factorio-tools` to the one the
new `HEAD` records if the submodule is initialised, clean and still at the old pin, and otherwise
prints why not and the command to run. A file checkout and an amend are never acted on.

## Shared tooling

**[grado-factorio-tools](https://github.com/trulsjo/grado-factorio-tools) is a pinned submodule at
`vendor/grado-factorio-tools`** (added 2026-10-31 at `36b34f7`), as in the other mod projects.
Wired in from it:

- the commit check, through the `commit-msg` hook above, and the follow-pin hooks beside it (#72);
- the session hooks `.claude/settings.json` registers (#71);
- the Markdown check, the comment-line check and four lints of a script, which
  `.githooks/pre-commit` runs on what a commit stages (#73);
- the citation checks, which `check.yml` runs, and the pull request body check and the commit
  check on its title, which `body.yml` runs (#73, #106);
- the load harness and its helpers, which `scripts/load-check.ps1`, `scripts/port-probe.ps1`,
  `scripts/freeze-time.ps1` and `scripts/quality-freeze.ps1` use, and the locale check, which
  `load-check.ps1` runs (see *Checks*).

**The mods our integrations are checked against** come from its mod-set fetcher, at the pins in
`scripts/mod-sets.psd1` (#175). It keeps one copy of each mod version from each source in a store
that projects share, `%LOCALAPPDATA%\grado-factorio-tools\mod-store`, and fills `.mod-cache/<set>`
of the directory it runs in with links to it, so run it from the repository root. A mod with no
`Git` entry comes from the mod portal, and needs the login Factorio stores unless the store already
holds that copy; `-Force` downloads it again, and needs the login all the same.
**Never edit a mod through `.mod-cache/`**: the header of `scripts/mod-sets.psd1` says why.

It also has the packer that builds the distributable zips, which stays out for now (#8), and wiring
it in is Truls's call. Bumping the pin is a deliberate commit, so a change in the tools cannot alter
this repo's checks until this repo opts in.

## Agent skills

### Issue tracker

GitHub Issues on `trulsjo/true-nukes-refreshed` (a fork; Issues turned on 2026-10-31), via the
`gh` CLI. See `docs/agents/issue-tracker.md`, a stub of the shared
[`tracker-conventions.md`](vendor/grado-factorio-tools/docs/tracker-conventions.md)
([on GitHub](https://github.com/trulsjo/grado-factorio-tools/blob/main/docs/tracker-conventions.md),
whose `main` may be ahead of the pin) (#74). Read a ticket with that page's *Read an issue*
command, which fetches its comments: a triage brief carrying Truls's decisions is in a comment where
the ticket has one.

### Code review

**Load `docs/agents/code-review.md` before running a review**: this repository's values for the
shared review procedure, and its threshold (#74).

### Triage labels

The five canonical roles, as in the other mod projects: `needs-triage`, `needs-info`,
`ready-for-agent`, `ready-for-human`, `wontfix` (created 2026-10-31, with
realistic-fusion-refreshed's colours and descriptions). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context — `GLOSSARY.md` and `docs/adr/` at the repo root, created lazily when the first term
or decision needs a home. See `docs/agents/domain.md`.

## Coding standards

- Comments: follow [docs/agents/comment-standards.md](docs/agents/comment-standards.md), the coding standard for code comments (say
  what, not how; what to keep, delete, refactor or move to an ADR).
