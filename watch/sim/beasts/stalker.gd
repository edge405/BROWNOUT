class_name Stalker
extends Beast
## The sigbin. It walks backwards and does nothing while you look at it. Turn away and it is already there.

const PATIENCE := 5.5               ## Watched this long, it comes anyway.
var watched := 0.0

func seen() -> bool:
	return prey != null and prey.facing().dot(prey.pos.direction_to(pos)) > 0.42 and battle.field.sight(prey.pos, pos)

func step(dt: float) -> void:
	watched = watched + dt if seen() else maxf(0.0, watched - 0.4 * dt)
	if lit > 0.0:
		slow = maxf(slow, 0.1)          # it hates to be seen
	super(dt)

func ring_at() -> float:
	return 5.6 if seen() else 2.8

func _circle(dt: float) -> void:
	if seen() and watched < PATIENCE and pos.distance_to(prey.pos) > 1.9:
		rest_left = maxf(rest_left, 0.2)
	elif not seen():
		rest_left = maxf(0.0, rest_left - dt * 2.0)
	super(dt)

func finish() -> void:
	super()
	watched = 0.0
	rest_left = battle.rng.randf_range(0.9, 1.8)
