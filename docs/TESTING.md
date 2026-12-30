# Testing

    python tests/run.py                    every behaviour suite, in parallel
    python tests/run.py unit_town          one suite
    python tests/run.py flow_town@3        one part of a split suite
    python tests/docs.py                   links, images and paths in the documentation

A suite passes only if it reports success, exits cleanly and logs no script errors.

| Suite | Covers |
| --- | --- |
| `unit_*` | Rules on their own |
| `flow_*` | Real scenes driven by input events or bots |
| `flow_language` | Every page and line in each language: nothing missing, mixed or cut off |
| `net_play`, `net_watch` | Two game processes connected to each other, including delay, loss and a dropped line |

## Balance

    python tests/sim/watch_run.py average/fair/tanod/6     the night watch: skill, plan, level, how many nights
    python tests/sim/watch_run.py average/fair/tanod/6/night=1     the same on the second night, night=2 on the last; night=-1 is the endless one, crew=2 a shared one
    python tests/sim/run.py                window mode
    python tests/sim/town_run.py           barangay nights

These play many nights with bots of different skill. Use them to compare two versions of a rule. Bot skill is an assumption, so they do not replace playtests.

## Looking and measuring

    python tests/visual/watch_shoot.py dusk aso ui_bench   moments and pages of the watch
    python tests/visual/shoot.py           contact sheet of window moments in build/sheet.png
    sh tests/visual/bench.sh               frame times at the window
    sh tests/visual/bench_town.sh          frame times in the barangay

These need a display. The two `shoot` scripts also need Pillow. The rest start through the test harness:

    godot --path . --disable-vsync --script tests/harness.gd -- --run=visual/bench_watch --profile=bench --quality=0
    godot --path . --write-movie build/fight.avi --fixed-fps 30 --script tests/harness.gd -- --run=visual/watch_film --profile=film --from=150 --for=16 --seed=8

Both take `--night=1` for the second night, `--night=2` for the last, and `--boss` for its last fight. Run benchmarks with nothing else using the graphics card.

## Measured

The last night, the heaviest of the three, at 1280×720 with a crowd of creatures, on Intel Iris Xe graphics (Core i5-1135G7, 16 GB, Windows 11):

| Graphics | Average | Slowest 5 % of frames |
| --- | --- | --- |
| Low | 104 fps | 13 ms |
| Medium | 45 fps | 26 ms |

The target is a steady 30 fps or better on integrated graphics at Low. No other hardware has been measured.

## Still to be done by people

No automated check can judge how a fight feels, how the mix sounds, or whether a translation reads naturally. These need players and native speakers. Two-player modes are tested with two processes on one computer, not yet with two computers.
