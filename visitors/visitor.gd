class_name Visitor
extends Node3D
## A neighbour, or something wearing one: posture, gaze, mood, wetness and the extra hand. Knows nothing about scoring.

signal arrived
signal departed

const COUNTER_Y := 1.012
const STAND := Vector3(0, 0, -0.60)
const SOLE := 0.013

enum Hands { WALK, HIDDEN, COUNTER, OFFER, REACH, BEG }

var person: Dictionary
var is_wet := true
var third: LooseArm
var gaze_target: Node3D
var hands := Hands.WALK
var creep := 0.0            ## 0..1, how far an impatient impostor has come through the window.
var smile := 0.0
var walking := false
var stride := 0.0          ## Ground speed when something else moves the body.
var crouch := 0.0
var grips: Array = []       ## Left and right, each [wrist in the figure's space, how closed], when what is held decides where the hands are.

var figure := Figure.new()
var _gait: Gait
var _arms: Array[Reach] = []
var _time := randf() * 10.0
var _blink_in := 2.0
var _blink := 0.0
var _talk := 0.0
var _lean := 0.0
var _mood := 0.0
var _look := Vector2.ZERO
var _head := Vector2.ZERO
var _tilt := 0.0
var _glance := Vector2.ZERO
var _glance_in := 1.0
var _drips: Array[CPUParticles3D] = []
var _puddle: MeshInstance3D
var _third_hidden := true
var _third_x := 0.05
var _move: Tween
var _was := Vector3.INF
var _pace := 0.0

func setup(id: String, wet: bool) -> void:
	person = People.get_person(id)
	is_wet = wet
	scale = Vector3.ONE * person.height
	add_child(figure)
	figure.position.y = SOLE
	figure.setup(id, id, Color(person.tone), person.get("female", false))
	figure.tell("wet", 1.0 if wet else 0.0)
	figure.tell("age", person.get("age", 0.0))
	for row: Array in [["cloth", "coat"], ["legs", "under"], ["shirt", "shirt"], ["towel", "extra"], ["cap", "cap"], ["slippers", "feet"], ["hair", "hair"]]:
		if figure.looks.has(row[0]) and person.has(row[1]):
			figure.looks[row[0]].set_shader_parameter("tint", Color(person[row[1]]))
	figure.looks.cloth.set_shader_parameter("rubber", person.get("rubber", 0.0))
	figure.looks.slippers.set_shader_parameter("rubber", 1.0)
	figure.looks.hair.set_shader_parameter("grey", person.get("grey", 0.0))
	if person.has("print"):
		figure.looks.cloth.set_shader_parameter("print_tex", preload("res://assets/textures/floral_a.png"))
		figure.looks.cloth.set_shader_parameter("print_scale", person.print)
	_gait = Gait.new(figure)
	for i in 2:
		var r := Reach.new(figure.arms[i])
		r.pole = Vector3(0.7 if i == 0 else -0.7, -1.0, -0.35)
		_arms.append(r)
	_pose_hands()
	for r in _arms:
		r.snap()
	if wet:
		_make_wet()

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
	for at: Array in [[Vector3(0, 1.62, 0.12), Vector3(0.08, 0.02, 0.01), 9], [Vector3(0.22, 1.10, 0.20), Vector3(0.05, 0.01, 0.08), 6], [Vector3(-0.22, 1.10, 0.20), Vector3(0.05, 0.01, 0.08), 6]]:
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
		add_child(p)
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
	figure.looks.cloth.set_shader_parameter("tint", coat)

func place_hands() -> void:
	hands = Hands.COUNTER

func grow_third(style: String) -> void:
	## "wrong": a long grey hand between the others. "twin": an ordinary-looking spare beside the left one.
	if third:
		return
	third = LooseArm.new()
	add_child(third)
	var wrong := style == "wrong"
	third.setup("wrong" if wrong else "twin", "arm_wrong" if wrong else String(person_id()), Color(person.tone), person.get("female", false))
	third.skin.set_shader_parameter("pallor", 0.70 if wrong else 0.30)
	third.skin.set_shader_parameter("wet", 1.0 if is_wet else 0.0)
	third.skin.set_shader_parameter("age", 1.0 if wrong else float(person.get("age", 0.0)))
	third.position = Vector3(0.01, 1.17, -0.04) if wrong else Vector3(0.07, 1.18, -0.04)
	_third_x = 0.03 if wrong else 0.105
	third.reach.pole = Vector3(0.25, -1.0, -0.5)
	third.reach.speed = 2.6
	third.reach.target = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(_third_x * 0.5, 0.86, 0.10))
	third.snap()
	_third_hidden = false

