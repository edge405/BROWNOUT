class_name MananangBody
extends TownBody

var _body := Node3D.new()
var _head: Node3D
var _wings: Array = []
var _arms: Array[VisitorArm] = []
var _flap := 0.0
var beat := 0.0              ## 1 on the downstroke; the sound follows it.

func _ready() -> void:
	var m := skin(Color("7a5f52"), 0.7, 0.55)
	add_child(_body)
	part("tiktik_body", "skin", _body, m)
	part("mananang", "cloth", _body, cloth(Color("6d2a24")))
	_head = pivot(_body, Vector3(0, 0.70, 0.03))
	part("tiktik_head", "skin", _head, m)
	part("tiktik_head", "hair", _head, hair(Color(0.04, 0.035, 0.035)))
	eyes(_head, [Vector3(-0.031, 0.146, 0.0725), Vector3(0.031, 0.146, 0.0725)], 0.0135, Color("d8c070"), 2.4)
	m.set_shader_parameter("jaw", 1.0)
	mats.append(m)
	var membrane := skin(Color("6e3b34"), 0.8, 0.1)
	membrane.shader = preload("res://shaders/wing.gdshader")
	for side: float in [-1.0, 1.0]:
		var a := pivot(_body, Vector3(side * 0.09, 0.50, -0.09))
		part("mananang", "wing1", a, membrane, Vector3.ZERO, side < 0.0)
		var b := pivot(a, Vector3(side * 0.94, 0, 0))
		part("mananang", "wing2", b, membrane, Vector3.ZERO, side < 0.0)
		_wings.append([a, b, side])
	for i in 2:
		var arm := VisitorArm.new()
		_body.add_child(arm)
		arm.position = Vector3(-0.155 if i == 0 else 0.155, 0.555, 0.0)
		arm.setup("bare", i == 1, m, m)
		arm.pole = Vector3(-1.0 if i == 0 else 1.0, 0.2, -0.6)
		_arms.append(arm)

func pose(delta: float) -> void:
	var dive := state == "dive"
	var perch := state == "perch" and pace < 0.5
	var low := state == "low"
	var rate := 2.2 if state in ["rest", "circle"] else (3.4 if state == "shriek" else 1.2)
	var was := sin(_flap)
	_flap += delta * rate * TAU * 0.5
	beat = 1.0 if was > 0.0 and sin(_flap) <= 0.0 else 0.0
	var f := sin(_flap)
	_body.position.y = (-0.10 * f if not dive else 0.0) + (0.35 if low else 0.0)
	_body.rotation.x = lerpf(_body.rotation.x, 1.35 if dive else (0.95 if perch else (0.75 if low else 0.42)), 1.0 - exp(-7.0 * delta))
	for w: Array in _wings:
		var s: float = w[2]
		var up := 0.75 * f + 0.15
		var tip := 0.55 * sin(_flap - 0.9)
		if dive:
			up = 0.55; tip = -0.9
		elif perch or low:
			up = 0.85 + 0.08 * f; tip = -1.9
		(w[0] as Node3D).rotation.z = lerpf((w[0] as Node3D).rotation.z, up * s, 1.0 - exp(-14.0 * delta))
		(w[0] as Node3D).rotation.y = lerpf((w[0] as Node3D).rotation.y, (0.75 if dive else 0.18) * s, 1.0 - exp(-8.0 * delta))
		(w[1] as Node3D).rotation.z = lerpf((w[1] as Node3D).rotation.z, tip * s, 1.0 - exp(-14.0 * delta))
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		_arms[i].target = Transform3D(Basis(Vector3.RIGHT, 0.2), Vector3(x * 0.16, 0.72, 0.48)) if dive or state == "shriek" else Transform3D(Basis(Vector3.RIGHT, 1.2), Vector3(x * 0.22, 0.24, 0.26 + 0.03 * sin(time + i)))
		_arms[i].curl = 0.15 if dive else 0.5
		_arms[i].pose(delta, time)
	aim_head(_head, 0.9, delta, 6.0)
	mats[0].set_shader_parameter("jaw", 2.4 if state in ["shriek", "dive"] else 0.7 + 0.4 * sin(time * 2.0))
