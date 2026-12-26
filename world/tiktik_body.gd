class_name TiktikBody
extends Node3D
## The severed thing, walking on its hands. Moved by the night; this only acts.

var goal := Vector3.ZERO
var speed := 0.0
var look_at_node: Node3D
var _spine := Node3D.new()
var _head := Node3D.new()
var _arms: Array[VisitorArm] = []
var _planted: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _stepping := 0
var _step := 1.0
var _time := 0.0
var _fall := 0.0
var _skin := ShaderMaterial.new()

func _ready() -> void:
	_skin.shader = preload("res://shaders/skin.gdshader")
	_skin.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	_skin.set_shader_parameter("drops_tex", preload("res://assets/textures/drops.png"))
	_skin.set_shader_parameter("tone", Color("6b5a50"))
	_skin.set_shader_parameter("pallor", 0.72)
	_skin.set_shader_parameter("wet", 0.55)
	var hair := ShaderMaterial.new()
	hair.shader = preload("res://shaders/hair.gdshader")
	hair.set_shader_parameter("wet", 1.0)
	add_child(_spine)
	_spine.position.y = 0.42
	_spine.rotation.x = 1.12
	var torso: Node3D = preload("res://assets/models/tiktik_body.glb").instantiate()
	_spine.add_child(torso)
	torso.position.y = -0.30
	_spine.add_child(_head)
	_head.position = Vector3(0, 0.40, 0.03)
	var head: Node3D = preload("res://assets/models/tiktik_head.glb").instantiate()
	_head.add_child(head)
	for m: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		m.material_override = hair if m.name.begins_with("hair") else _skin
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	for x: float in [-0.031, 0.031]:
		var e := MeshInstance3D.new()
		var em := ShaderMaterial.new()
		em.shader = preload("res://shaders/eye.gdshader")
		em.set_shader_parameter("iris", Color("c9c08a"))
		em.set_shader_parameter("glow", 1.4)
		e.mesh = ball
		e.material_override = em
		e.scale = Vector3.ONE * 0.0135
		e.position = Vector3(x, 0.146, 0.0725)
		_head.add_child(e)
	for i in 2:
		var arm := VisitorArm.new()
		add_child(arm)
		arm.setup("wrong", i == 0, _skin, _skin)
		arm.speed = 22.0
		_arms.append(arm)

func drop_at(where: Vector3) -> void:
	global_position = Vector3(where.x, 0, where.z)
	goal = global_position
	_fall = 1.0
	for i in 2:
		_planted[i] = _rest(i)

func face_node() -> Node3D:
	return _head

func _rest(i: int) -> Vector3:
	return global_transform * Vector3(-0.27 if i == 0 else 0.27, 0.02, 0.34)

func _process(delta: float) -> void:
	_time += delta
	_fall = maxf(0.0, _fall - delta * 2.6)
	var to := goal - global_position
	to.y = 0
	if to.length() > 0.05 and speed > 0.0 and _fall <= 0.0:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-5.0 * delta))
		global_position += to.normalized() * minf(speed * delta, to.length())
	_spine.position.y = 0.42 + _fall * _fall * 2.6 + sin(_time * 2.0) * 0.012
	_spine.rotation.z = sin(_time * 3.1) * 0.06 * minf(speed, 1.0)
	# Hands plant, then swing over one at a time.
	_step += delta * (3.0 + speed * 2.2)
	if _step >= 1.0:
		var far := 0
		if _planted[1].distance_to(_rest(1)) > _planted[0].distance_to(_rest(0)):
			far = 1
		if _planted[far].distance_to(_rest(far)) > 0.13:
			_stepping = far
			_step = 0.0
			Sfx.at("crawl", global_position + Vector3.UP * 0.1, -4.0, randf_range(0.85, 1.1))
	for i in 2:
		var arm := _arms[i]
		var sh := Vector3(-0.155 if i == 0 else 0.155, 0.255, 0.0)
		arm.position = _spine.transform * sh
		var lift := 0.0
		if i == _stepping and _step < 1.0:
			_planted[i] = _planted[i].lerp(_rest(i) + global_basis.z * 0.10 * minf(speed, 1.0), clampf(_step * 0.6, 0.0, 1.0))
			lift = sin(_step * PI) * 0.12
		if _fall > 0.0:
			_planted[i] = _rest(i)
		var p := to_local(_planted[i]) + Vector3(0, lift + _fall * _fall * 2.6, 0)
		arm.target = Transform3D(Basis(Vector3.UP, 0.25 if i == 0 else -0.25), p)
		arm.curl = 0.10 + lift * 4.0
		arm.pole = Vector3(-1.0 if i == 0 else 1.0, 0.9, -0.5)
		arm.pose(delta, _time)
	var aim := Vector2(sin(_time * 1.7) * 0.5, 0.0)
	if look_at_node:
		var l := to_local(look_at_node.global_position) - _spine.transform * _head.position
		aim = Vector2(clampf(atan2(l.x, l.z), -1.1, 1.1), clampf(-atan2(l.y, Vector2(l.x, l.z).length()), -0.9, 0.5))
	var want := Basis(Vector3.UP, aim.x) * Basis(Vector3.RIGHT, aim.y) * Basis(Vector3.BACK, 0.25 * sin(_time * 0.9) + (0.12 * sin(_time * 31.0) if fmod(_time, 2.3) < 0.25 else 0.0))
	_head.basis = _head.basis.slerp(_spine.basis.inverse() * want, 1.0 - exp(-7.0 * delta)).orthonormalized()
	_skin.set_shader_parameter("jaw", 0.7 + 0.5 * sin(_time * 1.9))
