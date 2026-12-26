class_name PhantomBody
extends LadyBody
## The multo in the watch: thin as breath until a light holds her.

var p := 0.0
var since := 0.0
var blow := ""
var jolt := Vector3.ZERO
var lit := 0.0
var gone := 0.0
var _body := 0.0

func struck(dir: Vector3, power: float) -> void:
	jolt = (jolt + global_basis.inverse() * dir * power).limit_length(1.2)

func dying(amount: float) -> void:
	gone = amount
	figure.tell("seen", (1.0 - amount) * 0.9)

func _dress() -> void:
	super()
	figure.tell("cold", 0.75)
	figure.looks.hair.set_shader_parameter("cold", 0.2)
	eyes_like(Color("9fd0ff"), 1.8, 0.4, 0.05)

func pose(delta: float) -> void:
	jolt *= exp(-7.0 * delta)
	_body = lerpf(_body, 1.0 if lit > 0.0 or state in ["stun", "strike"] else 0.42, 1.0 - exp(-8.0 * delta))
	row = [0, 0, 0, 0, 0, state, pace, _body, 0.0]
	var was := state
	if state == "stun":
		state = "held"
	super(delta)
	state = was
	if gone > 0.0:
		dying(gone)
	figure.turn("spine", Quaternion.from_euler(Vector3(0.05 + jolt.z * 0.5, jolt.x * 0.3, -jolt.x * 0.5) + (Vector3(0.5, 0, 0) if state == "stun" else Vector3.ZERO)))
	var chest := figure.at("chest").origin
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		if state == "wind" and blow == "haplos":
			_claw(i, chest + Vector3(x * 0.42, 0.34 * p, 0.10), delta)
		elif state == "strike" and blow == "haplos":
			_claw(i, chest + Vector3(x * lerpf(0.42, -0.10, p), 0.22 - 0.35 * p, 0.55), delta)
		elif blow == "hiyaw" and state in ["wind", "strike"]:
			_claw(i, figure.at("head").origin + Vector3(x * 0.16, -0.02, 0.12), delta)
	if blow == "hiyaw" and state in ["wind", "strike"]:
		figure.express("jaw", 1.2 * p if state == "wind" else 2.3)

func _claw(i: int, at: Vector3, delta: float) -> void:
	arms[i].spread = 1.5
	grip(i, Basis(Vector3.UP, (-0.25 if i == 0 else 0.25)) * Basis(Vector3.RIGHT, -0.4), at, 0.2, delta, 20.0)
