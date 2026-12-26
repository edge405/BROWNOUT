class_name AswangBeing
extends Being
## The one that wears faces. It buys from your window, begs in the lane, runs as a dog, and remembers
## where you hide. Sometimes it follows before it howls, and only moves while your back is turned.
## Warnings: a neighbour who breaks a rule, paws behind you, a howl before every chase. Weak to salt,
## the stingray whip, a barred door, and light, which slows it and ruins an ambush.

const PACE := 4.0

var suspicion := 0.0
var last_seen := Vector2.ZERO
var last_dir := Vector2.ZERO
var unseen := 0.0
var saw_hide := -1
var victim := ""
var angry := false           ## You turned it away from the window.
var checks: Array[int] = []
var face_id := ""            ## Neighbour it wears while luring.
var tell := ""
var _pound := 0.0
var _climb := 0.0
var _lit := 0.0

func setup(sim: TownSim, power: int) -> void:
	super(sim, power)
	kind = "aswang"
	pos = _den(sim)
	set_state("rest", sim.rng.randf_range(20.0, 36.0) / (0.7 + 0.12 * level))

func _den(sim: TownSim) -> Vector2:
	var dens: Array[Vector2] = [Vector2(-28, 22), Vector2(29, 22.5), Vector2(-29, -32), Vector2(28, -31), Vector2(30, 2)]
	var best := dens[0]
	var far := -1.0
	for d in dens:
		var near := INF
		for k: Keeper in sim.keepers.values():
			near = minf(near, d.distance_to(k.pos))
		near += sim.rng.randf() * 14.0
		if near > far:
			far = near
			best = d
	return best

func guest_leaves(sim: TownSim, refused: bool) -> void:
	pos = TownMap.WINDOW_OUT + Vector2(3.0, -2.0)
	angry = refused
	set_state("rest", sim.rng.randf_range(5.0, 9.0) if refused and sim.rng.randf() < 0.22 + 0.1 * level else sim.rng.randf_range(24.0, 40.0))

func tick(sim: TownSim, dt: float) -> void:
	if stun > 0.0:
		stun -= dt
		moving = 0.0
		if stun <= 0.0:
			_flee(sim)
		return
	if sim.counter.guest_is_aswang():
		state = "guest"
		hunting = false
		return
	if state == "guest":
		guest_leaves(sim, false)
	timer -= dt
	if state in ["prowl", "search"]:
		_sense(sim, dt)
	match state:
		"rest":
			moving = 0.0
			if timer <= 0.0:
				if not angry and level >= 2 and sim.rng.randf() < 0.18 + 0.05 * level and sim.permit(self) and _lure(sim):
					return
				_prowl(sim)
		"prowl":
			for n: Dictionary in sim.noises:
				if n.pos.distance_to(pos) < n.r and n.by >= 0:
					last_seen = n.pos
					if last_seen.distance_to(_goal) > 3.0:
						sim.set_heat(last_seen)
						timer = maxf(timer, 6.0)
						victim = ""
			if victim != "" and _hunt_folk(sim, dt):
				return
			if walk_to(sim, last_seen, 2.3 + 0.12 * level, dt) or blocked >= 0:
				if blocked >= 0 and _worth_breaking(sim):
					return _start_pound(sim)
				last_seen = _next_place(sim)
			if timer <= 0.0:
				_flee(sim)
		"lure":
			moving = 0.0
			var k := nearest(sim)
			if k:
				face(k.pos, dt)
				if k.pos.distance_to(pos) < 2.4 or beamed(sim, k, 5.0, 12.0) and k.pos.distance_to(pos) < 4.0 and tell == "leaf":
					sim.tell("lure_sprung", pos, {who = face_id}, -1)
					sim.run.flags["lured"] = true
					return _howl(sim, k, 1.5)
			if timer <= 0.0:
				set_state("rest", 8.0)
				pos = _den(sim)
		"stalk":
			_stalk(sim, dt)
		"howl":
			var k := keeper(sim)
			if k:
				face(k.pos, dt)
				last_seen = k.pos
			if timer <= 0.0:
				var p := prey
				set_state("chase", 26.0)
				hunting = true
				prey = p
				unseen = 0.0
				saw_hide = -1
		"chase":
			_chase(sim, dt)
		"pound":
			if blocked < 0 or sim.bars[blocked] <= 0 and not sim.door_shut(blocked):
				blocked = -1
				state = "chase"
				timer = 14.0
				return
			_pound -= dt
			if _pound <= 0.0:
				_pound = 1.7 - 0.1 * level
				sim.batter(blocked)
			if timer <= 0.0:
				_flee(sim)
		"window":
			var k := keeper(sim)
			if not k or not TownMap.in_store(k.pos) or timer <= 0.0:
				return _to_search(sim)
			if walk_to(sim, TownMap.WINDOW_OUT, PACE, dt):
				face(k.pos, dt)
				_pound -= dt
				if sim.counter.shutter_open():
					_climb += dt
					if _climb > 1.6:
						pos = Vector2(0.0, 0.95)
						reroute()
						sim.tell("climbs_in", pos)
						state = "chase"
						timer = 12.0
				elif _pound <= 0.0:
					_climb = 0.0
					_pound = 1.7 - 0.1 * level
					sim.counter.batter()
		"search":
			_search(sim, dt)
		"flee":
			if walk_to(sim, last_seen, 4.6, dt) or timer <= 0.0 or blocked >= 0:
				set_state("rest", sim.rng.randf_range(24.0, 40.0) / (0.75 + 0.1 * level))
				angry = false

