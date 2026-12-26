class_name Horse
extends Beast
## The tikbalang. Its charge cannot be blocked and cannot turn: what it hits is up to you.

const CRASH := 2.7

func ring_at() -> float:
	return 7.0

func _may(name: String, d: float) -> bool:
	return d > 4.0 if name == "arangkada" else d < 2.6

func _close(dt: float) -> void:
	# Prefers room to run.
	if prey and t < 1.8 and pos.distance_to(prey.pos) < 5.0 and pos.distance_to(prey.pos) > 2.6:
		var away := prey.pos.direction_to(pos)
		_want = away
		_pace = spec.speed * 0.8
		turn_to(prey.pos, 8.0)
		return
	super(dt)

func _plough(from: Vector2, want: float) -> void:
	var b := battle.barrier_near(pos, 1.0)
	if not b.is_empty():
		battle.batter(b, 110.0, self)
		if battle.builds.has(b.id):
			_crash()
			return
	if t > 0.15 and from.distance_to(pos) < want * 0.45:
		_crash()

func _crash() -> void:
	crashed = true
	battle.tell("crash", pos, {who = id})
	harm(18.0, "bangga", 0.0, pos, null, true)
	stun(CRASH, false)
