# Architecture

Two games share one store. **Limang Gabi** (the window) is the original five-night story. **Ang Baryo** (the barangay) is the larger game around it. They share people, goods, sounds, bodies, menus and settings, and keep separate rules.

## The barangay in one picture

```
keys ──► TownEye ──► Cmd (8 bytes) ──► Session ──► TownSim (30 ticks a second)
                                          │             │
 HUD, bodies, sounds, props ◄── Snapshot ─┘◄── events ──┘
```

- **`town/sim/`** is the whole night with no nodes, no engine clock and no global randomness. The same seed and the same commands always give the same night. Everything below depends on that.
- **`town/net/snapshot.gd`** decides what one viewer may know. Views read nothing else, so nothing hidden can leak to the screen or the network.
- **`town/net/*_session.gd`** hides where the night comes from. `LocalSession` runs it here. `HostSession` also seats a guest. `ClientSession` receives it.
- **`town/view/`** draws a session. `TownNight` owns the parts: `TownScape` (place and weather), `TownCast` (bodies), `TownProps`, `TownSounds`, `TownEye` (first person) and `TownHud`.
- **`town/data/`** holds nights, weather, tools, upgrades, the story and every line of text.

## Bodies

`figures/` holds one skeleton for everyone. `Figure` loads a model and its surfaces, `Gait` and `Prowl` move the legs, `Reach` moves a hand towards a place. `Visitor` is a neighbour. `FigureBody` is the base for creatures in `town/view/bodies/`. Bodies only act out the state they are given and know no rules. [ART.md](ART.md) explains how the models are made.

## Beings

`town/sim/omen.gd` holds the rare nightly events, chosen by their own seeded dice so they never change anything else about a night. `OmenView` draws them.

Each file in `town/sim/beings/` extends `Being` and owns one creature's states. `TownSim.permit` limits how many hunt at once. Every catch is preceded by a cue the player can see or hear, and `unit_town` measures that gap. To add one: a `Being`, a row in `TownNights.BEINGS`, a body in `town/view/bodies/`, sounds in `TownSounds`, and lines in `TownWords`.

Some of them adapt to the player through `TownRun.habits`.

## Proof of scores

A record holds the seed, what was bought between nights, and every command (`TownTape`). `TownTape.Check` plays it again and accepts it only if the ending and score match. Boards, imported files and "Watch" all use it. Every night starts from `TownRun.settled()`, the run as a save file would return it, so playing on, loading and checking begin from identical numbers.

This proves a score is reachable by those inputs under these rules. It cannot tell a person from a program. Raise `TownScore.VERSION` whenever a rule change would make old tapes play differently.

## Local network play

ENet, no servers. The host is the only authority.

| Direction | What | How |
| --- | --- | --- |
| Guest to host | The last 8 commands, 30 times a second | Unreliable; repeats cover losses |
| Host to guest | The guest's own snapshot, 15 times a second | Unreliable, latest wins |
| Host to guest | Events, start, result | Reliable |

- The host spends one guest command per tick. Extra ones wait or merge, so sending faster never moves faster.
- The guest predicts its own steps with the same `drive` functions and fades out corrections. Everyone else is drawn about 130 ms behind.
- The seed is never sent. Packets are size-limited, decoded without objects and checked for shape. Repeated nonsense closes the connection.
- A dropped guest keeps a token and reconnects for 20 seconds. Co-op continues meanwhile; a duel ends after 25.
- Open games announce themselves by UDP broadcast on port 47986. Play uses port 47985. A typed address also works.

A trusted host is assumed: whoever hosts could modify their own copy. Shared nights therefore set no records.

## Saves

| File in `user://` | Holds |
| --- | --- |
| `settings.cfg` | Preferences, validated on load |
| `profile.json` | Window records, achievements, the story run |
| `town.json` | Barangay run, boards with tapes, papers, endings, looks |
| `padala/*.brownout` | Records to give to friends or bring in |

Unknown keys are ignored and missing ones take defaults. An unreadable file is copied to `.bad` before starting fresh.

## Tests

`python tests/run.py` runs everything in parallel. `unit_*` test rules alone. `flow_*` drive real scenes with input events or bots. `net_play` starts two game processes and compares them. `tests/sim/` holds balance models and `tests/visual/` renders scenes and measures frames.
