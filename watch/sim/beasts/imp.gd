class_name Imp
extends Beast
## The tiyanak. Cries in the grass until someone kind comes, then goes for the face. Cannot bear a light in its eyes.

func ring_at() -> float:
	return 3.0

func step(dt: float) -> void:
	super(dt)
	if lit > 0.12 and cowed <= 0.0 and state in ["circle", "close", "wind", "travel"]:
		battle.release(self)
		cowed = 5.0
		go("cower", 1.15)
		battle.tell("cower", pos, {who = id})

func finish() -> void:
	super()
	rest_left = battle.rng.randf_range(0.8, 1.8)
