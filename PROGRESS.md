# BROWNOUT • Development log

Run started 2026-12-26 13:09 (UTC+8). Deadline 2026-12-27 13:09. Branch `feature/brownout`, from `main` (tested starter). Nothing pushed.

## State

Complete and playable: story, daily and endless modes, eight endings, settings, records, achievements, checkpoints.

## Decisions

- Baseline weakness: serving was one keypress, so nothing made you look away, and the flashlight lit the counter instead of the customer. Fetching goods now turns your back on the window.
- Forward+ replaced Compatibility after measuring headroom on the Iris Xe.
- CCTV was left out: in a five-metre store, turning around is the mechanic. Online play was left out until the core is proven.
- Difficulty adapts to tells you miss, within bounds. It is off in daily runs so they stay comparable.

## Evidence (i5-1135G7, Iris Xe, Windows 11, Godot 4.8)

- `tests/run.py`: 11 jobs pass. Covers rules, reach and facing, wrong items, refusal while holding, every tell, both patience outcomes, Tiktik counters, generator, pause and restart mid-transition, five nights to an ending, loss, replay, daily determinism, damaged saves, forged scores.
- `flow_shift` plays nights 1, 3, 4 and 5 with keys only at 0.55 s reaction delays, and wins.
- Six consecutive restarts: no added nodes, no memory growth.
- Balance model, 400 runs each: novice 0% finish (typically ends night 3 or 4), average 29%, expert 97%. Serving everyone, refusing everyone and camping all fail and score nothing useful. The skill figures are assumptions, not player data.
- Frame times, busiest scene, vsync off:

| Setting | 1280x720 | 1920x1080 window |
| --- | --- | --- |
| Low | 176 FPS, p99 7 ms | 100 FPS, p99 12 ms |
| Medium (default) | 94 FPS, p99 13 ms | 54 FPS, p99 21 ms |
| High | 52 FPS, p99 22 ms | 30 FPS, p99 39 ms |

  Worst single frame when a customer spawns: 30 ms at 1080p Medium, 36 ms at 1080p High.
- Bugs found by tests and fixed: night freed inside its own signal; HUD anchors collapsing; camping earned a bonus; daily openings and story nights could be rerolled for records.
- Packaging: `release/package.py` tried a template export (none installed), then built the exported pack beside the local engine binary. That package was launched from a separate folder and rendered the title and the first customer. The source ZIP was unpacked elsewhere, imported cleanly and passed its tests.

## Unverified

- Nobody has played it by hand yet. Feel, fear, fairness and real difficulty need people.
- Audio was checked for clipping, loop seams and that cues fire, not by ear.
- Filipino lines were written without review by a native speaker.
- A template-based Windows export: no export templates are installed.

## Next

Hand playtest of night 1, then tune patience and audio mix. Install Godot 4.8 export templates and rerun `release/package.py` for a small, standard executable.
