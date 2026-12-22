# Port probe fixtures

Two saves made on **Factorio 2.0.77 with True Nukes Continued 0.3.36** and Warheads Continued
0.0.21, with only `base` besides. The probes named below load them with `--test-save`, through
`scripts/port-probe.ps1`, which holds the same SHA-256 values and refuses to run a probe whose save
no longer matches. Do not resave them: the game is given a copy.

## `tn-continued-fixture.zip`

For `fixture` and `fixturesite`, which check that a Continued save keeps working on the port (#22),
against the values measured on it under #13. Every finite technology is researched. #11 says how it
was made.

SHA-256: `98ec59f472c85d11989a7a0152e678cc99de990e7482e9fdae14f626ac80cc28`.

## `tn-continued-californium.zip`

For `californium`, which checks that the port grants none of the five technologies named below on a
Continued save partway up the californium branch. `true-nukes-refreshed/migrations/0_3_0_extra.lua`
granted `californium-weapons` there until #36 deleted it (#158).

Made by hand on 2026-12-22: a new freeplay world on default map settings, with the mods' startup
settings at their defaults. `californium-processing` and every technology it requires were set
researched with `/c`, not by research, so achievements are off in this save. Read on force `player`
in 2.0.77 after the save was loaded again: `californium-processing` is researched, and
`californium-weapons`, `compact-californium-weapons`, `compact-full-fission-weapons`,
`fusion-weapons` and `compact-fusion-weapons` are not.

SHA-256: `baa4f157f31f17f2ef84dfd26ebcafe16230522317aabe75a5ae3ff49c284082`.
