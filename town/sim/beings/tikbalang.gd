class_name TikbalangBeing
extends Being
## The trickster. In narrow or overgrown ground it turns one alley into another. Turn your shirt inside
## out to break it. It also races: run from it and it rides you down, stand still and it loses interest.

var from := Vector2.ZERO
var to := Vector2.ZERO

func setup(sim: TownSim, power: int) -> void:
	super(sim, power)
	kind = "tikbalang"
	pos = Vector2(-30, 8)

func tick(sim: TownSim, dt: float) -> void:
	timer -= dt
	match state:
		"rest":
			moving = 0.0
			if timer <= 0.0 and sim.permit(self):
				var k := nearest(sim, func(x: Keeper) -> bool: return x.shirt <= 0.0 and TownMap.confusing(x.pos) and not x.roofed)
				if k:
					prey = k.id
					hunting = true
					k.turns = 0
					k.lost_from = k.pos
					pos = k.pos + Vector2.from_angle(sim.rng.randf() * TAU) * 9.0
					set_state("lead", 40.0)
					hunting = true
					prey = k.id
					sim.tell("ligaw", k.pos, {}, k.id)
				else:
					timer = 2.0
		"lead":
			var k := keeper(sim)
			if not k or not k.active() or timer <= 0.0 or TownMap.in_plot(k.pos):
				return _leave(sim, 0.7)
			if k.shirt > 0.0:
				sim.score("faced", {how = "baligtad"}, k)
				sim.tell("tikbalang_beaten", k.pos, {}, k.id)
				return _leave(sim, 1.4)
			# It paces you out of reach, always at the edge of the light.
			var around := k.pos + Vector2.from_angle(sim.t * 0.5) * 8.0
			moving = 3.0
			face(k.pos, dt)
			pos = pos.move_toward(around, 6.0 * dt)
			if k.running and k.pos.distance_to(k.lost_from) > 3.0 and sim.permit(self):
				return _race(sim, k)
			if k.pos.distance_to(k.lost_from) > 7.5 - 0.3 * level and TownMap.confusing(k.pos):
				k.turns += 1
				if k.turns >= 4:
					sim.hurt(k, "tikbalang", self)
					return _leave(sim, 1.2)
				var options := TownMap.LOOKALIKES.filter(func(p: Vector2) -> bool: return p.distance_to(k.pos) > 9.0)
				k.pos = options[sim.rng.randi_range(0, options.size() - 1)]
				k.jump += 1
				k.lost_from = k.pos
				k.vel = Vector2.ZERO
				sim.tell("wrong_turn", k.pos, {n = k.turns}, k.id)
		"stomp":
			var k := keeper(sim)
			if not k or not k.active():
				return _leave(sim, 0.8)
			face(k.pos, dt)
			if timer <= 0.0:
				if k.vel.length() < 1.6:
					sim.score("faced", {how = "tindig"}, k)
					sim.tell("tikbalang_beaten", k.pos, {}, k.id)
					return _leave(sim, 1.2)
				to = k.pos + k.vel.normalized() * 2.0
				set_state("race", 5.5)
				hunting = true
				prey = k.id
		"race":
			var k := keeper(sim)
			if not k or not k.active() or timer <= 0.0 or k.roofed:
				return _leave(sim, 0.9)
			if k.vel.length() > 1.6:
				to = k.pos
			moving = 6.4 + 0.25 * level
			face(to, dt)
			pos = pos.move_toward(to, moving * dt)
			if pos.distance_to(k.pos) < 1.1:
				if k.vel.length() > 1.6:
					sim.hurt(k, "tikbalang", self)
				else:
					sim.score("faced", {how = "tindig"}, k)
					sim.tell("tikbalang_beaten", k.pos, {}, k.id)
				return _leave(sim, 1.2)
			if pos.distance_to(to) < 0.3:
				_leave(sim, 1.0)

func _race(sim: TownSim, k: Keeper) -> void:
	pos = k.pos + (pos - k.pos).normalized() * 9.0
	set_state("stomp", 1.5)
	hunting = true
	prey = k.id
	sim.tell("stomp", pos, {}, k.id)

func _leave(sim: TownSim, rest: float) -> void:
	var k := keeper(sim)
	if k:
		k.turns = 0
		sim.tell("ligaw_ends", k.pos, {}, k.id)
	set_state("rest", sim.rng.randf_range(34.0, 55.0) * rest / (0.75 + 0.1 * level))

func struck(sim: TownSim, how: String, _by: Keeper) -> bool:
	if how in ["kapre", "pagi"]:
		_leave(sim, 1.3)
		return true
	return false

func view(sim: TownSim, k: Keeper) -> Array:
	return [] if state == "rest" else super(sim, k) + [1 if prey == k.id else 0]
