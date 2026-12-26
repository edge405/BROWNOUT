# Architecture

Three games share one store. **The night watch** (`watch/`) is the action game behind Play. The earlier editions are **Five nights at the window** (`game/`, `core/`) and **Six nights in the village** (`town/`). They share the map, people, goods, sounds, bodies, menus and settings, and keep separate rules.

`game/main.gd` owns the menus and hands choices to one flow per game: `WatchFlow`, `TownFlow`, `LanFlow`, or its own window nights. `Curtain` covers the screen while a night is built.

## The night watch

```
keys, mouse ──► WatchEye ──► Intent ──► Battle (60 ticks a second) ──► events
                                          │                              │
   HUD, bodies, props, effects ◄──────────┴──── WatchNight ◄─────────────┘
```

- **`watch/sim/`** is the whole fight without nodes. `Battle` applies every rule, from one `Intent` per fighter per tick. The same seed and intents give the same night. Randomness comes only from `Battle.rng`.
- `Fighter` is a player: stamina, blows, guard, tools. `Beast` is anything hostile, with one subclass per kind in `watch/sim/beasts/`. `Director` decides when raids set out and what they go for. `Field` answers questions about walls and paths. `Reckoning` turns the end into a score.
- **A new night is data first.** Add it to `WatchNights.NIGHTS` with its nests, stock, creatures and boss. A new creature needs its numbers in `Bestiary`, a subclass in `Beast.make`, and a body in `BattleCast.BODIES`; `unit_watch` then checks that its blows give fair warning and that something works against it.
- **Only so many creatures attack at once.** A creature needs a token from `Battle` to start a blow, and the level sets how many there are. The others circle, flank or wait.
- **They adapt.** `Battle.memory` counts what the player leans on, and creatures change their distance, timing and choice of attack.
- **`watch/data/`** holds the numbers: creatures, weapons, buildings, charms, nights and levels.
- **`watch/view/`** draws it. `WatchNight` steps the battle, blends between ticks and turns events into light, sound and words. Nothing in `view` changes a rule.
- **Tests play it.** `WatchBot` sends the same intents a person would, at several levels of skill. Suites, balance runs and filmed footage all use it.

## The village in one picture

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

ENet, no servers. `Wire` carries small typed messages; `NetHost` and `NetGuest` hold the seats; `LanFlow` runs the menus. A night plugs in as a session.

### The watch

`WatchNight` asks a `WatchLink` for each tick instead of stepping the battle itself.

- **`WatchPeer`** (together) runs the same battle on both computers. Only each player's `Intent` crosses the network, three ticks ahead, repeated until it arrives; a tick is played when both are there. Once a second the two compare a hash. If they differ, or a guest returns, the host sends the whole battle (`BattleState`) and the guest catches up.
- **`WatchRace`** runs two separate battles with the same seed. Only news crosses the network: nests, lamp, boss, the end. Packs are counted from the news, so a lost message costs nothing.

Rules must stay deterministic: use `battle.rng`, never global randomness, and keep every value that matters in a script variable so `BattleState` copies it. `unit_shared` and `net_watch` check this.

### The earlier editions

The host is the only authority.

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
| `watch.json` | Best nights of the watch at each level |
| `town.json` | Village run, boards with tapes, papers, endings, looks |
| `padala/*.brownout` | Records to give to friends or bring in |

Unknown keys are ignored and missing ones take defaults. An unreadable file is copied to `.bad` before starting fresh.

## Tests

`python tests/run.py` runs everything in parallel. `unit_*` test rules alone. `flow_*` drive real scenes with input events or bots. `net_play` starts two game processes and compares them. `tests/sim/` holds balance models and `tests/visual/` renders scenes and measures frames.