## Suspicion fills with sight, faster up close, in light, and when you run. Hearing is separate.
func _sense(sim: TownSim, dt: float) -> void:
	var best: Keeper
	var rate := 0.0
	for k: Keeper in sim.keepers.values():
		if not k.exposed():
			continue
		var d := pos.distance_to(k.pos)
		var reach := 8.0 + (7.0 if k.beam() else 0.0) + (4.0 if k.lit else 0.0)
		if k.crouched:
			reach *= 0.55
		if d > reach or d > 2.2 and heading().dot((k.pos - pos) / d) < 0.25 or not sim.sight(pos, k.pos):
			continue
		var r := (1.3 - d / reach) * (1.2 + 0.18 * level) * (1.5 if k.running else 1.0)
		if r > rate:
			rate = r
			best = k
	if best:
		suspicion += rate * dt
		best.seen_by = maxf(best.seen_by, clampf(suspicion, 0.0, 1.0))
		last_seen = best.pos
		if suspicion >= 1.0:
			if sim.permit(self):
				if state == "prowl" and level >= 2 and pos.distance_to(best.pos) > 5.0 and not best.beam() and sim.rng.randf() < 0.45:
					suspicion = 0.0
					victim = ""
					set_state("stalk", sim.rng.randf_range(9.0, 17.0))
					hunting = true
					prey = best.id
					_lit = 0.0
				else:
					_howl(sim, best, 1.15 - 0.07 * level)
			else:
				suspicion = 0.9
	else:
		suspicion = maxf(0.0, suspicion - dt * 0.35)

## Comes closer whenever you are not looking. Turning your lamp on it ends the game early, for points.
func _stalk(sim: TownSim, dt: float) -> void:
	var k := keeper(sim)
	if not k or not k.exposed() or TownMap.in_store(k.pos):
		hunting = false
		prey = -1
		last_seen = pos if not k else k.pos
		return set_state("prowl", 12.0)
	var d := pos.distance_to(k.pos)
	face(k.pos, dt)
	if beamed(sim, k, 13.0, 13.0):
		_lit += dt
		if _lit > 0.55:
			sim.tell("stalk_broken", pos)
			sim.score("warded", {how = "lingon"}, k)
			return _flee(sim)
	if k.angle_to(Vector3(pos.x, 0.9, pos.y)) < 42.0 and sim.sight(pos, k.pos):
		stop()
	else:
		walk_to(sim, k.pos, 3.0 + 0.12 * level, dt, 1.0)
	if d < 4.2 or timer <= 0.0 or blocked >= 0:
		_howl(sim, k, 1.30)

func _howl(sim: TownSim, k: Keeper, wind_up: float) -> void:
	suspicion = 0.0
	victim = ""
	set_state("howl", wind_up)
	moving = 0.0
	hunting = true
	prey = k.id
	last_seen = k.pos
	sim.tell("howl", pos)

