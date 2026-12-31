# The other mods our integrations are checked against, each with every mod it requires (#175).
#
# Read by the shared fetcher, vendor/grado-factorio-tools/scripts/fetch-mods.ps1, as its -PinFile.
# Run it from the repository root, so that .mod-cache/<set> is filled, with links to the copies in
# the store that projects share:
#
#     $fetch = 'vendor/grado-factorio-tools/scripts/fetch-mods.ps1'
#     pwsh -File $fetch -PinFile scripts/mod-sets.psd1 -Set krastorio2
#
# Never edit a mod through .mod-cache: the edit is in the store, so every project whose set links to
# that copy gets it, and a later fetch notices it only where info.json no longer gives the pinned
# version. Try a change on real copies, which -CacheDirectory <folder> gives. -Force fetches the
# whole set again, which undoes an edit made by mistake.
#
# Each version is the newest release for Factorio 2.1 on the mod portal on 2026-12-24. The required
# mods were computed from the portal's dependency lists: no-prefix and `~` entries are followed, and
# `?`, `(?)`, `!` and `+` are not. To refresh the pins, compute them again.
#
# An entry with Git is cloned at the tag 'v' + Version, seen in that repository on 2026-12-24. The
# others come from the mod portal, which needs the login Factorio stores once you sign in in the
# game, unless the store already holds the portal's copy of that version. -Force downloads it again,
# and needs the login all the same.
@{
    Sets = @{
        # The three of Bob's our code names, and what they require.
        'bobs' = @(
            @{ Name = 'bobelectronics'; Version = '3.0.1' }
            @{ Name = 'boblibrary';     Version = '3.0.2' }
            @{ Name = 'bobores';        Version = '3.0.1' }
            @{ Name = 'bobplates';      Version = '3.0.3' }
            @{ Name = 'bobwarfare';     Version = '3.0.3' }
        )
        # The rest of Bob's suite. Fetch the lane bobs-suite, not this alone.
        'bobs-rest' = @(
            @{ Name = 'bobassembly';         Version = '3.0.3' }
            @{ Name = 'bobclasses';          Version = '3.0.2' }
            @{ Name = 'bobenemies';          Version = '3.0.1' }
            @{ Name = 'bobequipment';        Version = '3.0.0' }
            @{ Name = 'bobgreenhouse';       Version = '3.0.2' }
            @{ Name = 'bobinserters';        Version = '3.0.0' }
            @{ Name = 'boblogistics';        Version = '3.0.3' }
            @{ Name = 'bobmining';           Version = '3.0.2' }
            @{ Name = 'bobmodules';          Version = '3.0.1' }
            @{ Name = 'bobpower';            Version = '3.0.2' }
            @{ Name = 'bobrevamp';           Version = '3.0.1' }
            @{ Name = 'bobtech';             Version = '3.0.1' }
            @{ Name = 'bobvehicleequipment'; Version = '3.0.1' }
        )
        'krastorio2' = @(
            @{ Name = 'flib';                      Version = '0.17.2'; Git = 'https://codeberg.org/raiguard/flib.git' }
            @{ Name = 'Krastorio2';                Version = '2.1.4'; Git = 'https://codeberg.org/raiguard/Krastorio2.git' }
            @{ Name = 'Krastorio2Assets';          Version = '2.1.0'; Git = 'https://codeberg.org/raiguard/Krastorio2Assets.git' }
            @{ Name = 'Krastorio2MenuSimulations'; Version = '2.1.0'; Git = 'https://codeberg.org/raiguard/Krastorio2MenuSimulations.git' }
        )
        # Requires Krastorio 2 and Space Age. Fetch the lane k2-spaced-out.
        'spaced-out' = @(
            @{ Name = 'k2so-assets';           Version = '1.0.7'; Git = 'https://github.com/Polka37/k2so-assets.git' }
            @{ Name = 'Krastorio2-spaced-out'; Version = '2.0.19'; Git = 'https://github.com/Polka37/Krastorio2-Spaced-Out.git' }
        )
        'spaceex' = @(
            @{ Name = 'aai-containers';                Version = '0.4.0' }
            @{ Name = 'aai-industry';                  Version = '0.7.5' }
            @{ Name = 'aai-signal-transmission';       Version = '0.6.0' }
            @{ Name = 'alien-biomes';                  Version = '0.8.1' }
            @{ Name = 'alien-biomes-graphics';         Version = '0.8.0' }
            @{ Name = 'informatron';                   Version = '0.5.0' }
            @{ Name = 'jetpack';                       Version = '0.5.1' }
            @{ Name = 'robot_attrition';               Version = '0.7.0' }
            @{ Name = 'shield-projector';              Version = '0.3.0' }
            @{ Name = 'space-exploration';             Version = '0.7.64' }
            @{ Name = 'space-exploration-graphics';    Version = '0.7.7' }
            @{ Name = 'space-exploration-graphics-2';  Version = '0.7.3' }
            @{ Name = 'space-exploration-graphics-3';  Version = '0.7.3' }
            @{ Name = 'space-exploration-graphics-4';  Version = '0.7.3' }
            @{ Name = 'space-exploration-graphics-5';  Version = '0.7.5' }
            @{ Name = 'space-exploration-postprocess'; Version = '0.7.8' }
        )
        'plutonium-energy' = @(
            @{ Name = 'PlutoniumEnergy'; Version = '1.9.2'; Git = 'https://github.com/JohnTheCoolingFan/PlutoniumEnergy.git' }
        )
        'atomic-overhaul' = @(
            @{ Name = 'Atomic_Overhaul'; Version = '1.4.3' }
        )
        # What Clowns-AngelBob-Nuclear requires of Angel's.
        'angels' = @(
            @{ Name = 'angelspetrochem';         Version = '2.1.3' }
            @{ Name = 'angelspetrochemgraphics'; Version = '2.1.0' }
            @{ Name = 'angelsrefining';          Version = '2.1.3' }
            @{ Name = 'angelsrefininggraphics';  Version = '2.1.0' }
            @{ Name = 'angelssmelting';          Version = '2.1.1' }
            @{ Name = 'angelssmeltinggraphics';  Version = '2.1.1' }
        )
        'clowns' = @(
            @{ Name = 'Clowns-Nuclear'; Version = '2.1.01' }
        )
        # Fetch the lane clowns-angels.
        'clowns-angelbob' = @(
            @{ Name = 'Clowns-AngelBob-Nuclear'; Version = '2.1.02' }
            @{ Name = 'Clowns-Processing';       Version = '2.1.01' }
        )
        'apm' = @(
            @{ Name = 'apm_lib_ldinc';           Version = '0.32.30' }
            @{ Name = 'apm_nuclear_ldinc';       Version = '0.32.31' }
            @{ Name = 'apm_resource_pack_ldinc'; Version = '0.32.30' }
        )
        # Successor of Aircraft.
        'aircraft' = @(
            @{ Name = 'Aircraft-space-age'; Version = '2.3.5'; Git = 'https://github.com/nicholasgower/Aircraft-Space-Age.git' }
        )
        # Successor of RampantArsenal.
        'rampant-arsenal' = @(
            @{ Name = 'RampantArsenalFork'; Version = '1.2.0' }
        )
        'ironclad' = @(
            @{ Name = 'aai-vehicles-ironclad'; Version = '0.8.0' }
        )
        # Successor of lightArtillery and lightArtillery-Balanced.
        'light-artillery' = @(
            @{ Name = 'snip-light-artillery'; Version = '2.3.1' }
        )
        # The three successors of Nuclear Fuel (Truls, 2026-12-24, #175).
        'nuclear-fuel-21' = @(
            @{ Name = 'nuclear-fuel-21'; Version = '1.2.6' }
        )
        'plutonium-breeding' = @(
            @{ Name = 'PlutoniumBreeding'; Version = '1.3.1' }
        )
        'bluetonium' = @(
            @{ Name = 'Bluetonium'; Version = '2.8.3' }
            @{ Name = 'Tintrifuge'; Version = '1.1.2' }
        )
    }

    # Unions of sets.
    Lanes = @{
        'bobs-suite'    = @('bobs', 'bobs-rest')
        'k2-spaced-out' = @('krastorio2', 'spaced-out')
        'clowns-angels' = @('angels', 'clowns', 'clowns-angelbob')
    }
}
