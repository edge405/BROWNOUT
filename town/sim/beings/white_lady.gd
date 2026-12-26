class_name WhiteLadyBeing
extends Being
## Rosa. Light hides her; it does not stop her. Put your lamp out, look at her, and she stops.
## A candle left near her sends her off in peace. Warning: weeping, sampaguita, cold breath.

var gaze := 0.0
var touch := 0.0

func setup(sim: TownSim, power: int) -> void:
	super(sim, power)
	kind = "white"
	set_state("rest", sim.rng.randf_range(18.0, 40.0))

func tick(sim: TownSim, dt: float) -> void:
	timer -= dt
	if state == "rest":
		if timer <= 0.0 and sim.permit(self):
			# She goes to whoever leans on their light the most.
			var best: Keeper
			for k: Keeper in sim.keepers.values():
				if k.exposed() and (not best or k.stats.light > best.stats.light):
					best = k
			if not best:
				return
			prey = best.id
			var back := -Vector2(-sin(best.yaw), -cos(best.yaw))
			pos = best.pos + back.rotated(sim.rng.randf_range(-0.9, 0.9)) * 13.0
			pos = pos.clamp(TownMap.BOUNDS.position + Vector2.ONE, TownMap.BOUNDS.end - Vector2.ONE)
			set_state("drift", 34.0 + level * 3.0)
			hunting = true
			prey = best.id
			gaze = 0.0
			touch = 0.0
			sim.tell("weep", pos, {}, prey)
		return
	var k := keeper(sim)
	if not k or not k.active() or timer <= 0.0:
		_leave(sim, 1.0)
		return
	var d := pos.distance_to(k.pos)
	face(k.pos, dt)
	for c: Dictionary in sim.candles:
		if (c.pos as Vector2).distance_to(pos) < 3.2:
			sim.score("atang", {}, k)
			sim.run.flags["rosa_candles"] = int(sim.run.flags.get("rosa_candles", 0)) + 1
			sim.tell("rosa_rests", pos, {}, k.id)
			_leave(sim, 2.4)
			return
	var watched := false
	for w: Keeper in sim.keepers.values():
		if w.active() and _visible_to(w) and w.angle_to(Vector3(pos.x, 1.3, pos.y)) < 16.0 and w.pos.distance_to(pos) < 16.0:
			watched = true
	if watched:
		moving = 0.0
		state = "held"
		gaze += dt / (1.5 + level * 0.12)
		if gaze >= 1.0:
			sim.score("warded", {how = "titig"}, k)
			sim.tell("rosa_fades", pos, {}, k.id)
			_leave(sim, 1.4)
		return
	state = "drift"
	gaze = maxf(0.0, gaze - dt * 0.3)
	moving = (0.95 + 0.14 * level) * (0.55 if k.lit else 1.0) * (0.45 if k.hide >= 0 else 1.0)
	if TownMap.in_store(k.pos) and k.pos.distance_to(Vector2(-2.05, 0.2)) < 2.2:
		moving = 0.0   # Lola's altar.
	pos = pos.move_toward(k.pos, moving * dt)
	if d < 1.0:
		touch += dt
		if touch > 0.7:
			k.battery *= 0.4
			sim.hurt(k, "white", self)
			_leave(sim, 1.6)
	else:
		touch = 0.0

func _visible_to(k: Keeper) -> bool:
	return not k.beam() and not k.lit and k.watching < 0

func _leave(sim: TownSim, rest: float) -> void:
	set_state("rest", sim.rng.randf_range(38.0, 60.0) * rest / (0.75 + 0.1 * level))
	moving = 0.0

func struck(sim: TownSim, how: String, _by: Keeper) -> bool:
	if how != "kapre":
		return false
	_leave(sim, 1.0)
	return true

## She is on every camera. The eye needs darkness, the lens does not.
func view(sim: TownSim, k: Keeper) -> Array:
	if state == "rest":
		return []
	return super(sim, k) + [1 if _visible_to(k) or k.watching >= 0 else 0, snappedf(gaze, 0.01), 1 if prey == k.id else 0]
