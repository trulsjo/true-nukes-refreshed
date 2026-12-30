# The forms vendor/grado-factorio-tools/scripts/pin-measure.ps1 runs at the old pin and the new
# when the tools pin moves (#77). Its shape, and what each placeholder becomes, is in that
# script's header (grado-factorio-tools#247). It reads this file from its clones of GitHub's main,
# so a change here measures nothing until it is merged.
#
# One form for each way .githooks/ and .github/workflows/ run a tools script, but the runs listed
# below; the -SelfTest of each tools script they run, of the load harness's scripts, of
# locale-check.ps1, of fetch-mods.ps1 and of pin-measure.ps1 (grado-factorio-tools#318, ruling 3);
# and each script of this repository's own that reaches into vendor/, but two (#103). What has no
# form:
# - .githooks/pre-commit's runs over the staged files. A clone's index matches HEAD, so such a run
#   reads nothing. Its lints have their -SelfTest forms, markdown-check.ps1 an -All form too, and
#   the four script lints the forms of check.yml's runs of them (Truls at triage on #103).
# - follow-pin.ps1 as the post-checkout, post-merge and post-rewrite hooks run it, on a checkout's
#   submodule, which a clone has not initialised. Its -SelfTest form stands for it.
# - check.yml's param-check.ps1 and variable-case-check.ps1 on a folder of scripts/ that no form
#   names. The step finds its folders as it runs, and a form's arguments are fixed, so a new folder
#   holding a *.ps1 needs its two forms added by hand (#104).
# - commit-check.ps1 with -ScopeFile naming commit-scopes.txt on a commit, as .githooks/commit-msg
#   and check.yml run it. The commit-check-hook and commit-check-range forms below pass none. The
#   scope file is read by the commit-check-title form alone, as body.yml runs the check on a pull
#   request's title (#106).
# - pr-body-check.ps1 with -MaxLineLength 100 (#132) and -CheckMarkdown (#218), as body.yml runs it.
#   The pr-body-check-body form below passes neither; the -SelfTest form has cases for both.
# - scripts/freeze-time.ps1 takes hours. Its reference names load-harness-lib.ps1, which a form
#   runs, so the measurement does not list it. Its timing runs are measured nowhere; its setup and
#   cleanup through the library are, by the freeze-time-cleanup form below.
# - scripts/quality-freeze.ps1 takes 10 to 15 minutes and needs the machine to itself. It uses the
#   same library as freeze-time.ps1.
# - form-check.ps1 as check.yml runs it, with no arguments, on the gates and this file. Its
#   -SelfTest form stands for it (Truls, at the review of PR #138), as "A -SelfTest form is
#   enough" (Truls, recorded on grado-factorio-tools#470).
# The windowed probes of scripts/port-probe.ps1 must run alone (docs/agents/checks.md), so its
# form runs the headless basic.
# Six forms start the game, each saying so in its comment. They and harness-lib, which reads the
# install's data folder, need FACTORIO_EXE set to the pinned 2.1.24 install (CLAUDE.md, Checks):
# unset, the harness falls back to the Steam path without a word. freeze-time-cleanup needs it too,
# and stops if it is unset.
@{
    Forms = @(
        # .githooks/commit-msg hands it the message file. check.yml runs it over the event's range,
        # with -RequireCommits on a pull request; a clone has no event, so the range here is fixed.
        # It is never empty, so the range form shows only that -RequireCommits still binds; the
        # -SelfTest checks that the flag fails an empty range.
        @{ Name = 'commit-check-selftest'; From = 'tools'; Script = 'commit-check.ps1'; Args = @('-SelfTest') }
        @{ Name = 'commit-check-hook'; From = 'tools'; Script = 'commit-check.ps1'; Args = @('{headmsg}') }
        @{ Name = 'commit-check-range'; From = 'tools'; Script = 'commit-check.ps1'; Args = @('-Range', 'HEAD~20..HEAD', '-RequireCommits') }
        # body.yml runs it on the pull request's title, with -ScopeFile (#106); a clone has no pull
        # request, so the title is fixed. Its scope is one commit-scopes.txt does not list, so the
        # refusal prints the listed scopes, and a change to how the scope file is read shows.
        @{ Name = 'commit-check-title'; From = 'tools'; Script = 'commit-check.ps1'; Args = @('-ScopeFile', 'commit-scopes.txt', '-Title', '🔧 chore(nope): measure the title check') }
        # .githooks/pre-commit runs these lints on the staged files, which no form reads (above).
        @{ Name = 'markdown-check-selftest'; From = 'tools'; Script = 'markdown-check.ps1'; Args = @('-SelfTest') }
        @{ Name = 'comment-line-check-selftest'; From = 'tools'; Script = 'comment-line-check.ps1'; Args = @('-SelfTest') }
        @{ Name = 'param-check-selftest'; From = 'tools'; Script = 'param-check.ps1'; Args = @('-SelfTest') }
        @{ Name = 'variable-case-check-selftest'; From = 'tools'; Script = 'variable-case-check.ps1'; Args = @('-SelfTest') }
        @{ Name = 'help-check-selftest'; From = 'tools'; Script = 'help-check.ps1'; Args = @('-SelfTest') }
        @{ Name = 'strict-list-check-selftest'; From = 'tools'; Script = 'strict-list-check.ps1'; Args = @('-SelfTest') }
        # Every tracked Markdown file in place of the staged ones, with no -MaxLineLength, so line
        # length is not read here. The length rule pre-commit runs with -MaxLineLength 100 is held
        # by markdown-check-selftest above, whose cases fail a prose line over a limit, pass one at
        # it and refuse a limit of 0. At 100 this run would also fail the long lines of files no
        # commit stages, which pre-commit never reads: 112 lines in 8 files on 2026-12-09,
        # README.md and the warheads docs the most. A clone's vendor/grado-factorio-tools holds
        # scripts/ alone, so each link into the submodule's docs/ fails at both pins;
        # `git grep -E '\]\([^)]*grado-factorio-tools/docs/' -- '*.md'` lists them, 9 on
        # 2026-12-09.
        @{ Name = 'markdown-check-all'; From = 'tools'; Script = 'markdown-check.ps1'; Args = @('-All') }
        # check.yml's runs over scripts/. load-check-shotgun-items makes them too, in a game run.
        @{ Name = 'help-check-path'; From = 'tools'; Script = 'help-check.ps1'; Args = @('-Path', 'scripts') }
        @{ Name = 'strict-list-check-path'; From = 'tools'; Script = 'strict-list-check.ps1'; Args = @('-Path', 'scripts') }
        # check.yml runs both on each folder under scripts/ that holds a *.ps1, found as the step
        # runs (#104). A form takes fixed arguments, so these name the two such folders on
        # 2026-12-09; a folder added later is read by the step and by no form.
        @{ Name = 'param-check-scripts'; From = 'tools'; Script = 'param-check.ps1'; Args = @('scripts') }
        @{ Name = 'param-check-scripts-tests'; From = 'tools'; Script = 'param-check.ps1'; Args = @('scripts/tests') }
        @{ Name = 'variable-case-check-scripts'; From = 'tools'; Script = 'variable-case-check.ps1'; Args = @('scripts') }
        @{ Name = 'variable-case-check-scripts-tests'; From = 'tools'; Script = 'variable-case-check.ps1'; Args = @('scripts/tests') }
        # The integrations' mod sets are fetched by it, from scripts/mod-sets.psd1, whose lanes
        # -PinFile certifies. Loopback only.
        @{ Name = 'fetch-mods-selftest'; From = 'tools'; Script = 'fetch-mods.ps1'; Args = @('-SelfTest', '-PinFile', 'scripts/mod-sets.psd1') }
        # The post-checkout, post-merge and post-rewrite hooks run it on the checkout (above).
        @{ Name = 'follow-pin-selftest'; From = 'tools'; Script = 'follow-pin.ps1'; Args = @('-SelfTest') }
        # check.yml runs both on the whole tree, with the arguments its steps give.
        @{ Name = 'line-cite-check-selftest'; From = 'tools'; Script = 'line-cite-check.ps1'; Args = @('-SelfTest') }
        @{ Name = 'line-cite-check-tree'; From = 'tools'; Script = 'line-cite-check.ps1'; Args = @('-Foreign', '\.lua:\d+: attempt to ', '-MinCitations', '2') }
        @{ Name = 'cited-commit-check-selftest'; From = 'tools'; Script = 'cited-commit-check.ps1'; Args = @('-SelfTest') }
        @{ Name = 'cited-commit-check-tree'; From = 'tools'; Script = 'cited-commit-check.ps1'; Args = @() }
        # check.yml runs it with no arguments, which no form makes (above) (#109). Without this
        # form it fails on itself, as a tools script a gate runs with no form.
        @{ Name = 'form-check-selftest'; From = 'tools'; Script = 'form-check.ps1'; Args = @('-SelfTest') }
        # body.yml runs it on a pull request's body. The body form runs once for each of the last
        # two merged pull requests, as realistic-fusion-refreshed's does: each body is one more run
        # at each pin.
        @{ Name = 'pr-body-check-selftest'; From = 'tools'; Script = 'pr-body-check.ps1'; Args = @('-SelfTest') }
        @{ Name = 'pr-body-check-body'; From = 'tools'; Script = 'pr-body-check.ps1'; Args = @('-Body', '{prbody:last-merged:2}') }
        # The nine session hooks .claude/settings.json wires, each against that file, as
        # check.yml's step runs them; each form is both that run and the hook's -SelfTest.
        @{ Name = 'ask-before-download-selftest'; From = 'tools'; Script = 'ask-before-download.ps1'; Args = @('-SelfTest', '-Settings', '.claude/settings.json') }
        @{ Name = 'refuse-python-heredoc-selftest'; From = 'tools'; Script = 'refuse-python-heredoc.ps1'; Args = @('-SelfTest', '-Settings', '.claude/settings.json') }
        @{ Name = 'refuse-backtick-substitution-selftest'; From = 'tools'; Script = 'refuse-backtick-substitution.ps1'; Args = @('-SelfTest', '-Settings', '.claude/settings.json') }
        @{ Name = 'refuse-hanging-bash-selftest'; From = 'tools'; Script = 'refuse-hanging-bash.ps1'; Args = @('-SelfTest', '-Settings', '.claude/settings.json') }
        @{ Name = 'refuse-git-hook-skip-selftest'; From = 'tools'; Script = 'refuse-git-hook-skip.ps1'; Args = @('-SelfTest', '-Settings', '.claude/settings.json') }
        @{ Name = 'refuse-git-discard-selftest'; From = 'tools'; Script = 'refuse-git-discard.ps1'; Args = @('-SelfTest', '-Settings', '.claude/settings.json') }
        @{ Name = 'refuse-cd-into-mod-cache-selftest'; From = 'tools'; Script = 'refuse-cd-into-mod-cache.ps1'; Args = @('-SelfTest', '-Settings', '.claude/settings.json') }
        @{ Name = 'refuse-pr-body-selftest'; From = 'tools'; Script = 'refuse-pr-body.ps1'; Args = @('-SelfTest', '-Settings', '.claude/settings.json') }
        @{ Name = 'warn-skipped-install-selftest'; From = 'tools'; Script = 'warn-skipped-install.ps1'; Args = @('-SelfTest', '-Settings', '.claude/settings.json') }
        # load-check.ps1 runs it, so load-check-shotgun-items runs it as load-check.ps1 does; this
        # is its -SelfTest, which builds a small mod of its own. Starts the game.
        @{ Name = 'locale-check-selftest'; From = 'tools'; Script = 'locale-check.ps1'; Args = @('-SelfTest') }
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
        # The same load with the other -Check, scripts/tests/restored-values.ps1, which holds the
        # values restored from 1.1 in the final data. Starts the game.
        @{ Name = 'load-check-restored-values'; From = 'sibling'; Script = 'scripts/load-check.ps1'; Args = @('-Check', 'scripts/tests/restored-values.ps1') }
        # Warheads alone under the recipe_category fixture, through load-harness.ps1. Starts the
        # game.
        @{ Name = 'recipe-category'; From = 'sibling'; Script = 'scripts/tests/recipe-category.ps1'; Args = @() }
        # Builds its harness with load-harness-lib.ps1 and runs ticks under --test-scenario. Starts
        # the game.
        @{ Name = 'port-probe-basic'; From = 'sibling'; Script = 'scripts/port-probe.ps1'; Args = @('-Probe', 'basic') }
    )
}
