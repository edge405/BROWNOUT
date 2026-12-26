class_name Lie
extends Beast
## One of the false sorcerers. Insects in the shape of a man: a blow scatters it, and so does a steady light.

const SEEN := 0.55                  ## Seconds of light that undo it.
var _shown := 0.0

func step(dt: float) -> void:
	_shown = _shown + dt if lit > 0.05 else maxf(0.0, _shown - dt * 0.5)
	if _shown > SEEN:
		scatter(true)
		return
	super(dt)

func ring_at() -> float:
	return 7.0

func _close(_dt: float) -> void:
	if not prey:
		go("travel")
		return
	turn_to(prey.pos, 9.0)
	var name := pick(pos.distance_to(prey.pos)) if battle.field.sight(pos, prey.pos) else ""
	if name != "":
		start(name)
	elif t > 2.0:
		rest_left = 1.0
		go("circle")

func finish() -> void:
	super()
	rest_left = battle.rng.randf_range(2.4, 3.8)

func harm(_amount: float, _type: String, _push: float, _from: Vector2, _by: Fighter, quiet := false) -> float:
	if not quiet and hp > 0.0:
		scatter(false)
	return 0.0

func scatter(by_light: bool) -> void:
	hp = 0.0
	state = "dead"
	battle.remove(self)
	battle.tell("scatter", pos, {who = id, light = by_light})
	if battle.boss is Weaver:
		(battle.boss as Weaver).lie_gone()