func _chase(sim: TownSim, dt: float) -> void:
	var k := keeper(sim)
	if not k or not k.active():
		return _flee(sim)
	var sees := k.hide < 0 and sim.sight(pos, k.pos) and pos.distance_to(k.pos) < 22.0
	if sees:
		unseen = 0.0
		last_seen = k.pos
		last_dir = k.vel
	else:
		if k.hide >= 0 and unseen < 0.8:
			saw_hide = k.hide
		unseen += dt
		if unseen < 0.6 and k.hide < 0:
			last_seen = k.pos
	k.seen_by = 1.0 if sees else 0.5
	if TownMap.in_store(k.pos) and not TownMap.in_plot(pos) and sim.shut_out():
		_climb = 0.0
		state = "window"
		timer = 12.0
		return
	var speed := PACE + 0.09 * level
	for w: Keeper in sim.keepers.values():
		if beamed(sim, w, 9.0, 14.0):
			speed *= 0.70
	for i in range(sim.wards.size() - 1, -1, -1):
		if (sim.wards[i].pos as Vector2).distance_to(pos) < 1.0:
			sim.break_ward(i)
			return hurt_by_salt(sim, k)
	if sees and pos.distance_to(k.pos) < 0.95:
		sim.hurt(k, "aswang", self)
		return _flee(sim)
	if walk_to(sim, last_seen, speed, dt, 0.25):
		if saw_hide >= 0 and k.hide == saw_hide:
			sim.hurt(k, "found", self)
			return _flee(sim)
		if not sees:
			return _to_search(sim)
	if blocked >= 0:
		return _start_pound(sim)
	if timer <= 0.0 or unseen > 7.0:
		_to_search(sim)

func _start_pound(sim: TownSim) -> void:
	var door := blocked
	var p := prey
	state = "pound"
	timer = 13.0
	blocked = door
	prey = p
	_pound = 0.5
	sim.set_heat(pos)

func _worth_breaking(sim: TownSim) -> bool:
	return angry and sim.permit(self)

func _to_search(sim: TownSim) -> void:
	checks.clear()
	var options: Array = []
	for i in TownMap.HIDES.size():
		var at: Vector2 = TownMap.HIDES[i].out
		if at.distance_to(last_seen) < 13.0 or i == saw_hide:
			options.append([float(sim.run.habits.hides.get(str(i), 0.0)) * 0.35 + sim.rng.randf() - at.distance_to(last_seen) * 0.05 + (5.0 if i == saw_hide else 0.0), i])
	options.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for o: Array in options.slice(0, 1 + level / 3):
		checks.append(o[1])
	set_state("search", 9.0 + level)
	hunting = true
	_climb = 0.0

## Walks to hiding places it suspects, sniffs, and opens one. The sniffing is your cue to slip out.
func _search(sim: TownSim, dt: float) -> void:
	if checks.is_empty():
		if walk_to(sim, last_seen + last_dir, 2.4, dt) or blocked >= 0:
			yaw += dt * 1.2
		if timer <= 0.0:
			for k: Keeper in sim.keepers.values():
				if k.hide >= 0 and k.pos.distance_to(pos) < 14.0:
					sim.score("escaped", {how = "tago"}, k)
			_flee(sim)
		return
	var i := checks[0]
	timer = maxf(timer, 1.5)
	if walk_to(sim, TownMap.HIDES[i].out, 2.8, dt) or blocked >= 0:
		face(TownMap.HIDES[i].at, dt)
		if _climb == 0.0:
			sim.tell("sniff", pos)
		_climb += dt
		if _climb > 2.4 - 0.12 * level:
			_climb = 0.0
			checks.pop_front()
			sim.tell("rummage", pos)
			for k: Keeper in sim.keepers.values():
				if k.hide == i:
					sim.hurt(k, "found", self)
					return _flee(sim)

func _prowl(sim: TownSim) -> void:
	set_state("prowl", 30.0 + 4.0 * level)
	suspicion = 0.0
	victim = ""
	last_seen = _next_place(sim)
	if sim.can_take() and level >= 2 and sim.rng.randf() < 0.25 + 0.07 * level:
		for f: Folk in sim.folk:
			if f.outside() and not f.fake:
				victim = f.person
				break

