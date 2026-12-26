class_name WidowBody
extends MananangBody
## The widow in all her states: whole on two legs with the wings folded, flying without them, and crawling.

var p := 0.0
var since := 0.0
var blow := ""
var jolt := Vector3.ZERO
var lit := 0.0
var gone := 0.0
var stage := 1
var whole := true
var high := 0.0
var _legs: HalfBody
var _gait_pace := 0.0
var _height := WAIST
var _tongue := MeshInstance3D.new()

func _ready() -> void:
	super()
	eyes_like(Color("ffd23a"), 2.8, 0.0, 0.06)
	_legs = HalfBody.new()
	add_child(_legs)
	var c := CylinderMesh.new()
	c.top_radius = 0.006
	c.bottom_radius = 0.022
	c.height = 1.0
	_tongue.mesh = c
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("7a1a1c")
	m.roughness = 0.2
	_tongue.material_override = m
	add_child(_tongue)
	_tongue.visible = false

func struck(dir: Vector3, power: float) -> void:
	jolt = (jolt + global_basis.inverse() * dir * power).limit_length(1.4)

func dying(amount: float) -> void:
	gone = amount

func pose(delta: float) -> void:
	jolt *= exp(-8.0 * delta)
	_legs.visible = whole and gone < 0.6
	if whole:
		_legs._gait.length = 1.0
		_legs._gait.crouch = 0.18 if state == "stun" else 0.03
		_legs._gait.pose(delta, pace, Vector3(0.01 * sin(time), 0, 0), Vector3.ZERO)
		_legs.set_process(false)
	var flying := stage == 2 and not state in ["stun", "land"]
	var was := sin(_flap)
	_flap += delta * TAU * 0.5 * (4.2 if flying and state != "strike" else 0.9)
	beat = 1.0 if flying and was > 0.0 and sin(_flap) <= 0.0 else 0.0
	var f := sin(_flap)
	var tilt := 0.10
	var up: float = WAIST
	var fold := 1.0
	match state:
		"stun": tilt = 1.15; up = 0.42 if not whole else WAIST - 0.16
		"tear": tilt = -0.35 + 0.12 * sin(time * 30.0); up = WAIST + 0.35 * p * p; fold = 1.0 - p
	if stage >= 2 and not whole and not flying and state != "stun":
		tilt = 0.95
		up = 0.46 + 0.05 * absf(sin(time * 5.0)) * clampf(pace, 0.0, 1.0)
	if flying:
		up = 0.75 - 0.12 * f
		fold = 0.0
		tilt = 0.62
		if blow == "sisid" and state == "wind":
			tilt = -0.25
		elif blow == "sisid" and state == "strike":
			tilt = 1.45 if p < 0.6 else 0.5
			fold = 0.25
		elif blow == "tili":
			tilt = 0.15
	if blow == "yakap" and state == "wind":
		tilt = -0.20
	elif blow == "yakap" and state == "strike":
		tilt = 0.7
	if blow == "pagaspas" and state in ["wind", "strike"]:
		fold = 0.0
	if gone > 0.0:
		up *= 1.0 - gone * 0.7
		tilt = 1.3
	_height = lerpf(_height, up, 1.0 - exp(-10.0 * delta))
	_pitch = lerpf(_pitch, tilt, 1.0 - exp(-11.0 * delta))
	_body.position = Vector3(0, _height, 0)
	_body.rotation = Vector3(_pitch, 0, 0.05 * sin(time * 0.7))
	_body.scale = Vector3.ONE * maxf(0.02, 1.0 - smoothstep(0.55, 1.0, gone))
	figure.turn("spine", Quaternion.from_euler(Vector3(0.06 * sin(time * 1.1) + jolt.z * 0.4, 0.10 * sin(time * 0.8) + _twist(), 0.05 * sin(time * 0.6) - jolt.x * 0.4)))
	for i in 2:
		if fold > 0.5:
			_wing(i, -0.95 + 0.04 * f, 0.62, 1.0, delta)
		elif blow == "pagaspas" and state in ["wind", "strike"]:
			_wing(i, -0.7 if state == "wind" else lerpf(-0.7, 0.9, ease(p, 0.5)), 0.25, 0.0, delta)
		elif state == "strike" and blow == "sisid":
			_wing(i, -0.95, 0.35, 0.25, delta)
		else:
			_wing(i, 0.60 * f - 0.05, 0.10 + 0.10 * f, 0.0, delta)
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		var at := Vector3(x * 0.27, WAIST + 0.10 + 0.02 * sin(time + i), 0.30)
		var turn := Basis(Vector3.RIGHT, 0.6)
		var speed := 12.0
		if state == "wind":
			speed = 14.0
			if blow in ["kalmot", "kalmot2", "huli"]:
				var lead := (i == 1) if blow != "kalmot2" else (i == 0)
				at = Vector3(x * (0.50 if lead else 0.22), WAIST + (0.72 if lead else 0.25), -0.05 if lead else 0.30)
				turn = Basis(Vector3.RIGHT, -0.9)
			elif blow == "yakap":
				at = Vector3(x * 0.74, WAIST + 0.48, 0.12)
				turn = Basis(Vector3.UP, -x * 0.5)
			elif blow == "sisid":
				at = Vector3(x * 0.5, WAIST + 0.6, 0.0)
		elif state == "strike":
			speed = 30.0
			if blow in ["kalmot", "kalmot2", "huli"]:
				var lead := (i == 1) if blow != "kalmot2" else (i == 0)
				if lead:
					at = Vector3(x * lerpf(0.45, -0.32, p), WAIST + lerpf(0.62, 0.0, p), 0.62)
				turn = Basis(Vector3.RIGHT, -0.2)
			elif blow == "yakap":
				at = Vector3(x * lerpf(0.6, 0.08, p), WAIST + 0.32, 0.60)
				turn = Basis(Vector3.UP, -x * 0.8)
			else:
				at = Vector3(x * 0.20, WAIST + 0.72, 0.40)
				turn = Basis(Vector3.RIGHT, -0.9)
		elif state == "stun" or not whole and not flying:
			at = Vector3(x * 0.30, WAIST + 0.30 + 0.10 * sin(time * 6.0 + i * PI) * clampf(pace, 0.0, 1.0), 0.48)
			turn = Basis(Vector3.RIGHT, -0.4)
		arms[i].pole = Vector3(x, 0.1, -0.7)
		arms[i].spread = 1.6
		grip(i, turn, at, 0.22, delta, speed)
	aim(delta, 1.0, 8.0, -1.45, 0.4, Vector2.ZERO, (0.5 * sin(time * 7.0) if state == "stun" else 0.18 * sin(time * 0.7)))
	var scream := blow == "tili" and state in ["wind", "strike"] or state == "tear"
	figure.express("jaw", 2.3 if scream or state == "strike" else 0.45 + 0.25 * sin(time * 2.0))
	figure.express("angry", 1.0)
	figure.express("wide", 1.0)
	var lick := blow == "dila" and state == "strike"
	_tongue.visible = lick
	if lick:
		var mouth := _body.transform * figure.transform * (figure.at("head") * Vector3(0, -0.06, 0.12))
		var end := Vector3(0, 1.15, 4.7 * sin(p * PI))
		var d := end - mouth
		var y := d.normalized()
		var x := y.cross(Vector3.UP).normalized()
		_tongue.transform = Transform3D(Basis(x, d, x.cross(y)), (mouth + end) * 0.5)

func _twist() -> float:
	if not blow in ["kalmot", "kalmot2", "huli"]:
		return 0.0
	var s := 1.0 if blow != "kalmot2" else -1.0
	return s * (-0.5 * p if state == "wind" else (lerpf(-0.5, 0.7, p) if state == "strike" else 0.0))
