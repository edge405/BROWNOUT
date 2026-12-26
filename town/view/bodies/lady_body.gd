class_name LadyBody
extends FigureBody
## Rosa. Her feet do not touch the ground and her dress never dries.

var _seen := 0.0
var _tilt := 0.0
var _near := 0.0

func _ready() -> void:
	_dress()
	for m: MeshInstance3D in figure.meshes.values():
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in 2:
		_hang(i, 1.0, 0.0)
		arms[i].snap()

func _dress() -> void:
	wear("lady", Color("a39c94"), {cloth = "cfd3cc", hair = "0c0a0a"}, true, true)
	figure.tell("pallor", 0.72)
	figure.tell("wet", 0.8)
	figure.tell("age", 0.55)
	figure.tell("hem", 1.0)
	figure.tell("sway", 0.035)
	figure.tell("cold", 0.16)
	figure.looks.cloth.set_shader_parameter("dirt", 0.55)
	figure.looks.hair.set_shader_parameter("sway", 0.012)
	figure.looks.hair.set_shader_parameter("cold", 0.05)
	eyes_like(Color("0a0b0c"), 0.0, 0.85, 0.05)

func seen_amount() -> float:
	return _seen

func _hang(i: int, delta: float, reach: float) -> void:
	var x := 1.0 if i == 0 else -1.0
	var hanging := Transform3D(Basis(Vector3.BACK, x * 1.2) * Basis(Vector3.RIGHT, 1.45), Vector3(x * 0.215, 0.80, 0.05))
	var asking := Transform3D(Basis(Vector3.UP, -x * 0.15) * Basis(Vector3.RIGHT, 0.10), Vector3(x * 0.12, 1.17 + 0.02 * sin(time * 1.1 + i), 0.46))
	var t := hanging.interpolate_with(asking, reach)
	grip(i, t.basis, t.origin, lerpf(0.34, 0.12, reach) + 0.05 * sin(time * 0.9 + i), delta, 2.0)

func pose(delta: float) -> void:
	var want: float = row[7] if row.size() > 7 else 1.0
	var gaze: float = row[8] if row.size() > 8 else 0.0
	_seen = lerpf(_seen, want * (1.0 - gaze * 0.65), 1.0 - exp(-(9.0 if want < _seen else 3.0) * delta))
	visible = _seen > 0.01
	figure.tell("seen", _seen)
	var held := state == "held"
	var close := watch and watch.global_position.distance_to(global_position) < 5.0
	_near = lerpf(_near, 1.0 if close and not held else 0.0, 1.0 - exp(-1.2 * delta))
	# Held by your eyes she hangs there, and her head goes over as far as a neck allows, then further.
	_tilt = lerpf(_tilt, (0.95 if held else 0.16) * (1.0 if fmod(time, 13.0) < 7.0 else -1.0), 1.0 - exp(-(1.1 if held else 0.5) * delta))
	figure.position.y = 0.05 + 0.02 * sin(time * 0.8)
	figure.turn("spine", Quaternion.from_euler(Vector3(0.05 + clampf(pace * 0.05, 0.0, 0.14), 0.03 * sin(time * 0.4), 0.03 * sin(time * 0.5))))
	figure.turn("chest", Quaternion.from_euler(Vector3(0.08, 0, -0.03 * sin(time * 0.5))))
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		figure.turn("thigh_l" if i == 0 else "thigh_r", Quaternion.from_euler(Vector3(0.05 + 0.03 * sin(time * 0.7 + i), 0, 0)))
		figure.turn("foot_l" if i == 0 else "foot_r", Quaternion.from_euler(Vector3(0.95, 0, x * 0.06)))     # toes down, trailing
		_hang(i, delta, _near)
	aim(delta, 0.75, 1.6, -0.5, 0.5, Vector2(0, 0.35), _tilt)
	figure.express("jaw", _near * (0.9 + 0.1 * sin(time * 2.0)) + (0.5 if held else 0.0))
	figure.express("wide", _near)
	figure.express("sad", 0.7)
