class_name TownScore
extends RefCounted
## Points for the barangay. As in the story, the score is always a replay of the event log.

const VERSION := 3         ## 2: omens. 3: a night must be paid for.

static func fresh() -> Dictionary:
	return {score = 0.0, streak = 0, best_streak = 0, tricks = {}}

const FLAT := {"delivered": 220.0, "evidence": 160.0, "saved": 260.0, "repaired": 150.0, "banished": 220.0, "warded": 80.0, "faced": 120.0, "legs": 420.0, "offered": 120.0, "escaped": 90.0, "atang": 150.0, "omen": 300.0}

## Defences that can be repeated. The first three of a kind in a night pay in full; after that the trick is old.
const TRICKS := ["warded", "escaped", "faced"]
const WORN := [1.0, 1.0, 1.0, 0.5, 0.25]

static func step(acc: Dictionary, e: Dictionary) -> int:
	var before: float = acc.score
	var m := Scoring.multiplier(acc.streak)
	var q := clampf(float(e.get("q", 0.0)), 0.0, 1.0)
	match e.k:
		"served":
			acc.score += (100.0 + 100.0 * q + 40.0 * (int(e.get("n", 1)) - 1)) * m
			acc.streak += 1
		"caught_out":
			acc.score += (120.0 + 130.0 * q) * m
			acc.streak += 1
		"turned_away":
			acc.score -= 150.0
			acc.streak = 0
		"walked_off":
			acc.score -= 50.0
			acc.streak = 0
		"harm":
			acc.score -= 120.0
			acc.streak = 0
		"folk_lost":
			acc.score -= 300.0
			acc.streak = 0
		"wrong_item":
			acc.score -= 15.0
		"night_end":
			acc.score += 250.0 * int(e.get("candles", 0))
			if e.get("flawless", false):
				acc.score += 600.0
		_:
			if FLAT.has(e.k):
				var worth := 1.0
				if e.k in TRICKS:
					var key := "%d %s" % [int(e.get("night", 0)), e.k]
					var n: int = acc.tricks.get(key, 0)
					acc.tricks[key] = n + 1
					worth = WORN[n] if n < WORN.size() else 0.0
				acc.score += FLAT[e.k] * m * worth
				if worth == 1.0:
					acc.streak += 1
	acc.score = maxf(acc.score, 0.0)
	acc.best_streak = maxi(acc.best_streak, acc.streak)
	return int(round(acc.score - before))

static func replay(log: Array) -> Dictionary:
	var acc := fresh()
	for e: Dictionary in log:
		step(acc, e)
	return acc

## Skill grades: four separate reads on how a night was played, 0..1 each.
static func skills(log: Array, stats: Dictionary, night: int) -> Dictionary:
	var n := {}
	var speed := 0.0
	var timed := 0
	for e: Dictionary in log:
		if int(e.night) != night:
			continue
		n[e.k] = int(n.get(e.k, 0)) + 1
		if e.k in ["served", "caught_out"]:
			speed += float(e.get("q", 0.0))
			timed += 1
	var good := int(n.get("served", 0)) + int(n.get("caught_out", 0))
	var bad := int(n.get("turned_away", 0)) + int(n.get("walked_off", 0)) + int(n.get("wrong_item", 0)) * 0.3 + int(stats.get("sold", 0))
	var brave := 0
	for k: String in ["delivered", "evidence", "saved", "repaired", "legs", "banished", "faced", "offered", "atang", "omen"]:
		brave += int(n.get(k, 0))
	return {
		"Mata": good / maxf(1.0, good + bad),
		"Bilis": clampf(speed / maxf(1.0, timed) * 1.3, 0.0, 1.0),
		"Tapang": clampf(brave / 7.0, 0.0, 1.0),
		"Ingat": clampf(1.0 - 0.34 * int(n.get("harm", 0)) - 0.25 * int(n.get("folk_lost", 0)), 0.0, 1.0),
	}
