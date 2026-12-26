class_name Omen
extends RefCounted
## At most one rare thing per night, chosen by the seed. Neither can cost a candle; both reward patience.
## santelmo: a blue fire. Follow it slowly in the dark and it shows you something. Light or running scares it off.
## prusisyon: the dead walk the lane. Everything else hides. Put your light out, keep off the road, and watch.

const KINDS := ["prusisyon", "santelmo"]
const LANE := -4.6
const EDGE := 33.0
const WALKERS := 9
const SPACING := 1.7
const PACE := 1.55
const NOTICE := 3.2          ## Seconds of being rude before they turn on you.
const WATCH := 7.0           ## Seconds of quiet watching that they reward.
const LEAD := 2.1            ## Slower than a walk.
const FOLLOW := 9.0

var kind := ""
var state := "none"          ## none, coming, here, done
var at := 0.0
var pos := Vector2.ZERO
var goal := Vector2.ZERO
var left := 0.0
var side := 1.0
var notice := {}             ## Keeper id -> 0..1
var watched := {}
var _walker := Walker.new()

func setup(sim: TownSim) -> void:
	if sim.run.mode == "versus" or sim.config.get("omen", "") == "off":
		return
	# Its own dice, so everything else tonight falls exactly as it would without it.
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([sim.run.run_seed, sim.run.night, "omen"])
	kind = sim.config.get("omen", "")
	var roll := rng.randf()
	if kind == "":
		if sim.run.mode == "town" and sim.run.night == 0 or roll > 0.62:
			return
		kind = KINDS[int(roll * 100.0) % 2]
	state = "coming"
	at = float(sim.config.length) * rng.randf_range(0.36, 0.62)
	side = 1.0 if rng.randf() < 0.5 else -1.0
	if kind == "santelmo":
		var spots: Array = TownMap.PLACES.values().filter(func(p: Vector2) -> bool: return p.distance_to(Vector2(0, LANE)) > 8.0 and sim.map.walkable(p))
		pos = spots[rng.randi_range(0, spots.size() - 1)]
		var ends: Array = TownMap.LOOKALIKES.filter(func(p: Vector2) -> bool: return p.distance_to(pos) > 14.0 and p.distance_to(pos) < 34.0 and sim.map.walkable(p))
		goal = ends[rng.randi_range(0, ends.size() - 1)] if not ends.is_empty() else Vector2(5, -21)
		_walker.pos = pos

func passing() -> bool:
	return kind == "prusisyon" and state == "here"

func tick(sim: TownSim, dt: float) -> void:
	if state in ["none", "done"]:
		return
	if state == "coming":
		if sim.t < at:
			return
		state = "here"
		if kind == "prusisyon":
			pos = Vector2(-side * EDGE, LANE)
			for b in sim.beings:
				if b.hunting:
					b.set_state("rest", 20.0)
			sim.tell("prusisyon", pos)
		else:
			left = 80.0
			sim.tell("santelmo", pos)
		return
	if kind == "prusisyon":
		_procession(sim, dt)
	else:
		_fire(sim, dt)

## Where walker `i` is. The first one leads.
func walker(i: int) -> Vector2:
	return Vector2(pos.x - side * i * SPACING, LANE)

func _procession(sim: TownSim, dt: float) -> void:
	pos.x += side * PACE * dt
	sim.quiet = maxf(sim.quiet, 1.0)
	for k: Keeper in sim.keepers.values():
		var near := INF
		var seen := false
		for i in WALKERS:
			var w := walker(i)
			if absf(w.x) > EDGE:
				continue
			var d := w.distance_to(k.pos)
			near = minf(near, d)
			seen = seen or d < 15.0 and k.angle_to(Vector3(w.x, 1.2, w.y)) < 40.0 and sim.sight(k.pos, w)
		if not k.active() or k.hide >= 0:
			notice[k.id] = maxf(0.0, float(notice.get(k.id, 0.0)) - dt * 0.4)
			continue
		var rude := near < 2.0 or near < 12.0 and seen and k.beam()
		var was: float = notice.get(k.id, 0.0)
		var now := clampf(was + (dt / NOTICE if rude else -dt * 0.4), 0.0, 1.0)
		notice[k.id] = now
		k.seen_by = maxf(k.seen_by, now)
		if was < 0.3 and now >= 0.3:
			sim.tell("napansin", k.pos, {}, k.id)
		if now >= 1.0 and was < 1.0:
			watched[k.id] = -INF
			k.battery = 0.0
			k.light = false
			k.breath = 0.0
			k.winded = true
			sim.grid = false
			sim.tell("fuse_blows", TownMap.FUSE)
			sim.tell("inagaw", k.pos, {}, k.id)
		elif seen and not k.beam():
			watched[k.id] = float(watched.get(k.id, 0.0)) + dt
	if absf(walker(WALKERS - 1).x) > EDGE and signf(walker(WALKERS - 1).x) == side:
		state = "done"
		for k: Keeper in sim.keepers.values():
			if float(watched.get(k.id, 0.0)) >= WATCH and k.active():
				_reward(sim, k, "o_prusisyon", Vector2(0.9, -1.6), [["kandila", 1], ["asin", 1]])
				return
		sim.tell("prusisyon_ends", pos)

func _fire(sim: TownSim, dt: float) -> void:
	left -= dt
	var guide: Keeper
	for k: Keeper in sim.keepers.values():
		if not k.exposed():
			continue
		var d := k.pos.distance_to(pos)
		var lit := k.beam() and d < 13.0 and k.angle_to(Vector3(pos.x, 1.1, pos.y)) < 13.0 and sim.sight(k.pos, pos)
		if lit or k.running and d < 6.5:
			state = "done"
			if sim.grid:
				sim.grid = false
				sim.tell("fuse_blows", TownMap.FUSE)
			sim.tell("santelmo_flees", pos, {}, -1)
			return
		if d < FOLLOW and (not guide or d < guide.pos.distance_to(pos)):
			guide = k
	if guide:
		left = maxf(left, 12.0)
		if _walker.walk_to(sim, goal, LEAD, dt, 0.6):
			state = "done"
			sim.earn(40)
			_reward(sim, guide, "o_santelmo", pos, [["piyus", 1], ["tabako", 1]])
			return
		pos = _walker.pos
	elif left <= 0.0:
		state = "done"
		sim.tell("santelmo_out", pos)

func _reward(sim: TownSim, k: Keeper, note: String, where: Vector2, gifts: Array) -> void:
	if not note in sim.run.notes:
		sim.run.notes.append(note)
	sim.packs.append({pos = where, bag = gifts})
	sim.score("omen", {id = note}, k)
	sim.tell("note", k.pos, {id = note})

## What a screen may show: [kind, x, z, side, notice].
func view(k: Keeper) -> Array:
	if state != "here":
		return []
	return [kind, snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), side, snappedf(float(notice.get(k.id, 0.0)), 0.02) if k else 0.0]
