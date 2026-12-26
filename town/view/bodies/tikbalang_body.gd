class_name TikbalangBody
extends FigureBody
## Too tall for the lane, and it walks like it is wading.

const SIZE := 1.32

var _gait: Gait
var _rear := 0.0

func _ready() -> void:
	wear("tikbalang", Color("4d3628"), {cloth = "3a2a1c", hair = "120d0b"})
	figure.scale = Vector3.ONE * SIZE
	figure.tell("wet", 0.7)
	figure.tell("age", 0.9)
	figure.looks.hair.set_shader_parameter("sway", 0.02)
	eyes_like(Color("d8501c"), 1.5, 0.0, 0.10)
	_gait = Gait.new(figure)
	_gait.heel = 1.02
	_gait.length = 1.45

func pose(delta: float) -> void:
	var run := clampf(pace / 4.0, 0.0, 1.4)
	var stomp := state == "stomp"
	_rear = lerpf(_rear, 1.0 if stomp else 0.0, 1.0 - exp(-6.0 * delta))
	_gait.crouch = 0.05 + 0.10 * run - 0.05 * _rear
	_gait.pose(delta, pace / SIZE, Vector3(0.02 * sin(time * 0.5), 0, 0), Vector3(0.24 + 0.32 * run - 0.25 * _rear, 0.05 * sin(time * 0.4), 0.03 * sin(time * 0.6)))
	if _rear > 0.02:
		# A hoof lifted and driven down, over and over.
		var up := absf(sin(time * 4.6))
		var l := figure.legs[0]
		var foot := l.rest(l.end)
		l.solve(Transform3D(Basis(Vector3.RIGHT, 1.15), foot + Vector3(0, 0.16 + 0.42 * up * _rear, 0.16)), Vector3(0.1, 0.1, 1.0), 0.0)
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		var swing := (-_gait.swing if i == 0 else _gait.swing) * 0.26
		var hang := Vector3(x * (0.30 + 0.02 * sin(time)), 0.98 + _gait.rise() + 0.02 * sin(time * 1.3 + i) + 0.35 * _rear, 0.14 + swing + 0.18 * run)
		grip(i, Basis(Vector3.BACK, x * 1.1) * Basis(Vector3.RIGHT, 1.25 - swing - _rear * 0.7), hang, 0.38 + 0.12 * sin(time * 0.8 + i), delta, 8.0)
		arms[i].pole = Vector3(x * 0.7, 0.0, -1.0)
	aim(delta, 1.1, 2.6, -0.5, 0.9, Vector2(0, 0.25), 0.22 * sin(time * 0.6))
	figure.express("jaw", 0.9 * _rear + 0.10 + 0.08 * sin(time * 1.7) + (0.5 if state == "race" else 0.0))
	figure.express("wide", 0.6)