func person_id() -> String:
	return String(People.ALL.find_key(person))

func hide_third() -> void:
	_third_hidden = true

func visible_hands() -> int:
	if hands == Hands.HIDDEN or hands == Hands.WALK:
		return 0
	return 2 + (1 if third and not _third_hidden else 0)

func hand_point() -> Vector3:
	return figure.global_transform * (_arms[1].wrist * Vector3(0, 0, 0.07))

func _pose_hands() -> void:
	if not grips.is_empty():
		for i in 2:
			_arms[i].target = grips[i][0]
			_arms[i].curl = grips[i][1]
			_arms[i].speed = 60.0
		return
	var top := (COUNTER_Y - SOLE) / scale.x + 0.016
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		var arm := _arms[i]
		match hands:
			Hands.WALK:
				# Arms hang and answer the legs.
				var swing := (-_gait.swing if i == 0 else _gait.swing) * 0.20 if _gait else 0.0
				arm.target = Transform3D(Basis(Vector3.UP, -x * 0.25) * Basis(Vector3.BACK, x * 1.35) * Basis(Vector3.RIGHT, 1.35 - swing * 1.2), Vector3(x * 0.235, 0.845 + absf(swing) * 0.10, 0.045 + swing))
				arm.curl = 0.42
			Hands.BEG:
				arm.target = Transform3D(Basis(Vector3.RIGHT, -0.35) * Basis(Vector3.UP, -x * 0.2) * Basis(Vector3.BACK, PI), Vector3(x * 0.17, 1.12 + 0.02 * sin(_time * 2.0 + i), 0.36))
				arm.curl = 0.22
			Hands.HIDDEN:
				arm.target = Transform3D(Basis(Vector3.RIGHT, 1.0), Vector3(x * 0.16, 0.88, 0.14))
				arm.curl = 0.4
			_:
				var tap := maxf(0.0, sin(_time * 5.0)) * 0.10 * smoothstep(0.7, 1.0, sin(_time * 0.37 + i * 2.0)) if creep <= 0.0 else 0.0
				arm.target = Transform3D(Basis(Vector3.UP, -x * 0.16), Vector3(x * 0.215, top, 0.365))
				arm.curl = 0.03 + tap
				if hands != Hands.COUNTER and i == 1:
					# Palm up, over the counter.
					arm.target = Transform3D(Basis(Vector3.UP, 0.12) * Basis(Vector3.BACK, PI * 0.96) * Basis(Vector3.RIGHT, -0.12), Vector3(-0.13, top + 0.055, 0.43))
					arm.curl = 0.28 if hands == Hands.OFFER else 0.75
	if third:
		var r := third.reach
		if _third_hidden:
			r.target = Transform3D(Basis(Vector3.RIGHT, 0.6), Vector3(_third_x * 0.5, 0.80, 0.08))
		elif hands == Hands.BEG:
			r.target = Transform3D(Basis(Vector3.RIGHT, -0.2), Vector3(0.02, 0.98, 0.44))
		else:
			r.target = Transform3D(Basis(Vector3.UP, 0.06), Vector3(_third_x, top + SOLE, 0.385 + creep * 0.20))
			r.curl = 0.04 + 0.30 * absf(sin(_time * 1.7)) * creep

