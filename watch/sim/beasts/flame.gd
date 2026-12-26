class_name Flame
extends Beast
## The santelmo: a fire that remembers being a person. Keeps its distance and throws what it is made of.
## Turned aside at the right moment, the ball goes home. When it goes out it spills, on whoever is near.

const HIGH := 0.92

func _init() -> void:
	y = HIGH

func ring_at() -> float:
	return 8.0

func step(dt: float) -> void:
	super(dt)
	if hp > 0.0:
		y = HIGH + 0.10 * sin(battle.t * 2.1 + id) if state != "stun" else lerpf(y, 0.15, 1.0 - exp(-7.0 * dt))

func _may(name: String, d: float) -> bool:
	return name == "sabog" or d > 3.0

## Never closes in: it throws from where it stands, and only bursts when somebody comes to it.
func _close(_dt: float) -> void:
	if not prey:
		go("travel")
		return
	var d := pos.distance_to(prey.pos)
	turn_to(prey.pos, 9.0)
	if battle.field.sight(pos, prey.pos):
		var name := pick(d)
		if name != "":
			start(name)
			return
	goal = prey.pos
	follow(spec.speed * 0.8)

func finish() -> void:
	super()
	rest_left = battle.rng.randf_range(1.6, 2.8)
	side = -side if battle.rng.randf() < 0.4 else side

func walls_too() -> Array:
	return []                          # over the barricades, but no lock keeps out a fire either

func die(by: Fighter, type: String) -> void:
	battle.spill(pos, 1.25, 2.6)
	super(by, type)
