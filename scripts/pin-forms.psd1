# The forms vendor/grado-factorio-tools/scripts/pin-measure.ps1 runs at the old pin and the new
# when the tools pin moves (#77). Its shape, and what each placeholder becomes, is in that
# script's header (grado-factorio-tools#247). It reads this file from its clones of GitHub's main,
# so a change here measures nothing until it is merged.
#
# One form for each way .githooks/commit-msg and .github/workflows/check.yml run commit-check.ps1,
# the -SelfTest of commit-check.ps1, of the load harness's scripts and of pin-measure.ps1
# (grado-factorio-tools#318, ruling 3), and each script of this repository's own that reaches into
# vendor/, but one. The other tools scripts .githooks/ and .github/workflows/ run have no form,
# neither run as they run them nor -SelfTest: markdown-check.ps1, comment-line-check.ps1,
# param-check.ps1, variable-case-check.ps1, help-check.ps1, strict-list-check.ps1, follow-pin.ps1,
# line-cite-check.ps1, cited-commit-check.ps1, pr-body-check.ps1 and the eight session hooks. The
# one script of this repository's own:
# - scripts/freeze-time.ps1 takes hours. Its reference names load-harness-lib.ps1, which a form
#   runs, so the measurement does not list it. Its timing runs are measured nowhere; its setup and
#   cleanup through the library are, by the freeze-time-cleanup form below.
# The windowed probes of scripts/port-probe.ps1 must run alone (docs/agents/checks.md), so its
# form runs the headless basic.
# Four forms start the game. They and harness-lib, which reads the install's data folder, need
# FACTORIO_EXE set to the pinned 2.1.24 install (CLAUDE.md, Checks): unset, the harness falls back
# to the Steam path without a word. freeze-time-cleanup needs it too, and stops if it is unset.
@{
    Forms = @(
        # .githooks/commit-msg hands it the message file. check.yml runs it over the event's range,
        # with -RequireCommits on a pull request; a clone has no event, so the range here is fixed.
        # It is never empty, so the range form shows only that -RequireCommits still binds; the
        # -SelfTest checks that the flag fails an empty range.
        @{ Name = 'commit-check-selftest'; From = 'tools'; Script = 'commit-check.ps1'; Args = @('-SelfTest') }
        @{ Name = 'commit-check-hook'; From = 'tools'; Script = 'commit-check.ps1'; Args = @('{headmsg}') }
        @{ Name = 'commit-check-range'; From = 'tools'; Script = 'commit-check.ps1'; Args = @('-Range', 'HEAD~20..HEAD', '-RequireCommits') }
        # scripts/load-check.ps1 and scripts/tests/recipe-category.ps1 run it. Starts the game.
        @{ Name = 'load-harness-selftest'; From = 'tools'; Script = 'load-harness.ps1'; Args = @('-SelfTest') }
        # load-harness-lib.ps1 has no -SelfTest. Run as a file it only defines its functions and
        # exits 0 with a broken body or a dot-source gone, so this form proves no more than that it
        # parses; harness-lib below checks three of its functions, and the game forms run more.
        @{ Name = 'load-harness-lib'; From = 'tools'; Script = 'load-harness-lib.ps1'; Args = @() }
        # load-harness-lib.ps1 dot-sources both.
        @{ Name = 'mod-info-selftest'; From = 'tools'; Script = 'mod-info.ps1'; Args = @('-SelfTest') }
        @{ Name = 'self-test-halves-selftest'; From = 'tools'; Script = 'self-test-halves.ps1'; Args = @('-SelfTest') }
        # The script that reads this file. Its -SelfTest also covers breaking-lib.ps1, which it
        # dot-sources and which has none.
        @{ Name = 'pin-measure-selftest'; From = 'tools'; Script = 'pin-measure.ps1'; Args = @('-SelfTest') }
        # New-LoadHarness, Write-HarnessModList without -Disabled and Remove-LoadHarness, each
        # checked for what it leaves. Invoke-Factorio and Get-FactorioErrorText run only in the
        # game forms; -Disabled is checked by freeze-time-cleanup. Runs no game.
        @{ Name = 'harness-lib'; From = 'sibling'; Script = 'scripts/tests/harness-lib.ps1'; Args = @() }
        # freeze-time.ps1's setup and cleanup, through stand-ins: New-LoadHarness on a junctioned
        # mod directory and a failing install; Write-HarnessModList with -Disabled, which no other
        # form passes, its mod-list.json checked for the mods it disables; and Remove-LoadHarness
        # and Remove-TempDirectory however a session ends, Ctrl+C-style stops mid-build included.
        # Every case ends before Invoke-Factorio, so it starts no game, and freeze-time.ps1's
        # timing runs stay unmeasured. Its ok lines name no temp directory, so two runs at one pin
        # print the same.
        @{ Name = 'freeze-time-cleanup'; From = 'sibling'; Script = 'scripts/tests/freeze-time-cleanup.ps1'; Args = @() }
        # load-check.ps1 loads the three mods through load-harness.ps1, after three scripts that
        # run no game: the tools' strict-list-check.ps1 and help-check.ps1 over scripts/, and the
        # test harness-lib.ps1, which keeps its own form above so the table shows it apart. Its
        # -Check, scripts/tests/shotgun-items.ps1, dot-sources load-harness-lib.ps1, so one form
        # stands for both. Starts the game.
        @{ Name = 'load-check-shotgun-items'; From = 'sibling'; Script = 'scripts/load-check.ps1'; Args = @('-Check', 'scripts/tests/shotgun-items.ps1') }
        # Warheads alone under the recipe_category fixture, through load-harness.ps1. Starts the
        # game.
        @{ Name = 'recipe-category'; From = 'sibling'; Script = 'scripts/tests/recipe-category.ps1'; Args = @() }
        # Builds its harness with load-harness-lib.ps1 and runs ticks under --test-scenario. Starts
        # the game.
        @{ Name = 'port-probe-basic'; From = 'sibling'; Script = 'scripts/port-probe.ps1'; Args = @('-Probe', 'basic') }
    )
}
