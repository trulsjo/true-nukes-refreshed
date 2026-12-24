# True Nukes Refreshed

The port of the True Nukes mods to Factorio 2.1, and the scripts that check it. Its terms for
tooling are grado-factorio-tools' (`vendor/grado-factorio-tools/GLOSSARY.md`), which are
realistic-fusion-refreshed's: a term defined there means the same here, and this page adds only
what this repository needs. It differs from it in one place. **Check** is narrower here: a test
is not a check, though a check may run one.

## Language

### Checks and tests

**Check**:
A script that asserts an invariant of the mods or of the repository. It is a gate: it passes or
fails, and a failure blocks. `load-check.ps1` is one, and so is `missing-assets.ps1`, though it is
filed under `scripts/tests/`.
_Avoid_: test, for a check

**Test**:
A script whose subject is another script, which it runs or whose functions it calls, asserting what
that script does. A script that only reads other scripts, or runs fixtures as its own self-test, is
a check; `freeze-time-cleanup.ps1` and `harness-lib.ps1` are tests.
_Avoid_: check, for a test

**Assertion**:
One thing a check or a test asserts, passing or failing on its own within the run. Named apart
because "check" means the whole script.
_Avoid_: check, for one assertion

**Port probe**:
One named case that `port-probe.ps1` runs in the game, passing or failing as a whole. The script is
a check; a port probe is not a script, so it is not the family's **probe**, which asserts nothing.
_Avoid_: in-game probe; probe alone, where the runner is not the subject

### Pin moves

**Form**:
One entry of the forms file, `scripts/pin-forms.psd1`: a script and its arguments, which
`pin-measure.ps1` runs at both pins of a pin move.
_Avoid_: case or measurement, for a form

### Craters

**Empty crater tile**:
A crater tile with no water in it yet: `nuclear-crater`, `nuclear-deep` or `nuclear-shallow`. It
yields no water, and the crater's refill turns it, a step at a time, toward water.
_Avoid_: dry crater

**Fill tile**:
A crater tile partly filled with water: `nuclear-crater-shallow-fill`,
`nuclear-deep-shallow-fill` or `nuclear-deep-fill`. It yields water as base water does.
_Avoid_: filled crater, water in crater

### Blasts

**Blast flash**:
The bright burst at a nuclear blast, drawn only for players with the mushroom-cloud flash setting
on, lasting five seconds. It has a light and a sprite.

**Flash light**:
The blast flash's light.
_Avoid_: base light, flashBase

### Other mods

**Integration**:
Our code that changes what the mods do when a particular other mod is present.
_Avoid_: compatibility, for an integration

**Revived**:
Said of an integration that does what it was written to do on Factorio 2.1, shown by a check.

**Dormant**:
Said of an integration kept in the code but not tested, because neither its mod nor a successor has
a 2.1 release.

**Successor**:
A mod with a 2.1 release that fills an older mod's role and is a fork of it, or says it is based on
it. A mod that only shares its theme is not one.

### The main menu

**Menu simulation**:
One of the mod's scenes that the game plays behind its main menu, each a nuclear blast by the
Factorio logo, switched on by a startup setting. The game's own term, from `main_menu_simulations`.
_Avoid_: menu background, scene
