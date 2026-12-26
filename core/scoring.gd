class_name Scoring
extends RefCounted
## Score is never stored on its own: it is always the replay of an append-only event log.
## The same replay validates records, so an online board could verify entries server-side.

const VERSION := 1
const MAX_MULT := 5.0

static func fresh() -> Dictionary:
	return {score = 0.0, streak = 0, best_streak = 0}

static func multiplier(streak: int) -> float:
	return minf(1.0 + floorf(streak / 2.0) * 0.5, MAX_MULT)

## Events: {k = kind, t = run seconds, q = 0..1 patience left, ...}. Returns the points gained.
static func step(acc: Dictionary, e: Dictionary) -> int:
	var before: float = acc.score
	var m := multiplier(acc.streak)
	var q := clampf(float(e.get("q", 0.0)), 0.0, 1.0)
	match e.k:
		"served":
			acc.score += (100.0 + 100.0 * q + 40.0 * (int(e.get("n", 1)) - 1)) * m
			acc.streak += 1
		"caught_out":       # impostor refused
			acc.score += (120.0 + 130.0 * q) * m
			acc.streak += 1
		"warded":           # Tiktik driven off
			acc.score += 60.0 * m
		"turned_away":      # neighbour refused
			acc.score -= 150.0
			acc.streak = 0
		"walked_off", "harm":
			acc.score -= 50.0
			acc.streak = 0
		"wrong_item":
			acc.score -= 15.0
		"night_end":
			acc.score += 250.0 * int(e.get("candles", 0)) + 200.0 * clampf(float(e.get("battery", 0.0)), 0.0, 1.0)
			if e.get("flawless", false):
				acc.score += 500.0
	acc.score = maxf(acc.score, 0.0)
	acc.best_streak = maxi(acc.best_streak, acc.streak)
	return int(round(acc.score - before))

static func replay(log: Array) -> Dictionary:
	var acc := fresh()
	for e: Dictionary in log:
		step(acc, e)
	return acc

static func total(log: Array, mods: Array) -> int:
	return int(round(replay(log).score * Modifiers.factor(mods)))

const RANKS := [["S", 1.0], ["A", 0.62], ["B", 0.38], ["C", 0.18], ["D", 0.0]]

static func rank(points: float, config: Dictionary) -> String:
	for r: Array in RANKS:
		if points >= float(config.par) * r[1]:
			return r[0]
	return "D"

static func seal(record: Dictionary) -> String:
	var copy := record.duplicate(true)
	copy.erase("seal")
	return JSON.stringify(copy, "", true).sha256_text()

## Returns "" when a record is internally consistent, otherwise the reason it is rejected.
## This catches corruption and casual edits. It cannot stop a determined cheater offline.
static func reject_reason(r: Dictionary) -> String:
	for key in ["version", "mode", "seed", "mods", "log", "score", "seal"]:
		if not r.has(key):
			return "missing " + key
	if int(r.version) != VERSION:
		return "version"
	if seal(r) != r.seal:
		return "seal"
	if total(r.log, r.mods) != int(r.score):
		return "score"
	var last_t := -1.0
	var last_visit := -100.0
	var seen := {}
	for e: Dictionary in r.log:
		if float(e.t) < last_t:
			return "time runs backwards"
		last_t = float(e.t)
		if e.k in ["served", "caught_out", "turned_away"]:
			if float(e.t) - last_visit < 1.5:
				return "impossibly fast"
			last_visit = float(e.t)
			var id := "%d:%d" % [int(e.get("night", 0)), int(e.get("i", -1))]
			if seen.has(id):
				return "visit counted twice"
			seen[id] = true
	if r.mode == "daily":
		return _check_daily(r)
	return ""

## Daily visitors are a pure function of the seed and prior outcomes, so they can be re-derived.
static func _check_daily(r: Dictionary) -> String:
	var plan := NightPlan.new(int(r.seed), 0, Nights.daily())
	var served: Array = []
	var lost: Array = []
	for e: Dictionary in r.log:
		if not e.has("i"):
			continue
		var v := plan.visit(int(e.i), served, lost)
		if v.person != e.get("who", "") or (e.k == "caught_out") == v.is_human() and e.k in ["served", "caught_out", "turned_away"]:
			return "visitor mismatch"
		if e.k == "served" or (e.k == "harm" and e.get("how", "") == "sold"):
			served.append(v.person)
		if e.k == "turned_away":
			lost.append(v.person)
	return ""
