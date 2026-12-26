class_name RunState
extends RefCounted
## Everything that survives from one night to the next in a run, and nothing else.

const MAX_CANDLES := 3
const MAX_LOST := 3

var mode := "story"        ## story, endless, daily
var run_seed := 0
var mods: Array = []
var night := 0
var candles := MAX_CANDLES
var pesos := 0
var lost: Array = []       ## Neighbours turned away. They never come back; their faces might.
var boons: Array = []
var log: Array = []
var practice := false      ## Set once a night is replayed. Practice runs play on but set no records.
var clock := 0.0           ## Seconds played across the run.
var acc := Scoring.fresh()
var fails := {}            ## tell -> mistakes, feeds the adaptive director.
var reads := {}            ## tell -> average seconds the player needed to spot it.

static func begin(run_mode: String, seed_value: int, modifiers: Array = []) -> RunState:
	var r := RunState.new()
	r.mode = run_mode
	r.run_seed = seed_value
	r.mods = modifiers.duplicate()
	r.mods.sort()
	r.candles = r.max_candles()
	return r

static func daily_seed(date := {}) -> int:
	var d := date if not date.is_empty() else Time.get_datetime_dict_from_system(true)
	return int(d.year) * 10000 + int(d.month) * 100 + int(d.day)

func add(kind: String, extra := {}) -> int:
	var e := {k = kind, t = snappedf(clock, 0.01), night = night}
	e.merge(extra)
	log.append(e)
	return Scoring.step(acc, e)

func score() -> int:
	return int(round(acc.score * Modifiers.factor(mods)))

## "One candle" means one: no prayer, charm or flawless night adds a chance.
func max_candles() -> int:
	return 1 if "isang_kandila" in mods else MAX_CANDLES

func has(boon: String) -> bool:
	return boon in boons

## Closes a night. A missed quota earns no candle bonus, so an empty shift is worth nothing.
## A flawless night relights a candle, except in endless, where candles only burn down.
func end_night(battery: float, clean: bool, met_quota: bool) -> void:
	if clean and mode != "endless" and candles < max_candles() and met_quota:
		candles += 1
	add("night_end", {candles = candles if met_quota else 0, battery = snappedf(battery, 0.001) if met_quota else 0.0, flawless = clean and met_quota})

## Returns true when the run is over.
func harm(how: String, extra := {}) -> bool:
	if has("anting"):
		boons.erase("anting")
		var info := {how = how, blocked = true}
		info.merge(extra)
		add("harm", info)
		return false
	candles -= 1
	var e := {how = how}
	e.merge(extra)
	add("harm", e)
	return candles <= 0

func lose_neighbour(id: String) -> bool:
	if id != People.LOLA and not id in lost:
		lost.append(id)
	return lost.size() >= MAX_LOST

## The night learns what you are slow to notice. Bounded, and off in daily runs so everyone plays the same night.
func tell_weights() -> Dictionary:
	var w := {}
	if mode == "daily":
		return w
	for t: String in Nights.TELLS:
		w[t] = clampf(1.0 + 0.6 * float(fails.get(t, 0)) + clampf((float(reads.get(t, 8.0)) - 8.0) / 12.0, -0.3, 0.6), 0.6, 2.4)
	return w

func note_read(tell: String, seconds: float) -> void:
	reads[tell] = lerpf(float(reads.get(tell, seconds)), seconds, 0.4)

func note_fail(tell: String) -> void:
	fails[tell] = int(fails.get(tell, 0)) + 1

func record(reached: String) -> Dictionary:
	var r := {version = Scoring.VERSION, mode = mode, seed = run_seed, mods = mods.duplicate(), night = night, seconds = snappedf(clock, 0.01), result = reached, score = score(), streak = acc.best_streak, log = log.duplicate(true)}
	# Normalise through JSON so the seal survives a save and load.
	r = JSON.parse_string(JSON.stringify(r, "", true))
	r.seal = Scoring.seal(r)
	return r

func to_dict() -> Dictionary:
	return {mode = mode, seed = run_seed, mods = mods, night = night, candles = candles, pesos = pesos, lost = lost, boons = boons, log = log, clock = clock, fails = fails, reads = reads, practice = practice}

static func from_dict(d: Dictionary) -> RunState:
	var r := RunState.begin(d.mode, int(d.seed), d.mods)
	r.night = int(d.night)
	r.candles = clampi(int(d.candles), 1, r.max_candles())
	r.pesos = int(d.pesos)
	r.lost = d.lost
	r.boons = d.boons
	r.log = d.log
	r.clock = float(d.clock)
	r.fails = d.fails
	r.reads = d.reads
	r.practice = bool(d.get("practice", false))
	r.acc = Scoring.replay(r.log)
	return r
