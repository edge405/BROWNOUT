# Art and audio

Generated files are committed, so none of this is needed to play or to change the code.

    python -m pip install numpy scipy scikit-image Pillow

| Command | Builds |
| --- | --- |
| `python art/sculpt.py` | Neighbours and arms |
| `python art/creatures.py` | Creatures |
| `python art/textures.py` | Surfaces, packaging labels and the icon |
| `python art/sounds.py` | Store and window audio |
| `python art/sounds_town.py` | Barangay audio |

Run `godot --headless --import` afterwards.

The store, houses and street props are built at run time from `world/` and `town/view/`. Materials live in `world/materials.gd`, and skin, cloth, hair, eyes and water in `shaders/`.

## Direction

- An ordinary place first. The store should feel lived in before anything goes wrong.
- Fear comes from a familiar shape doing something slightly wrong, not from gore.
- Never hide a clue in darkness. Check every character from the counter in light, in the blackout and by flashlight.
- Brands, signs and people are invented.

Record every outside source in [ASSETS.md](../ASSETS.md) with its author, link and licence before committing it.
