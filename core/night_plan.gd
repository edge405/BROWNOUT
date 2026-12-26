class_name NightPlan
extends RefCounted
## Deterministic visitor sequence. Each visit has its own generator keyed by (seed, night, index),
## so what a player does cannot shift the dice for later visits. That keeps daily runs comparable.

var config: Dictionary
var base_seed: int
var night: int

func _init(run_seed: int, night_index: int, night_config: Dictionary) -> void:
	base_seed = run_seed
	night = night_index
	config = night_config

## `served` and `lost` are ids. `weights` optionally biases tells toward the player's blind spots.
func visit(index: int, served: Array, lost: Array, weights := {}) -> Visit:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([base_seed, night, index, "visit"])
	# Fixed number of draws, always in this order.
	var d: Array[float] = []
	for i in 12:
		d.append(rng.randf())
	var v := Visit.new()
	v.index = index
	v.side = 1.0 if d[0] < 0.5 else -1.0
	var fresh: Array[String] = []
	for id in People.NEIGHBOURS:
		if not id in served and not id in lost:
			fresh.append(id)
	var known: Array = served.duplicate()
	for id: String in lost:
		if not id in known:
			known.append(id)
	known.erase(People.LOLA)
	v.tell = _tell(index, d[1], d[2], not known.is_empty(), weights)
	if fresh.is_empty():
		v.tell = "again" if config.tells.has("again") else (v.tell if v.tell != "" else "hands")
	var pool: Array = known if v.tell == "again" or fresh.is_empty() else fresh
	v.person = pool[mini(int(d[3] * pool.size()), pool.size() - 1)]
	if v.tell == "hands":
		var teaching: bool = config.teach == "hands" and index <= 1
		v.style = "twin" if d[4] < config.twin and not teaching else "wrong"
		v.latent = d[5] < config.latent and not teaching
	v.hides_hands = d[6] < config.hide and not v.latent
	var ids := Items.ALL.keys()
	v.order.append(ids[mini(int(d[7] * ids.size()), ids.size() - 1)])
	if d[8] < config.double:
		var other: String = ids[mini(int(d[9] * ids.size()), ids.size() - 1)]
		if other != v.order[0]:
			v.order.append(other)
	v.patience = config.patience * (0.9 + 0.2 * d[10]) + (7.0 if v.order.size() > 1 else 0.0)
	if index < 2 and config.teach != "":
		v.patience *= 1.6
	return v

func finale(d_seed := 0) -> Visit:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([base_seed, night, d_seed, "lola"])
	var v := Visit.new()
	v.index = 999
	v.finale = true
	v.person = People.LOLA
	v.tell = ["", "dry", "hands"][rng.randi_range(0, 2)]
	v.style = "twin"
	v.latent = v.tell == "hands"
	v.hides_hands = v.tell != "hands"
	v.order = ["kandila"]
	v.patience = 48.0
	return v

func _tell(index: int, roll: float, pick: float, has_known: bool, weights: Dictionary) -> String:
	# The opening of a teaching night is scripted: a person, then a clear example, then a person.
	if config.teach != "":
		if index == 0 or index == 2:
			return ""
		if index == 1:
			return config.teach
	if roll < config.human:
		return ""
	var total := 0.0
	var w := {}
	for t: String in config.tells:
		if t == "again" and not has_known:
			continue
		w[t] = config.tells[t] * float(weights.get(t, 1.0))
		total += w[t]
	var at := pick * total
	for t: String in w:
		at -= w[t]
		if at <= 0.0:
			return t
	return w.keys().back()
