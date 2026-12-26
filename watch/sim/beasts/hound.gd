class_name Hound
extends Beast
## The aswang running as a dog. Fights in packs, gets behind you, and leaves when it is losing.

func ring_at() -> float:
	return 3.6 + 0.5 * sin(battle.t * 0.7 + id)

func _may(name: String, d: float) -> bool:
	match name:
		"kagat": return d < 1.9
		"lundag": return d > 2.4
		"sunggab": return d > 1.4 and battle.habit("guard") > 0.25
	return true

func _windup(dt: float) -> void:
	# Against someone who guards everything it sometimes starts, stops, and starts again.
	if not feint and blow == "kagat" and t > span * 0.55 and battle.habit("guard") > 0.5 and battle.rng.randf() < 0.03:
		feint = true
		start("kagat")
		return
	super(dt)

func finish() -> void:
	feint = false
	super()
	side = -side if battle.rng.randf() < 0.4 else side

func _after_hurt() -> void:
	if state == "flee" or role == "guard" and nest >= 0:
		return
	if hp < most * 0.34 and battle.nearest_nest(pos) >= 0 and battle.company(self) < 2 and battle.rng.randf() < 0.55 and state != "stun":
		battle.release(self)
		go("flee")
		battle.tell("flees", pos, {who = id, kind = kind})
