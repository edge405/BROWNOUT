class_name TiktikBody
extends Node3D
## The severed thing, walking on its hands. Moved by the night; this only acts.

const HANG := -1.22                    ## Puts the shoulders just above the pivot.

var goal := Vector3.ZERO
var speed := 0.0
var look_at_node: Node3D
var _spine := Node3D.new()
var _figure := Figure.new()
var _head := Node3D.new()
var _arms: Array[Reach] = []
var _planted: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _stepping := 0
var _step := 1.0
var _time := 0.0
var _fall := 0.0
var _aim := Vector2.ZERO

func _ready() -> void:
	add_child(_spine)
	_spine.position.y = 0.46
	_spine.rotation.x = 1.12
	_spine.add_child(_figure)
	_figure.position.y = HANG
	_figure.setup("mananang", "", Color("85665a"), true)
	_figure.tell("pallor", 0.6)
	_figure.tell("wet", 0.8)
	_figure.tell("age", 0.7)
	_figure.looks.cloth.set_shader_parameter("tint", Color("5a211d"))
	_figure.looks.cloth.set_shader_parameter("dirt", 0.5)
	_figure.looks.hair.set_shader_parameter("tint", Color("0d0a09"))
	_figure.looks.eyes.set_shader_parameter("iris", Color("d8b850"))
	_figure.looks.eyes.set_shader_parameter("pupil", 0.06)
	_figure.looks.eyes.set_shader_parameter("glow", 1.0)
	add_child(_head)
	for i in 2:
		var r := Reach.new(_figure.arms[i])
		r.speed = 22.0
		_arms.append(r)
	_pose_head(1.0)

func drop_at(where: Vector3) -> void:
	global_position = Vector3(where.x, 0, where.z)
	goal = global_position
	_fall = 1.0
	for i in 2:
		_planted[i] = _rest(i)

func face_node() -> Node3D:
	return _head

func _rest(i: int) -> Vector3:
	return global_transform * Vector3(0.27 if i == 0 else -0.27, 0.05, 0.36)

func _process(delta: float) -> void:
	_time += delta
	_fall = maxf(0.0, _fall - delta * 2.6)
	var to := goal - global_position
	to.y = 0
	if to.length() > 0.05 and speed > 0.0 and _fall <= 0.0:
		rotation.y = lerp_angle(rotation.y, atan2(to.x, to.z), 1.0 - exp(-5.0 * delta))
		global_position += to.normalized() * minf(speed * delta, to.length())
	_spine.position.y = 0.46 + _fall * _fall * 2.6 + sin(_time * 2.0) * 0.012
	_spine.rotation.z = sin(_time * 3.1) * 0.08 * minf(speed, 1.0)
	_figure.turn("spine", Quaternion.from_euler(Vector3(-0.15, 0.10 * sin(_time * 1.6), 0.16 * sin(_time * 3.1) * minf(speed, 1.0))))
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
	var into := _figure.global_transform.affine_inverse()
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		var lift := 0.0
		if i == _stepping and _step < 1.0:
			_planted[i] = _planted[i].lerp(_rest(i) + global_basis.z * 0.10 * minf(speed, 1.0), clampf(_step * 0.6, 0.0, 1.0))
			lift = sin(_step * PI) * 0.12
		if _fall > 0.0:
			_planted[i] = _rest(i)
		var at := _planted[i] + Vector3(0, lift + _fall * _fall * 2.6, 0)
		_arms[i].target = into * Transform3D(global_basis * Basis(Vector3.UP, -x * 0.25) * Basis(Vector3.RIGHT, lift * 4.0), at)
		_arms[i].curl = 0.10 + lift * 4.0
		_arms[i].spread = 1.3
		_arms[i].pole = into.basis * (global_basis * Vector3(x, 0.9, -0.5))
		_arms[i].pose(delta, _time)
	_pose_head(delta)
	_figure.express("jaw", 1.1 + 0.8 * sin(_time * 1.9) if look_at_node else 0.5 + 0.3 * sin(_time * 1.9))
	_figure.express("tongue", 0.5 + 0.5 * sin(_time * 0.9))
	_figure.express("angry", 1.0)
	_figure.express("wide", 1.0)

func _pose_head(delta: float) -> void:
	# The chest faces the floor, so looking ahead already means bending the neck back.
	var want := Vector2(sin(_time * 1.7) * 0.5, -1.05)
	if look_at_node:
		var l := (_figure.global_transform * _figure.at("chest")).affine_inverse() * look_at_node.global_position - Vector3(0, 0.36, 0.05)
		want = Vector2(clampf(atan2(l.x, maxf(l.z, 0.15)), -0.9, 0.9), clampf(-atan2(l.y, Vector2(l.x, l.z).length()), -1.5, 0.3))
	_aim = _aim.lerp(want, 1.0 - exp(-7.0 * delta))
	var shake := 0.12 * sin(_time * 31.0) if fmod(_time, 2.3) < 0.25 else 0.0
	_figure.turn("neck", Quaternion.from_euler(Vector3(_aim.y * 0.5, _aim.x * 0.45, 0.12 * sin(_time * 0.9))))
	_figure.turn("head", Quaternion.from_euler(Vector3(_aim.y * 0.5, _aim.x * 0.55, 0.25 * sin(_time * 0.9) + shake)))
	_head.global_transform = _figure.global_transform * _figure.at("head") * Transform3D(Basis.IDENTITY, Vector3(0, 0.07, 0.10))
