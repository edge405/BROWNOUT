class_name TiktikBeing
extends Being
## The scout. It never touches you. It sits above the roofless, then calls something that will.
## Its ticking is loud when it is far and faint when it is near. Light burns it; a roof ends its search.

var watch := 0.0
var burn := 0.0
var _cover := 0.0

func setup(sim: TownSim, power: int) -> void:
	super(sim, power)
	kind = "tiktik"
	h = 7.0
	pos = Vector2(-28, -30)

func tick(sim: TownSim, dt: float) -> void:
	timer -= dt
	match state:
		"rest":
			moving = 0.0
			if timer <= 0.0:
				var k := nearest(sim, func(x: Keeper) -> bool: return not x.roofed)
				if k:
					prey = k.id
					pos = k.pos + Vector2.from_angle(sim.rng.randf() * TAU) * 30.0
					watch = 0.0
					burn = 0.0
					_cover = 0.0
					state = "seek"
				else:
					timer = 3.0
		"seek", "over":
			var k := keeper(sim)
			if not k or not k.active():
				return _leave(sim)
			_cover = _cover + dt if k.roofed or k.hide >= 0 else maxf(0.0, _cover - dt * 2.0)
			if _cover > 4.0:
				if state == "over":
					sim.score("warded", {how = "bubong"}, k)
				return _leave(sim)
			var d := pos.distance_to(k.pos)
			var over := d < 2.6
			state = "over" if over else "seek"
			if over:
				h = move_toward(h, 4.6, dt)
				pos = pos.move_toward(k.pos + Vector2.from_angle(sim.t * 1.4) * 1.8, 5.0 * dt)
				watch += dt / (8.5 - 0.8 * level)
				if watch >= 1.0:
					k.battery *= 0.75
					sim.tell("tiktik_calls", k.pos)
					sim.noise(k.pos, 70.0, k.id)
					sim.alarm(k)
					_leave(sim)
			else:
				h = move_toward(h, 6.5, dt)
				moving = 3.2 + 0.35 * level
				face(k.pos, dt)
				pos = pos.move_toward(k.pos, moving * dt)
			for w: Keeper in sim.keepers.values():
				if beamed(sim, w, 14.0, 13.0):
					burn += dt
					if burn > 0.8:
						sim.score("warded", {how = "ilaw"}, w)
						sim.tell("tiktik_burned", pos)
						return _leave(sim)

func _leave(sim: TownSim) -> void:
	set_state("rest", sim.rng.randf_range(26.0, 48.0) / (0.75 + 0.1 * level))

func struck(sim: TownSim, how: String, _by: Keeper) -> bool:
	if how == "kapre":
		_leave(sim)
		return true
	return false

func view(sim: TownSim, k: Keeper) -> Array:
	return [] if state == "rest" else super(sim, k) + [snappedf(watch, 0.01)]
