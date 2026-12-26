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
| `game/` | Menus and flow, and one node per concern in a night |
| `town/` | The barangay: simulation, network, view and data |
| `world/` `visitors/` `player/` `ui/` `shaders/` | Presentation |
| `services/` | Autoloads: settings, profile, sound, controls |
| `art/` | Generators for models, textures and audio |
| `tests/` | Behaviour suites, balance models, captures and benchmarks |
| `release/` | Packaging |

[ARCHITECTURE.md](ARCHITECTURE.md) explains how the parts fit together.

## Common additions

- **A product:** a row in `data/items.gd`, a shelf slot in `world/store.gd` and a label in `art/textures.py`.
- **A neighbour:** a row in `data/people.gd` and a model from the [character generator](ART.md).
- **A clue:** a row in `data/nights.gd`, then its expression in `game/window_service.gd`.
- **A creature:** see "Beings" in [ARCHITECTURE.md](ARCHITECTURE.md).

## Working rules

- The barangay simulation is deterministic. Never use the engine clock, global randomness or nodes inside `town/sim/`. Raise `TownScore.VERSION` when a rule change would alter old recordings.
- Views read snapshots only.
- Every danger needs a warning the player can see or hear. Critical sounds need a visual alternative.
- Fix a bug together with a test that fails without the fix.
- When a change affects players, update the [changelog](../CHANGELOG.md) and any guide it touches. `python tests/docs.py` checks links, images and paths.
- Keep spoilers out of the README and the player guide.

## Package

    python release/package.py

This writes a source ZIP and a Windows folder to `build/`. With Godot's export templates installed it makes a normal export. Without them it places the exported pack beside a copy of the engine, which plays the same but is much larger. Only committed files enter the source ZIP.
