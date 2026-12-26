# BROWNOUT • Development log

Run started 2026-12-26 13:09 (UTC+8). Deadline 2026-12-27 13:09. Branch `feature/brownout`, from `main` (tested starter). `main` and `feature/brownout` are on GitHub.

## State

Version 2.0.0. The original window game (story, daily, endless; eight endings) is unchanged in play. **Ang Baryo** adds the barangay around it: a six-night campaign with 17 endings, weekly and custom nightmares, evening shop, papers, boards, replays, cosmetics, and two-player local network play (co-op, or storekeeper versus aswang).

## Roadmap

| Area | Built | Left |
| --- | --- | --- |
| World | Streets, hall, chapel, old house, court, grove, doors, hiding places, fuse box, generator, three weathers, neighbours with routines, 16 paper sites, two rare events | - |
| Creatures | Kapre, White Lady, Tiktik, Tikbalang, Manananggal, Aswang, each with its own warning and answer | Tuning from real players |
| Survival | Bag, durability, deliveries, bills, repairs, planks, CCTV, store upgrades | - |
| Competition | Skill review, modifiers, seeds, replay-verified scores, boards, exchange files, achievements | Online boards need a server, which needs approval |
| Multiplayer | Co-op and versus over LAN, authoritative host, prediction, rejoin | Test on two real computers |
| Story | Papers, trust, acts, 17 endings | Native review of the Filipino |

## Decisions

- One deterministic simulation (30 Hz, seeded, 8-byte commands) serves solo, host, bots, replays and score checks. Views only read snapshots. See `docs/ARCHITECTURE.md`.
- The campaign was too harsh for average play. The first catch by each danger now only warns, dawn relights a candle, and May Gabay eases it further.
- CCTV, rejected for the five-metre store, earns its place now that threats approach from outside.
- Tried and dropped: keeping a fed aswang away twice as long. On the same 20 average runs, finishes went from 1 to 2 and catches from 75 to 78, so it changed nothing worth keeping. Instead, losing the campaign now offers May Gabay, the guided mode.
- Scores are proven by replaying the recorded commands, not by trusting the saved number.

## Evidence (i5-1135G7, Iris Xe, Windows 11, Godot 4.8)

- `python tests/run.py`: 25 jobs, all pass. Barangay rules 277 checks, tapes 33, menus 46, keyboard-only play 60.
- `flow_keys` drives the barangay with real key events: shelves, wrong item, sale, refusal, bag, doors, planks, hiding, generator timing, fuse, CCTV, running, pause mid-stride, repeated restarts. It also checks that fixed things can be aimed at from where a player can stand (shelves, doors, hiding places, homes, papers, rites, cameras).
- Bug it found: each barangay night without CCTV left one unused monitor mesh in memory. Fixed; 12 restarts now add no nodes.
- Omens (`town/sim/omen.gd`): a procession of the dead and a santelmo, at most one a night from the second night. 16 rule checks, rendered from the counter and the road, and seen by a guest over the network. With the procession on screen at 1280x720: Low 150, Medium 81, High 59 FPS, worst frame 21 ms.
- Two unreliable network checks were fixed. The host could read the guest's report while it was still being written, and one check depended on how often two bots happened to meet. It now checks, tick by tick, that the guest sees the other side exactly when the host's rules allow it. All ticks agree in every mode.
- Text messages no longer cover long hints.
- Network: two game processes on one computer at 4x speed. Median prediction error 0.000 m, p95 at most 0.07 m. A line with delay, jitter and 6% loss, a drop-out and a rejoin also pass.
- Balance, bots only. Campaign, 10 runs each: expert finishes 7, average and novice mostly fall on nights 3 to 5 and never finish. With May Gabay, novice and average each finish 2 of 5. Versus, 20 matches each: keeper wins 7 (novice), 15 (average), 9 (expert); a keeper who only hides wins none.
- Frame rate in the barangay at 1280x720: Low 193, Medium 108, High 76. Medium in a 1080p window: 61. Longest frame 13 to 26 ms, down from 40 to 50 before people models were cached.
- Window mode at 1280x720: Low 192, Medium 103, High 62.
- Packaging: the build was launched from a fresh folder in barangay and window modes, rendered, and logged no errors. The source ZIP was unpacked elsewhere, imported from nothing and passed five test jobs. The executable is the local engine binary beside the exported pack.

## Unverified

- Nobody has played it by hand. Feel, fear and real difficulty need people; bot skill levels are assumptions.
- Audio was checked for clipping, loop seams and cues firing, not by ear.
- Filipino lines have had no native review.
- Network play between two separate computers, and through a real Wi-Fi network or firewall.
- A template-based Windows export: no export templates are installed.

## Next

A hand playtest of the campaign's first three nights. Bot numbers cannot settle pacing any further.
