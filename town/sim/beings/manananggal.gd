class_name ManananggalBeing
extends Being
## She leaves her lower half standing somewhere and flies. Her wings are loud when she is near.
## Under a roof you are safe, so she takes to neighbours' roofs instead. Salt on what she left behind ends her night.

var legs := -1
var mark := Vector2.ZERO
var perch := -1              ## House index.
var burn := 0.0
var _starts := 60.0

func setup(sim: TownSim, power: int) -> void:
	super(sim, power)
	kind = "manananggal"
	_starts = sim.config.length * sim.rng.randf_range(0.10, 0.22)
	set_state("whole", _starts)

func tick(sim: TownSim, dt: float) -> void:
	if gone:
		return
	timer -= dt
	match state:
		"whole":
			if timer <= 0.0:
				legs = sim.rng.randi_range(0, TownMap.LEGS.size() - 1)
				pos = TownMap.LEGS[legs]
				h = 1.5
				sim.tell("sever", pos, {}, -1)
				set_state("rest", 8.0)
		"rest":
			h = move_toward(h, 7.5, dt * 2.0)
			_drift(sim, TownMap.LEGS[legs] * 0.4, 2.5, dt)
			if timer <= 0.0:
				var k := nearest(sim, func(x: Keeper) -> bool: return not x.roofed)
				if k and sim.permit(self):
					set_state("circle", 4.6 - 0.35 * level)
					hunting = true
					prey = k.id
				elif not k and sim.can_take():
					var homes: Array[int] = []
					for f: Folk in sim.folk:
						if f.at_home() and f.home < 9 and not f.home in homes:
							homes.append(f.home)
					if homes.is_empty():
						timer = 5.0
					else:
						perch = homes[sim.rng.randi_range(0, homes.size() - 1)]
						burn = 0.0
						set_state("perch", 58.0 - 3.0 * level)
						sim.tell("roof_scratch", _roof(), {house = perch})
				else:
					timer = 3.0
		"perch":
			var at := _roof()
			h = move_toward(h, 3.9, dt * 2.0)
			_drift(sim, at, 5.0, dt)
			for k: Keeper in sim.keepers.values():
				if pos.distance_to(at) < 1.5 and k.active() and not TownMap.in_store(k.pos) and beamed(sim, k, 15.0, 13.0):
					burn += dt
					if burn > 1.3:
						sim.score("saved", {who = _resident(sim)}, k)
						sim.trust(_resident(sim), 2)
						sim.tell("driven_off", at)
						# She turns on whoever lit her up.
						set_state("circle", 3.6)
						hunting = true
						prey = k.id
						return
			if timer <= 0.0:
				sim.take_folk(_resident(sim), "manananggal")
				_rest(sim, 2.2)
			elif fmod(timer, 12.0) < dt:
				sim.tell("roof_scratch", at, {house = perch})
		"circle":
			var k := keeper(sim)
			if not k or not k.active():
				return _rest(sim, 0.5)
			h = move_toward(h, 5.2, dt * 2.5)
			_drift(sim, k.pos + Vector2.from_angle(sim.t * 1.5) * 4.5, 6.0, dt)
			if k.roofed or k.hide >= 0:
				sim.score("escaped", {how = "manananggal"}, k)
				return _rest(sim, 0.8)
			if timer <= 0.0:
				mark = k.pos + k.vel * 0.45
				set_state("shriek", 1.35)
				hunting = true
				prey = k.id
				sim.tell("shriek", pos, {mark = mark}, -1)
		"shriek":
			face(mark, dt)
			moving = 0.0
			if timer <= 0.0:
				var target := prey
				set_state("dive", 1.2)
				hunting = true
				prey = target
		"dive":
			moving = 11.0
			face(mark, dt)
			pos = pos.move_toward(mark, moving * dt)
			h = move_toward(h, 1.0, dt * 12.0)
			if pos.distance_to(mark) < 0.4 or timer <= 0.0:
				for k: Keeper in sim.keepers.values():
					if k.exposed() and not k.roofed and k.pos.distance_to(pos) < 1.35:
						sim.hurt(k, "manananggal", self)
						return _rest(sim, 1.0)
				sim.tell("swoop", pos)
				var t := keeper(sim)
				if t:
					sim.score("escaped", {how = "sisid"}, t)
				set_state("low", 1.6)
		"low":   # Overreached: the one moment a whip can reach her.
			moving = 0.0
			if timer <= 0.0:
				_rest(sim, 0.9)

func _roof() -> Vector2:
	return (TownMap.HOUSES[perch].rect as Rect2).get_center()

func _resident(sim: TownSim) -> String:
	for f: Folk in sim.folk:
		if f.home == perch and f.at_home():
			return f.person
	return ""

func _drift(_sim: TownSim, to: Vector2, speed: float, dt: float) -> void:
	face(to, dt)
	moving = speed
	pos = pos.move_toward(to, speed * dt)

func _rest(sim: TownSim, k: float) -> void:
	set_state("rest", sim.rng.randf_range(16.0, 26.0) * k / (0.7 + 0.1 * level))

func salted(sim: TownSim, k: Keeper) -> void:
	gone = true
	set_state("gone")
	sim.score("legs", {}, k)
	sim.tell("legs_salted", TownMap.LEGS[legs], {}, -1)
	sim.tell("shriek_far", pos, {}, -1)

func struck(sim: TownSim, how: String, _by: Keeper) -> bool:
	if how == "kapre" or how in ["pagi", "asin"] and state in ["low", "dive"]:
		_rest(sim, 2.0)
		return true
	return false

func view(sim: TownSim, k: Keeper) -> Array:
	return [] if state in ["whole", "gone"] else super(sim, k)
