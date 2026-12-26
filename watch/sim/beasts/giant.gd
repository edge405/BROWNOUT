class_name Giant
extends Beast
## The kapre. Sits in his tree and minds his own business until you disturb the roots. Has been known to take a gift.

var seated := false

func choose() -> void:
	if ally:
		_ally_mind()
		return
	super()

func spring() -> void:
	seated = false
	super()

func ring_at() -> float:
	return 5.0

func _may(name: String, d: float) -> bool:
	match name:
		"bato": return d > 6.0
		"bagsak": return d < 3.4
	return d < 3.0

## A friend with a cigar walks the lane and hits whatever else walks it.
func _ally_mind() -> void:
	if state in ["wind", "strike", "rest", "stun"]:
		return
	var foe := battle.foe_near(pos, 9.0)
	if foe and pos.distance_to(foe.pos) < 3.0:
		blow = "hampas"
		attack = spec.attacks.hampas
		struck.clear()
		face = atan2(-(foe.pos.x - pos.x), -(foe.pos.y - pos.y))
		go("wind", 0.6)
	elif foe:
		goal = foe.pos
		go("chase")
	else:
		go("travel")

func act(dt: float) -> void:
	if state == "chase":
		follow(spec.speed * 1.3)
		return
	if ally and state == "travel":
		goal = battle.ally_post(self)
		if pos.distance_to(goal) > 1.5:
			follow(spec.speed)
		return
	super(dt)
