class_name TikbalangBody
extends TownBody

var _torso := Node3D.new()
var _head: Node3D
var _legs: Array[Limb] = []
var _arms: Array[VisitorArm] = []

func _ready() -> void:
	var hide_m := skin(Color(0.20, 0.145, 0.115), 0.7)
	add_child(_torso)
	part("tikbalang", "body", _torso, hide_m)
	_head = pivot(_torso, Vector3(0, 2.18, 0.10))
	part("tikbalang", "head", _head, hide_m)
	part("tikbalang", "hair", _head, hair(Color(0.05, 0.042, 0.04)))
	eyes(_head, [Vector3(-0.078, 0.085, 0.100), Vector3(0.078, 0.085, 0.100)], 0.018, Color("e8622a"), 2.6)
	for x: float in [-0.115, 0.115]:
		_legs.append(Limb.create(_torso, Vector3(x, 1.02, 0.0), "tikbalang", "upper", "lower", Vector3(0, -0.46, 0.13), hide_m))
	for i in 2:
		var arm := VisitorArm.new()
		_torso.add_child(arm)
		arm.position = Vector3(-0.27 if i == 0 else 0.27, 1.86, -0.02)
		arm.scale = Vector3.ONE * 1.95
		arm.setup("bare", i == 1, hide_m, hide_m)
		arm.pole = Vector3(-0.8 if i == 0 else 0.8, -0.2, -1.0)
		_arms.append(arm)

func pose(delta: float) -> void:
	var run := clampf(pace / 3.0, 0.0, 1.5)
	phase = fposmod(phase + delta * pace * 0.2, TAU)
	var stomp := 1.0 if state == "stomp" else 0.0
	_torso.position.y = -0.04 + absf(sin(phase)) * 0.09 * run
	_torso.rotation = Vector3(0.10 + 0.28 * maxf(0.0, run - 0.8) + stomp * 0.12, 0, 0.03 * sin(time * 0.8))
	for i in 2:
		var p := phase + i * PI
		if stomp > 0.0 and i == 0:
			p = time * 9.0
		var amount := maxf(run, stomp * 0.7) if i == 0 or stomp == 0.0 else 0.0
		_legs[i].pose(-sin(p) * 0.55 * amount - 0.06, maxf(0.0, cos(p)) * 0.8 * amount + 0.06)
		var side := -1.0 if i == 0 else 1.0
		_arms[i].target = Transform3D(Basis(Vector3.RIGHT, 1.35) * Basis(Vector3.UP, side * 0.2), Vector3(side * (0.38 + 0.05 * sin(time)), 0.96 + 0.05 * sin(time * 1.3 + i), 0.10 + sin(p + PI) * 0.22 * run))
		_arms[i].curl = 0.35
		_arms[i].speed = 9.0
		_arms[i].pose(delta, time)
	aim_head(_head, 1.1, delta, 3.0)
	_head.rotation.z = 0.18 * sin(time * 0.6)