func _process(delta: float) -> void:
	_time += delta
	if _was != Vector3.INF and walking and delta > 0.0:
		_pace = lerpf(_pace, minf(_was.distance_to(position) / delta, 4.0) / scale.x, 1.0 - exp(-10.0 * delta))
	else:
		_pace = stride / scale.x
	_was = position
	_lean = lerpf(_lean, creep, 1.0 - exp(-1.5 * delta))
	# Weight shifts from foot to foot; the soaked shiver, and what only pretends to be cold does not.
	var breath := sin(_time * 1.5)
	var cold := (0.35 + 0.65 * smoothstep(0.2, 0.9, sin(_time * 0.43))) * 0.0035 if is_wet and not third else 0.0
	var tremor := sin(_time * 47.0) * cold
	var sway := Vector3(sin(_time * 0.55) * 0.014 + tremor, breath * 0.002, _lean * 0.06)
	var bend := Vector3(0.05 + _lean * 0.26 + breath * 0.008 + (0.05 if is_wet else 0.0), 0.03 * sin(_time * 0.4) + tremor * 2.0, 0.02 * sin(_time * 0.55))
	_gait.crouch = crouch
	_gait.pose(delta, _pace, sway, bend)
	_turn_head(delta)
	_pose_hands()
	for arm in _arms:
		arm.pose(delta, _time)
	if third:
		third.pose(delta, _time)
	_face(delta)
	if _puddle and _puddle.visible:
		var pm: ShaderMaterial = _puddle.material_override
		pm.set_shader_parameter("amount", minf(1.0, float(pm.get_shader_parameter("amount") if pm.get_shader_parameter("amount") != null else 0.0) + delta * 0.16))

func _turn_head(delta: float) -> void:
	var want := Vector2(0.03 * sin(_time * 0.7), 0.02)
	if gaze_target:
		var eyes := figure.at("head") * Vector3(0, 0.08, 0.11)
		var l := figure.to_local(gaze_target.global_position) - eyes
		want = Vector2(atan2(l.x, maxf(l.z, 0.05)), -atan2(l.y, Vector2(l.x, l.z).length()))
	_glance_in -= delta
	if _glance_in <= 0.0:
		# People look away now and then: the shelves, the street, their own hands. The others never do.
		var away := _glance == Vector2.ZERO and not third and creep <= 0.0 and randf() < 0.55
		_glance = Vector2(randf_range(-0.5, 0.5), randf_range(-0.12, 0.30)) if away else Vector2.ZERO
		_glance_in = randf_range(0.5, 1.1) if away else randf_range(2.0, 5.0)
	want += _glance
	_look = _look.lerp(want, 1.0 - exp(-16.0 * delta))
	var k := 1.0 - exp(-3.4 * delta)
	_head = _head.lerp(Vector2(clampf(want.x, -0.95, 0.95) * 0.72, clampf(want.y, -0.5, 0.45) * 0.65 - 0.05 - _lean * 0.2), k)
	_tilt = lerpf(_tilt, 0.30 * creep + 0.03 * sin(_time * 0.31), k)
	figure.turn("neck", Quaternion.from_euler(Vector3(_head.y * 0.35, _head.x * 0.35, _tilt * 0.4)))
	figure.turn("head", Quaternion.from_euler(Vector3(_head.y * 0.65, _head.x * 0.65, _tilt * 0.6)))
	figure.gaze(_look.x - _head.x, _look.y - _head.y)

func _face(delta: float) -> void:
	_blink_in -= delta
	if _blink_in <= 0.0:
		# Impostors forget to blink.
		_blink_in = randf_range(2.0, 5.0) if not third and is_wet else randf_range(9.0, 14.0)
		_blink = 1.0
	_blink = maxf(0.0, _blink - delta * 6.5)
	_talk = maxf(0.0, _talk - delta)
	var speech := minf(_talk * 5.0, 1.0)
	figure.express("blink", sin(minf(_blink, 1.0) * PI))
	figure.express("jaw", (0.18 + 0.55 * absf(sin(_time * 9.3) * sin(_time * 5.1 + 1.0))) * speech + maxf(0.0, creep - 0.6) * 0.5)
	figure.express("oo", 0.5 * maxf(0.0, sin(_time * 6.1)) * speech)
	_mood = lerpf(_mood, 1.0 - minf(1.0, smile + creep), 1.0 - exp(-2.0 * delta))
	var mood: String = person.get("mood", "sad")
	figure.express(mood, (0.38 + 0.12 * sin(_time * 0.6)) * _mood)
	figure.express("smile", maxf(smile * 1.25, 0.45 * _mood if mood == "smile" else 0.0))
	figure.express("wide", minf(1.0, creep * 1.1))
	figure.looks.eyes.set_shader_parameter("glow", creep * 0.12)
