class_name LadyBody
extends TownBody

var _head: Node3D
var _arms: Array[VisitorArm] = []
var _ghost: Array[ShaderMaterial] = []
var _seen := 0.0
var _tilt := 0.0

func _mat(tint: Color, glow: float, flow: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ghost.gdshader")
	m.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("flow", flow)
	m.set_shader_parameter("seen", 0.0)
	_ghost.append(m)
	return m

func _ready() -> void:
	var dress := _mat(Color("cdd4d6"), 0.22, 1.0)
	var flesh := _mat(Color("a9aaa6"), 0.10, 0.0)
	var locks := _mat(Color("0c0d10"), 0.05, 0.0)
	part("lady", "dress", self, dress)
	_head = pivot(self, Vector3(0, 1.415, 0))
	part("lady", "skin", _head, flesh)
	part("lady", "hair", _head, locks)
	for e in eyes(_head, [Vector3(-0.031, 0.1395, 0.0725), Vector3(0.031, 0.1395, 0.0725)], 0.0128, Color("101215"), 0.0):
		e.material_override = _mat(Color("050607"), 0.0, 0.0)
	for i in 2:
		var arm := VisitorArm.new()
		add_child(arm)
		arm.position = Vector3(-0.118 if i == 0 else 0.118, 1.232, -0.006)
		arm.scale = Vector3.ONE * 0.92
		arm.setup("bare", i == 1, flesh, flesh)
		arm.pole = Vector3(-0.6 if i == 0 else 0.6, -1.0, -0.4)
		_arms.append(arm)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func seen_amount() -> float:
	return _seen

func pose(delta: float) -> void:
	var want: float = row[7] if row.size() > 7 else 1.0
	var gaze: float = row[8] if row.size() > 8 else 0.0
	_seen = lerpf(_seen, want * (1.0 - gaze * 0.65), 1.0 - exp(-(9.0 if want < _seen else 3.0) * delta))
	visible = _seen > 0.01
	for m in _ghost:
		m.set_shader_parameter("seen", _seen)
	var held := state == "held"
	_tilt = lerpf(_tilt, 0.42 if held else 0.10, 1.0 - exp(-2.0 * delta))
	aim_head(_head, 0.5, delta, 2.0)
	_head.rotation.z = _tilt * (1.0 if fmod(time, 9.0) < 5.0 else -1.0)
	var reach := clampf(pace * 0.8, 0.0, 1.0) if not held else 0.0
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		_arms[i].target = Transform3D(Basis(Vector3.RIGHT, lerpf(1.45, 0.15, reach)), Vector3(x * lerpf(0.21, 0.13, reach), lerpf(0.80, 1.16, reach), lerpf(0.05, 0.42, reach) + 0.02 * sin(time * 1.1 + i)))
		_arms[i].curl = 0.30 + 0.1 * sin(time * 0.9)
		_arms[i].speed = 2.0
		_arms[i].pose(delta, time)
