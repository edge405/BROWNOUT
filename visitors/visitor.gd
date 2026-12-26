class_name Visitor
extends Node3D
## A customer's body: posing, gaze, wetness and the extra hand. Knows nothing about scoring.

signal arrived
signal departed

const COUNTER_Y := 1.012
const STAND := Vector3(0, 0, -0.60)
const EYES := [Vector3(-0.031, 0.1395, 0.0725), Vector3(0.031, 0.1395, 0.0725)]

enum Hands { WALK, HIDDEN, COUNTER, OFFER, REACH, BEG }

var person: Dictionary
var is_wet := true
var third: VisitorArm
var gaze_target: Node3D
var hands := Hands.WALK
var creep := 0.0            ## 0..1, how far an impatient impostor has come through the window.
var smile := 0.0
var walking := false

var _time := randf() * 10.0
var _body := Node3D.new()
var _head := Node3D.new()
var _arms: Array[VisitorArm] = []
var _eyes: Array[MeshInstance3D] = []
var _skin := ShaderMaterial.new()
var _coat := ShaderMaterial.new()
var _third_skin: ShaderMaterial
var _blink_in := 2.0
var _blink := 0.0
var _talk := 0.0
var _lean := 0.0
var _drips: Array[CPUParticles3D] = []
var _puddle: MeshInstance3D
var _third_hidden := true
var _third_x := 0.05
var _move: Tween
var _legs: Array[Limb] = []
var stride := 0.0          ## Ground speed when something else moves the body.
var _step := 0.0

func setup(id: String, wet: bool) -> void:
	person = People.get_person(id)
	is_wet = wet
	var w := 1.0 if wet else 0.0
	_skin.shader = preload("res://shaders/skin.gdshader")
	_coat.shader = preload("res://shaders/coat.gdshader")
	for m: ShaderMaterial in [_skin, _coat]:
		m.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
		m.set_shader_parameter("drops_tex", preload("res://assets/textures/drops.png"))
		m.set_shader_parameter("wet", w)
	_skin.set_shader_parameter("tone", Color(person.tone))
	_coat.set_shader_parameter("tint", Color(person.coat))
	if person.has("print"):
		_coat.set_shader_parameter("print_tex", preload("res://assets/textures/floral_a.png"))
		_coat.set_shader_parameter("print_scale", person.print)
	var hair := ShaderMaterial.new()
	hair.shader = preload("res://shaders/hair.gdshader")
	hair.set_shader_parameter("tint", Color(person.hair))
	hair.set_shader_parameter("wet", w)
	var trousers := StandardMaterial3D.new()
	trousers.albedo_color = Color("23262e")
	trousers.roughness = 0.8
	var looks := {skin = _skin, hair = hair, hood = _coat, cloth = _coat, legs = trousers}
	scale = Vector3.ONE * person.height
	add_child(_body)
	_attach(_body, "res://assets/models/%s_body.glb" % id, looks)
	_body.add_child(_head)
	_head.position = Vector3(0, 1.415, 0.0)
	_attach(_head, "res://assets/models/%s_head.glb" % id, looks)
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 24
	ball.rings = 12
	for at: Vector3 in EYES:
		var eye := MeshInstance3D.new()
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/eye.gdshader")
		eye.mesh = ball
		eye.material_override = mat
		eye.scale = Vector3.ONE * 0.0128
		eye.position = at
		_head.add_child(eye)
		_eyes.append(eye)
	for left in [true, false]:
		var arm := VisitorArm.new()
		_body.add_child(arm)
		# The model's right hand (thumb at -X) sits on the visitor's left from our side of the counter.
		arm.position = Vector3(0.168 if left else -0.168, 1.245, 0.0)
		arm.setup(person.arm, not left, _skin, _coat)
		arm.pole = Vector3(0.7 if left else -0.7, -1.0, -0.25)
		_arms.append(arm)
	_pose_targets()
	for arm in _arms:
		arm.snap()
	if wet:
		_make_wet()

func _attach(to: Node3D, path: String, looks: Dictionary) -> void:
	var model: Node3D = load(path).instantiate()
	to.add_child(model)
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = looks[String(mesh.name).rstrip("0123456789")]

