class_name Doll
extends Beast
## A straw doll on a stake. It takes its maker's wounds for him until somebody breaks it.

func step(dt: float) -> void:
	t += dt
	if burn > 0.0:
		burn -= dt
		harm(Armory.FIRE.burn * dt, "apoy", 0.0, pos, null, true)

func stun(_long: float, _parried: bool) -> void:
	pass

func die(by: Fighter, type: String) -> void:
	super(by, type)
	if battle.boss is Weaver:
		(battle.boss as Weaver).doll_broken(pos)
