class_name Belly
extends Beast
## The light the serpent swallowed, wherever in its body it is. Has no life of its own.

func _owner() -> Serpent:
	return battle.boss as Serpent

func step(dt: float) -> void:
	t += dt
	lit = maxf(0.0, lit - dt)

func open() -> bool:
	return _owner() != null and _owner().open()

func harm(amount: float, type: String, push: float, from: Vector2, by: Fighter, quiet := false) -> float:
	return _owner().through(amount, type, push, from, by, quiet) if _owner() and _owner().hp > 0.0 else 0.0

func stun(_long: float, _parried: bool) -> void:
	pass