func _make_wet() -> void:
	var streak := CapsuleMesh.new()
	streak.radius = 0.0013
	streak.height = 0.013
	streak.radial_segments = 6
	streak.rings = 2
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.74, 0.86, 0.55)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.emission_enabled = true
	mat.emission = Color(0.35, 0.45, 0.55)
	mat.emission_energy_multiplier = 0.35
	streak.material = mat
	for at: Array in [[Vector3(0, 1.60, 0.12), Vector3(0.09, 0.02, 0.01), 9], [Vector3(0.22, 1.10, 0.20), Vector3(0.05, 0.01, 0.08), 6], [Vector3(-0.22, 1.10, 0.20), Vector3(0.05, 0.01, 0.08), 6]]:
		var p := CPUParticles3D.new()
		p.mesh = streak
		p.amount = at[2]
		p.lifetime = 0.40 if at[2] == 9 else 0.17
		p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		p.emission_box_extents = at[1]
		p.direction = Vector3.DOWN
		p.spread = 3.0
		p.initial_velocity_min = 0.1
		p.initial_velocity_max = 0.4
		p.gravity = Vector3(0, -7.5, 0)
		p.randomness = 1.0
		_body.add_child(p)
		p.position = at[0]
		_drips.append(p)
	_puddle = MeshInstance3D.new()
	var quad := PlaneMesh.new()
	quad.size = Vector2(0.95, 0.42)
	_puddle.mesh = quad
	var pm := ShaderMaterial.new()
	pm.shader = preload("res://shaders/puddle.gdshader")
	pm.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	pm.set_shader_parameter("drops_tex", preload("res://assets/textures/drops.png"))
	_puddle.material_override = pm
	_puddle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_puddle.visible = false
	_puddle.top_level = true
	add_child(_puddle)
	_puddle.global_position = Vector3(0, COUNTER_Y + 0.002, -0.10)

## Swaps the standing legs for a walking pair. The window only ever shows people from the waist up.
func give_legs() -> void:
	for old: MeshInstance3D in _body.find_children("legs*", "MeshInstance3D", true, false):
		old.visible = false
	var trousers := TownBody.cloth(Color("2a2e38"), 1.0 if is_wet else 0.0)
	var feet := TownBody.skin(Color(person.tone), 1.0 if is_wet else 0.0)
	for x: float in [-0.085, 0.085]:
		var leg := Limb.create(_body, Vector3(x, 0.70, 0.0), "walk_legs", "thigh", "shin", Vector3(0, -0.30, 0.0), trousers, feet)
		_legs.append(leg)

# --- entrances and exits

func walk_in(side: float, seconds: float) -> void:
	position = Vector3(side * 4.2, 0, -3.4)
	hands = Hands.WALK
	walking = true
	rotation.y = atan2(-side * 3.6, 1.7)
	_restart_move()
	_move.tween_property(self, "position", Vector3(side * 0.35, 0, -1.45), seconds * 0.72)
	_move.tween_property(self, "position", STAND, seconds * 0.28).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	_move.parallel().tween_property(self, "rotation:y", 0.0, seconds * 0.28)
	_move.tween_callback(_on_arrived)

func stand_now() -> void:
	if _move:
		_move.kill()
	position = STAND
	rotation = Vector3.ZERO
	_on_arrived()

func _on_arrived() -> void:
	walking = false
	if _puddle:
		_puddle.visible = true
	arrived.emit()

func walk_out(side: float, seconds: float) -> void:
	hands = Hands.WALK
	walking = true
	gaze_target = null
	hide_third()
	_restart_move()
	_move.tween_property(self, "rotation:y", side * PI * 0.62, seconds * 0.25)
	_move.parallel().tween_property(self, "position", Vector3(side * 0.7, 0, -1.4), seconds * 0.30)
	_move.tween_property(self, "position", Vector3(side * 4.6, 0, -3.0), seconds * 0.70)
	_move.tween_callback(func() -> void: departed.emit())

func _restart_move() -> void:
	if _move:
		_move.kill()
	_move = create_tween()

# --- acting

func say(seconds: float) -> void:
	_talk = seconds

## Water gathers where wet sleeves rest. A dry visitor leaves none.
func at_counter(on: bool) -> void:
	if _puddle:
		_puddle.visible = on

func recolor(coat: Color) -> void:
	_coat.set_shader_parameter("tint", coat)

func place_hands() -> void:
	hands = Hands.COUNTER

func grow_third(style: String) -> void:
	## "wrong": a long grey hand between the others. "twin": an ordinary-looking spare beside the left one.
	if third:
		return
	third = VisitorArm.new()
	_body.add_child(third)
	_third_skin = _skin.duplicate()
	if style == "wrong":
		_third_skin.set_shader_parameter("pallor", 0.85)
		third.position = Vector3(0.01, 1.19, -0.05)
		_third_x = 0.03
	else:
		_third_skin.set_shader_parameter("pallor", 0.38)
		third.position = Vector3(0.07, 1.20, -0.05)
		_third_x = 0.105
	third.setup("wrong" if style == "wrong" else String(person.arm), false, _third_skin, _coat)
	third.pole = Vector3(0.8, -0.4, 0.0)
	third.speed = 2.6
	third.target = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(_third_x * 0.5, 0.86, 0.10))
	third.snap()
	_third_hidden = false

func hide_third() -> void:
	_third_hidden = true

func visible_hands() -> int:
	if hands == Hands.HIDDEN or hands == Hands.WALK:
		return 0
	return 2 + (1 if third and not _third_hidden else 0)

func hand_point() -> Vector3:
	return _arms[1].palm_position()

