class_name SigbinBody
extends HoundBody
## The sigbin: goes about backwards with its head slung low, and only turns round to seize you.

var _back := 1.0                     ## 1 with its rump towards you, 0 facing you.
var _tail: SpineMesh
var _ears: Array[Node3D] = []
var _lash := 0.0
static var _whip: ArrayMesh
static var _leaf: ArrayMesh

func _wear() -> void:
	size = 0.9
	wear("aso", Color("221d22"), {cloth = "0e0c0f", hair = "0b090c"}, false, true)
	figure.tell("wet", 0.55)
	figure.tell("age", 1.0)
	eyes_like(Color("ff2c1c"), 7.0, 0.0, 0.04)
	if not _whip:
		var st := SpineMesh.tool()
		SpineMesh.pipe(st, 26, 7)
		_whip = st.commit()
		st = SpineMesh.tool()
		var root: Array[Vector3] = []
		var tips: Array[Vector3] = []
		for i in 7:
			var f := i / 6.0
			root.append(Vector3(0.0, 0.0, lerpf(0.05, -0.05, f)))
			tips.append(Vector3(0.30 * sin(PI * lerpf(0.18, 0.80, f)) + 0.04, 0.10 * cos(f * PI) + 0.05, lerpf(0.10, -0.20, f)))
		SpineMesh.fan(st, root, tips, 0.1)
		_leaf = st.commit()
	_tail = SpineMesh.new(_whip, 2.4)
	_tail.look.set_shader_parameter("back", Color("2b2429"))
	_tail.look.set_shader_parameter("under", Color("3a3036"))
	_tail.look.set_shader_parameter("scales", Vector2(8, 40))
	add_child(_tail)
	var on := BoneAttachment3D.new()
	figure.skeleton.add_child(on)
	on.bone_name = "head"
	var look: ShaderMaterial = _tail.look.duplicate()
	look.set_shader_parameter("rigid", true)
	look.set_shader_parameter("fin", Color("57434a"))
	for x: float in [1.0, -1.0]:
		var ear := MeshInstance3D.new()
		ear.mesh = _leaf
		ear.material_override = look
		on.add_child(ear)
		ear.position = Vector3(x * 0.068, 0.10, 0.0)
		ear.scale.x = x
		_ears.append(ear)

func pose(delta: float) -> void:
	var round_ := state in ["wind", "strike", "rest"] and blow != "hagupit" or state in ["stun", "cower", "feed", "break", "flinch"]
	_back = move_toward(_back, 0.0 if round_ else 1.0, delta * (7.0 if round_ else 2.6))
	figure.rotation.y = PI * smoothstep(0.0, 1.0, _back)
	var forward := pace
	pace *= lerpf(1.0, -0.8, _back)
	super(delta)
	_gait.low -= 0.07 * _back
	pace = forward
	if _back > 0.6 and _stood < 0.3:
		# The head hangs between the forelegs and looks at you from under itself.
		figure.turn("neck", Quaternion.from_euler(Vector3(0.80, 0.10 * sin(time * 0.8), 0)))
		figure.turn("head", Quaternion.from_euler(Vector3(0.62 + 0.08 * sin(time * 1.9), 0, 0.25 * sin(time * 0.7))))
	# Its ears clap when it is about to come.
	var clap := absf(sin(time * (16.0 if state == "wind" else 2.2)))
	for i in 2:
		_ears[i].rotation.z = (1.0 if i == 0 else -1.0) * lerpf(0.55, -0.10, clap)
	_draw_tail(delta)
	_tail.look.set_shader_parameter("gone", gone * 0.95)
	_ears[0].visible = gone < 0.5
	_ears[1].visible = gone < 0.5

func _draw_tail(delta: float) -> void:
	var hips := figure.global_transform * figure.at("hips")
	var behind := -figure.global_basis.z.normalized()
	var ahead := global_basis.z
	var side := global_basis.x
	var swing := 0.0
	if blow == "hagupit" and state == "wind":
		_lash = lerpf(_lash, 1.0, 1.0 - exp(-9.0 * delta))
		swing = -1.1 * p
	elif blow == "hagupit" and state == "strike":
		_lash = 1.0
		swing = lerpf(-1.1, 1.3, p)
	else:
		_lash = lerpf(_lash, 0.0, 1.0 - exp(-6.0 * delta))
	var line := PackedVector3Array()
	var radii := PackedFloat32Array()
	for i in 9:
		var u := i / 8.0
		var idle := hips.origin + behind * (0.12 + 0.75 * u) + Vector3(0, 0.05 + 0.75 * u * u + 0.05 * sin(time * 2.0 + u * 4.0), 0) + side * 0.24 * u * sin(time * 1.6 - u * 3.0)
		var aim_ := (ahead * cos(swing * u) + side * sin(swing * u)).normalized()
		var out := hips.origin + aim_ * 2.2 * u + Vector3(0, 0.35 * sin(u * PI) + (0.7 * u * p if state == "wind" else 0.0), 0)
		line.append(idle.lerp(out, _lash))
		radii.append(lerpf(0.045, 0.012, u))
	_tail.bend(line, radii, side)
