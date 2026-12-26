class_name Ghost
extends Beast
## The multo. Steel goes through her unless a light holds her in place, or salt has touched her.

var salted := 0.0

func step(dt: float) -> void:
	salted = maxf(0.0, salted - dt)
	super(dt)

func here() -> bool:
	return lit > 0.0 or salted > 0.0 or state == "stun"

func solid() -> bool:
	return false

func soften(n: float, type: String) -> float:
	if type == "asin":
		salted = 5.0
		return n
	if here() or type in ["apoy", "liwanag"] or battle.blessed:
		return n
	battle.tell("passes", pos, {who = id})
	return n * 0.12

func ring_at() -> float:
	return 5.2

func _may(name: String, d: float) -> bool:
	return d > 2.4 if name == "hiyaw" else true

func walls_too() -> Array:
	return []                          # Barricades mean nothing to her. Salt does.

func _walk(dt: float) -> void:
	if here():
		slow = maxf(slow, 0.05)
	super(dt)