func _pose_targets() -> void:
	var s := scale.x
	var top := COUNTER_Y / s + 0.017
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		var arm := _arms[i]
		match hands:
			Hands.WALK:
				var swing := sin(_time * 6.4 + i * PI) * (0.16 if walking else 0.0)
				arm.target = Transform3D(Basis(Vector3.RIGHT, 1.45), Vector3(x * 0.235, 0.80, 0.05 + swing))
				arm.curl = 0.5
			Hands.BEG:
				arm.target = Transform3D(Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.UP, -x * 0.2), Vector3(x * 0.17, 1.12 + 0.02 * sin(_time * 2.0 + i), 0.36))
				arm.curl = 0.22
			Hands.HIDDEN:
				arm.target = Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(x * 0.16, 0.86, 0.15))
				arm.curl = 0.4
			_:
				arm.target = Transform3D(Basis(Vector3.UP, -x * 0.10), Vector3(x * 0.215, top, 0.375))
				arm.curl = 0.10
				if hands != Hands.COUNTER and i == 1:
					# Palm up, over the counter.
					arm.target = Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, PI * 0.96) * Basis(Vector3.RIGHT, -0.12), Vector3(-0.13, top + 0.055, 0.43))
					arm.curl = 0.28 if hands == Hands.OFFER else 0.75
	if third:
		if _third_hidden:
			third.target = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(_third_x * 0.5, 0.80, 0.08))
		else:
			if hands == Hands.BEG:
				third.target = Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0.02, 0.98, 0.44))
				return
			third.target = Transform3D(Basis(Vector3.UP, 0.06), Vector3(_third_x, top, 0.385 + creep * 0.20))
			third.curl = 0.06 + 0.25 * absf(sin(_time * 1.7)) * creep

func _process(delta: float) -> void:
	_time += delta
	_pose_targets()
	for arm in _arms:
		arm.pose(delta, _time)
	if third:
		third.pose(delta, _time)
	if not _legs.is_empty():
		walking = stride > 0.15
		_step = fposmod(_step + delta * (stride * 3.3 + 0.4), TAU)
		for i in 2:
			_legs[i].stride(_step + i * PI, clampf(stride / 1.8, 0.0, 1.35))
	# Weight, breath, footsteps.
	_lean = lerpf(_lean, creep, 1.0 - exp(-1.5 * delta))
	var breath := sin(_time * 1.5)
	var bob := absf(sin(_time * 6.4)) * 0.030 if walking else 0.0
	_body.position = Vector3(sin(_time * 0.55) * 0.006, bob + breath * 0.0022, _lean * 0.07)
	_body.rotation = Vector3(0.045 + _lean * 0.17 + breath * 0.004, 0.02 * sin(_time * 0.4), 0.010 * sin(_time * 0.55) + (0.035 * sin(_time * 6.4) if walking else 0.0))
	_look(delta)
	_face(delta)
	if _puddle and _puddle.visible:
		var pm: ShaderMaterial = _puddle.material_override
		pm.set_shader_parameter("amount", minf(1.0, float(pm.get_shader_parameter("amount") if pm.get_shader_parameter("amount") != null else 0.0) + delta * 0.16))

func _look(delta: float) -> void:
	var want := Vector2(0.03 * sin(_time * 0.7), 0.02)
	if gaze_target:
		var local := _body.to_local(gaze_target.global_position) - _head.position - Vector3(0, 0.14, 0)
		want = Vector2(atan2(local.x, maxf(local.z, 0.05)), -atan2(local.y, Vector2(local.x, local.z).length()))
	var turn := Vector2(clampf(want.x, -0.75, 0.75), clampf(want.y, -0.4, 0.35))
	var k := 1.0 - exp(-3.2 * delta)
	_head.rotation.y = lerp_angle(_head.rotation.y, turn.x * 0.72, k)
	_head.rotation.x = lerp_angle(_head.rotation.x, turn.y * 0.6 - _body.rotation.x * 0.7, k)
	_head.rotation.z = lerpf(_head.rotation.z, 0.24 * creep + 0.02 * sin(_time * 0.31), k)
	for i in 2:
		_eyes[i].rotation = Vector3(clampf(want.y - _head.rotation.x, -0.3, 0.3), clampf(want.x - _head.rotation.y, -0.42, 0.42), 0)

func _face(delta: float) -> void:
	_blink_in -= delta
	if _blink_in <= 0.0:
		# Impostors forget to blink.
		_blink_in = randf_range(2.0, 5.0) if not third and is_wet else randf_range(9.0, 14.0)
		_blink = 1.0
	_blink = maxf(0.0, _blink - delta * 6.5)
	_skin.set_shader_parameter("blink", sin(minf(_blink, 1.0) * PI))
	_talk = maxf(0.0, _talk - delta)
	_skin.set_shader_parameter("jaw", (0.25 + 0.55 * absf(sin(_time * 9.3) * sin(_time * 5.1 + 1.0))) * minf(_talk * 5.0, 1.0))
	_skin.set_shader_parameter("smile", smile)
	for eye in _eyes:
		eye.material_override.set_shader_parameter("glow", creep * 0.6)
