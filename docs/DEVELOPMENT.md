# Development

## Set up

- [Godot 4.8](https://godotengine.org/download), standard edition. The game uses GDScript and the Forward+ renderer.
- Python 3.10 or newer for the tests, asset generators and packaging.

The scripts look for the engine in the `GODOT` environment variable, then for `godot` on the `PATH`. On Windows, point `GODOT` at the console executable so that its output can be read.

    git clone https://github.com/edge405/BROWNOUT.git
    cd BROWNOUT
    godot --headless --import
    python tests/run.py

Run the import again after adding a class or an asset.

## Layout

| Folder | Holds |
| --- | --- |
| `core/` | Rules with no scene nodes: visitor plan, scoring, run state, power |
| `data/` | People, items, nights, upgrades, modifiers, messages |
| `watch/` | The night watch: rules in `watch/sim/`, numbers in `watch/data/`, everything seen and heard in `watch/view/` |
| `lang/` | All translations, and the scripts that check them |
| `game/` | Menus and flow, and one node per concern in a night |
| `town/` | The village of the earlier editions, and the map every mode shares: simulation, network, view and data |
| `world/` `visitors/` `player/` `ui/` `shaders/` | Presentation |
| `services/` | Autoloads: language, settings, controls, sound, profile |
| `art/` | Generators for models, textures and audio |
| `tests/` | Behaviour suites, balance models, captures and benchmarks |
| `release/` | Packaging |

[ARCHITECTURE.md](ARCHITECTURE.md) explains how the parts fit together.

## Common additions

For the night watch:

- **A creature:** numbers in `watch/data/bestiary.gd`, behaviour in `watch/sim/beasts/`, a body in `watch/view/bodies/`, and a row in `BattleCast.BODIES`. `unit_watch` fails if an attack gives too little warning or cannot be avoided.
- **A weapon, building or charm:** `watch/data/armory.gd`. Its name and text go in `lang/`.
- **A night:** a row in `watch/data/watch_nights.gd`.

For the earlier editions:

- **A product:** a row in `data/items.gd`, a shelf slot in `world/store.gd` and a label in `art/goods.py`.
- **A neighbour:** a row in `data/people.gd` and a model from the [character generator](ART.md).
- **A clue:** a row in `data/nights.gd`, then its expression in `game/window_service.gd`.
- **A creature:** see "Beings" in [ARCHITECTURE.md](ARCHITECTURE.md).

## Text

The night watch, menus and settings use keys: `Lang.say("KEY", {n = 3})`, with one file per language in `lang/`. Add lines with `python lang/table.py add rows.txt`, one `KEY | English | Filipino | Hiligaynon` per row.

The earlier editions keep their English in the code. `lang/earlier.json` pairs each line with its Filipino, and `python lang/earlier.py add rows.txt` adds more.

`flow_language` opens every page in every language and fails if a line is missing, does not fit, or appears in another language. Translators should read [lang/REVIEW.md](../lang/REVIEW.md).

## Working rules

- Both simulations are deterministic. Never use the engine clock, global randomness or nodes inside `watch/sim/` or `town/sim/`. Raise `TownScore.VERSION` when a rule change would alter old recordings.
- Views read snapshots only.
- Every danger needs a warning the player can see or hear. Critical sounds need a visual alternative.
- Fix a bug together with a test that fails without the fix.
- When a change affects players, update the [changelog](../CHANGELOG.md) and any guide it touches. `python tests/docs.py` checks links, images and paths.
- Keep spoilers out of the README and the player guide.

## Package

    python release/package.py

This writes the Windows ZIP, a source ZIP and their checksums to `build/`. It needs Godot's release template, either installed in the editor or as `build/.tools/templates/windows_release_x86_64.exe`. Only committed files enter the source ZIP.

## Release

1. Set `config/version` in `project.godot` and the version in `export_presets.cfg`, and add a section for it to the [changelog](../CHANGELOG.md). Update the download link in the README.
2. Run every suite. Build, then play the build from a clean folder.
3. Push a tag with the same version, such as `v4.0.0-beta.1`.

The [release workflow](../.github/workflows/release.yml) downloads the official engine, checks its checksum, runs the tests, builds and publishes. A version with a dash in it becomes a prerelease.