## Prefers ground you keep using, then anywhere.
func _next_place(sim: TownSim) -> Vector2:
	if angry:
		return Vector2(2.6, 6.0) if sim.rng.randf() < 0.6 else TownMap.WINDOW_OUT
	var spots: Array = [Vector2(-18, -4), Vector2(18, -4), Vector2(0, -6), Vector2(-6, 9), Vector2(6, 9), Vector2(-9, -13), Vector2(12, -13), Vector2(0, -24), Vector2(-16, -24), Vector2(2, 16), Vector2(-20, 11)]
	var best: Vector2 = spots[0]
	var top := -1.0
	for s: Vector2 in spots:
		var w: float = float(sim.run.habits.zones.get(TownMap.zone(s), 0.0)) * 0.12 * level + sim.rng.randf() * 1.5 - s.distance_to(pos) * 0.02
		if w > top:
			top = w
			best = s
	return best

func _hunt_folk(sim: TownSim, dt: float) -> bool:
	var f := sim.folk_named(victim)
	if not f or not f.outside():
		victim = ""
		return false
	last_seen = f.pos
	var guarded := sim.is_lit(f.pos)
	for k: Keeper in sim.keepers.values():
		if k.active() and k.pos.distance_to(f.pos) < 6.0:
			guarded = true
	var d := pos.distance_to(f.pos)
	if d < 9.0 and guarded:
		if beamed_any(sim) or d < 4.0:
			for k: Keeper in sim.keepers.values():
				if k.active() and k.pos.distance_to(f.pos) < 7.0:
					sim.score("saved", {who = victim}, k)
					sim.trust(victim, 2)
					break
			_flee(sim)
			return true
		moving = 0.0
		return true
	walk_to(sim, f.pos, 3.1, dt, 0.3)
	if d < 6.0:
		f.scare(sim, pos)
	if d < 0.9:
		sim.take_folk(victim, "aswang")
		_flee(sim)
	return true

func beamed_any(sim: TownSim) -> bool:
	for k: Keeper in sim.keepers.values():
		if beamed(sim, k):
			return true
	return false

## Stands in the lane wearing someone who is safe at home, calling for help.
func _lure(sim: TownSim) -> bool:
	var spots: Array[Vector2] = [Vector2(-15.7, 2.6), Vector2(15.7, 2.6), Vector2(2.2, -11.0), Vector2(-9.2, -11.0), Vector2(-19.2, -6.4), Vector2(22.4, -5.0)]
	var k := nearest(sim)
	if not k:
		return false
	var options := spots.filter(func(p: Vector2) -> bool: return p.distance_to(k.pos) > 8.0 and p.distance_to(k.pos) < 26.0)
	var homes := sim.folk.filter(func(f: Folk) -> bool: return f.at_home() and not f.fake)
	if options.is_empty() or homes.is_empty():
		return false
	pos = options[sim.rng.randi_range(0, options.size() - 1)]
	face_id = homes[sim.rng.randi_range(0, homes.size() - 1)].person
	tell = ["dry", "hands"][sim.rng.randi_range(0, 1)]
	set_state("lure", 32.0)
	sim.tell("lure", pos, {who = face_id})
	return true

func hurt_by_salt(sim: TownSim, _k: Keeper) -> void:
	set_state("stun")
	stun = 3.5
	sim.tell("salted", pos)

func _flee(sim: TownSim) -> void:
	set_state("flee", 9.0)
	last_seen = _den(sim)
	reroute()

## Something called it to this spot.
func called(sim: TownSim, k: Keeper) -> void:
	if state in ["rest", "prowl", "flee"] and stun <= 0.0:
		if pos.distance_to(k.pos) > 26.0:
			pos = k.pos + (pos - k.pos).normalized() * 26.0
			pos = sim.map.path(pos, k.pos)[0] if not sim.map.walkable(pos) else pos
			reroute()
		set_state("prowl", 24.0)
		last_seen = k.pos

func struck(sim: TownSim, how: String, by: Keeper) -> bool:
	if state in ["rest", "guest", "flee"]:
		return false
	match how:
		"asin":
			hurt_by_salt(sim, by)
		"pagi", "kapre":
			_flee(sim)
			timer = 9.0
			angry = false
			if how == "pagi":
				sim.score("banished", {who = kind}, by)
	return true

func view(sim: TownSim, k: Keeper) -> Array:
	if state in ["rest", "guest"]:
		return []
	return super(sim, k) + ([face_id, tell] if state == "lure" else [])
