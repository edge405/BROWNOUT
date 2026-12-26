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
| `net_play` | Two game processes connected to each other, including delay, loss and a dropped line |

## Balance

    python tests/sim/run.py                window mode
    python tests/sim/town_run.py           barangay nights

These play many nights with bots of different skill. Use them to compare two versions of a rule. Bot skill is an assumption, so they do not replace playtests.

## Looking and measuring

    python tests/visual/shoot.py           contact sheet of window moments in build/sheet.png
    sh tests/visual/bench.sh               frame times at the window
    sh tests/visual/bench_town.sh          frame times in the barangay

These need a display. `shoot.py` also needs Pillow. Run benchmarks with nothing else using the graphics card.

The target is a steady 60 FPS on integrated graphics at 1280×720, Medium.
