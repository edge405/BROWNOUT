# Assets and credits

## Original work

Created for BROWNOUT by code in this repository. No third-party packs, samples, scans or photographs were used.

| Output | Generator |
| --- | --- |
| `assets/models/*.glb`: ten neighbours, the Tiktik, three arm rigs | `art/sculpt.py`, `art/glb.py` (signed distance fields) |
| `assets/textures/*.png`, `assets/labels/*.png`, `assets/icon.png` | `art/textures.py` |
| `assets/audio/*.wav`, including the radio waltz | `art/sounds.py` (synthesis) |
| Store, street, yard, goods | `world/*.gd` at runtime |
| `shaders/*` | Written for this project |

Brands on the packaging are invented.

## Fonts

All under the SIL Open Font License 1.1. Licence texts are in `assets/fonts/` and copied into packaged builds. Source: https://github.com/google/fonts

- Anton: Copyright 2020 The Anton Project Authors, https://github.com/googlefonts/AntonFont
- Barlow Condensed: Copyright 2017 The Barlow Project Authors, https://github.com/jpt/barlow
- Kalam: Copyright (c) 2014 Indian Type Foundry

## Engine

Godot Engine 4.8, MIT licence, https://godotengine.org. Packaged builds include `GODOT_LICENSES.txt` with the engine licence and its third-party notices.
