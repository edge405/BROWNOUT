class_name Half
extends Beast
## What the widow leaves standing. It does nothing, which is all it needs to do.

func choose() -> void:
	pass

func act(_dt: float) -> void:
	pass

func _walk(_dt: float) -> void:
	vel = Vector2.ZERO

func soften(n: float, type: String) -> float:
	battle.tell("half_hurt", pos, {who = id, type = type})
	if battle.boss is Widow:
		(battle.boss as Widow).half_hurt()
	return n

func stun(_long: float, _parried: bool) -> void:
	poise = spec.poise
