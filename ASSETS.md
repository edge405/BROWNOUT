# Assets and credits

## Original work

Created for BROWNOUT by code in this repository. No samples, scans or photographs were used. The one outside source is the base anatomy listed below.

| Output | Generator |
| --- | --- |
| `assets/figures/*.glb`: ten neighbours, the creatures, wings and loose arms, with their clothes and hair | `art/blender/` (Blender 4.5), on the base anatomy below |
| `assets/textures/skin/*.png`, `assets/textures/skin_*.png` | `art/blender/paint.py`, `art/blender/prep.py` |
| `assets/models/tiktik_bird.glb` | `art/bird.py`, `art/glb.py` (signed distance fields) |
| `assets/textures/icons/*.png` | `art/icons.gd`, rendered from the models above |
| `assets/textures/*.png`, `assets/labels/*.png`, `assets/icon.png` | `art/textures.py`, `art/goods.py`, `art/barangay.py` |
| `assets/audio/*.wav`, including the radio waltz | `art/sounds.py`, `art/sounds_town.py`, `art/sounds_night.py`, `art/sounds_fight.py`, `art/synth.py` (synthesis) |
| Store, street, yard, goods | `world/*.gd` at runtime |
| Barangay, creature bodies, tools, window charms | `town/view/*.gd`, `world/store.gd` at runtime |
| Weapons, nests, buildings, fight effects, the third night's creatures | `watch/view/*.gd`, `watch/view/bodies/*.gd` at runtime |
| `assets/splash.png` | The title set in Anton, listed under Fonts |
| `shaders/*` | Written for this project |
| `docs/screenshots/*` | Captured from the game with `tests/visual/` |

Brands on the packaging, signs, places and people are invented. The creatures are from Filipino folklore; their designs and the story are original.

## Base anatomy

The bodies start from the realistic male and female meshes in Blender's Human Base Meshes bundle, v1.4.1, then are reshaped, rigged, painted and dressed by the scripts above.

- Source: https://download.blender.org/demo/asset-bundles/human-base-meshes/human-base-meshes-bundle-v1.4.1.zip
- Listed at: https://www.blender.org/download/demo-files/
- Authors: Blender Studio contributors, including Dan Ulrich and Julien Kaspar
- Licence: CC0 1.0, https://creativecommons.org/publicdomain/zero/1.0/
- Not used: the bundled rig, which has a different licence

## Fonts

All under the SIL Open Font License 1.1. Licence texts are in `assets/fonts/` and copied into packaged builds. Source: https://github.com/google/fonts

- Anton: Copyright 2020 The Anton Project Authors, https://github.com/googlefonts/AntonFont
- Barlow Condensed: Copyright 2017 The Barlow Project Authors, https://github.com/jpt/barlow
- Kalam: Copyright (c) 2014 Indian Type Foundry

## Engine

Godot Engine 4.8, MIT licence, https://godotengine.org. Packaged builds include `licences/GODOT.txt` with the engine licence and its third-party notices.
