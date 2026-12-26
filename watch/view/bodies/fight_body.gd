class_name FightBody
extends FigureBody
## A creature that means it. Adds to the shared skeleton what a fight needs: how far through a blow it is,
## a jolt when struck, and a way to come apart when it dies.

var p := 0.0                 ## 0..1 through the current state.
var since := 0.0             ## Seconds in it.
var blow := ""
var jolt := Vector3.ZERO     ## Push from the last hit, in this body's space.
var lit := 0.0
var gone := 0.0              ## 0 alive, 1 dissolved.
var _lift := 0.0

func _init() -> void:
	figure.fades = true

func ready_seen() -> void:
	figure.tell("seen", 1.0)

func struck(dir: Vector3, power: float) -> void:
	jolt = (jolt + global_basis.inverse() * dir * power).limit_length(1.4)

func settle(delta: float) -> void:
	jolt *= exp(-9.0 * delta)

func bend() -> Vector3:
	## The jolt as a turn of the spine.
	return Vector3(jolt.z * 0.55, jolt.x * 0.25, -jolt.x * 0.50)

func dying(amount: float) -> void:
	gone = amount
	figure.tell("seen", 1.0 - smoothstep(0.25, 1.0, amount))
	figure.position.y = _lift - 0.55 * smoothstep(0.0, 0.5, amount)

func claw(i: int, at: Vector3, delta: float, spread := 1.4, speed := 22.0, curl := 0.28) -> void:
	var x := 1.0 if i == 0 else -1.0
	arms[i].spread = spread
	arms[i].pole = Vector3(x * 0.9, 0.2, -0.7)
	grip(i, Basis(Vector3.UP, -x * 0.25) * Basis(Vector3.RIGHT, -0.45), at, curl, delta, speed)
