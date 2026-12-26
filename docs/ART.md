# Art and audio

Generated files are committed, so none of this is needed to play or to change the code.

    python -m pip install numpy scipy scikit-image Pillow

| Command | Builds |
| --- | --- |
| `python art/bird.py` | The Tiktik |
| `python art/textures.py` | Surfaces, signs, papers and the icon |
| `python art/goods.py` | Every package in the store |
| `python art/barangay.py` | Plants, woven walls, thatch and lit windows |
| `python art/sounds.py` | Store and window audio |
| `python art/sounds_town.py` | Barangay audio |
| `godot --path . --script art/icons.gd` | Bag pictures, from the game's own models |
| `python art/sounds_night.py` | Neighbours, distant traffic and drips |
| `python art/sounds_fight.py` | Blows, warnings, creatures and drums of the night watch |

Run `godot --headless --import` afterwards.

## Figures

Every neighbour and creature is one body, reshaped. They share a topology, a skeleton, a set of expressions and one texture atlas, so an animation or an outfit made for one works on all.

You need Blender 4.5 and the base anatomy linked in [ASSETS.md](../ASSETS.md), unpacked into `build/tools/human/`.

    blender -b --factory-startup --python art/blender/prep.py
    blender -b --factory-startup --python art/blender/rig.py
    blender -b --factory-startup --python art/blender/build.py -- nena kapre
    python art/blender/paint.py nena kapre

| File | Holds |
| --- | --- |
| `art/blender/people.py` | Who exists: shape, skin, hair and clothes as numbers. Start here |
| `art/blender/body.py` | Shape controls, expressions, muzzles and stretched limbs |
| `art/blender/outfits.py`, `art/blender/wear.py` | Clothes, dropped onto the body with a cloth simulation |
| `art/blender/hair.py`, `art/blender/beasts.py` | Hair and fur cards, hooves, wings |
| `art/blender/paint.py` | Skin, painted in 3D so marks cross seams |

In the game, `figures/` poses them: `Figure` owns the skeleton and surfaces, `LimbSolver` and `Reach` place hands and feet, `Gait` walks on two legs and `Prowl` on four. The `*_fade` shaders are for things that are only partly there.

Inspect a change with `--run=visual/zoo`. Add `--strip` to film eight moments of a movement.

The store, houses and street props are built at run time from `world/` and `town/view/`. Materials live in `world/materials.gd`, and skin, cloth, hair, eyes and water in `shaders/`.

## Direction

- An ordinary place first. The store should feel lived in before anything goes wrong.
- Fear comes from a familiar shape doing something slightly wrong, not from gore.
- Never hide a clue in darkness. Check every character from the counter in light, in the blackout and by flashlight.
- Brands, signs and people are invented.

Record every outside source in [ASSETS.md](../ASSETS.md) with its author, link and licence before committing it.
