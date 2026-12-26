class_name HorseBody
extends FightBody
## The tikbalang in a temper. Paws the ground before it runs, and there is no mistaking it.

const SIZE := 1.24

var _gait: Gait
var _lean := 0.0
var _rear := 0.0
var _slump := 0.0
var stomp := 0.0             ## Rises to 1 as a hoof comes down; the sound follows it.

func _ready() -> void:
	wear("tikbalang", Color("5a4030"), {cloth = "2a1e15", hair = "17110e"}, false, true)
	ready_seen()
	figure.scale = Vector3.ONE * SIZE
	figure.tell("wet", 0.7)
	figure.tell("age", 0.9)
	figure.looks.hair.set_shader_parameter("sway", 0.02)
	eyes_like(Color("ff5a1c"), 2.8, 0.0, 0.10)
	_gait = Gait.new(figure)
	_gait.heel = 1.02
	_gait.length = 1.45

func pose(delta: float) -> void:
	settle(delta)
	var charge := blow == "arangkada"
	var paw := state == "wind" and charge
	var run := state == "strike" and charge
	_lean = lerpf(_lean, 0.85 if run else (0.45 if paw else clampf(pace / 5.0, 0.0, 1.0) * 0.35), 1.0 - exp(-10.0 * delta))
	_rear = lerpf(_rear, 1.0 if paw else 0.0, 1.0 - exp(-8.0 * delta))
	_slump = lerpf(_slump, 1.0 if state == "stun" else 0.0, 1.0 - exp(-8.0 * delta))
	_gait.crouch = 0.05 + 0.10 * _lean + 0.34 * _slump
	_gait.pose(delta, pace / SIZE, Vector3(0.02 * sin(time * 0.5), 0, 0), Vector3(0.20 + _lean + 0.5 * _slump, 0.05 * sin(time * 0.4) + 0.25 * _slump * sin(time * 4.0), 0.03 * sin(time * 0.6)) + bend())
	var was := stomp
	stomp = 0.0
	if _rear > 0.05:
		var up := absf(sin(since * 6.4))
		var l := figure.legs[0]
		l.solve(Transform3D(Basis(Vector3.RIGHT, 1.15), l.rest(l.end) + Vector3(0, 0.14 + 0.34 * up * _rear, 0.16 - 0.34 * (1.0 - up))), Vector3(0.1, 0.1, 1.0), 0.0)
		stomp = 1.0 if up < 0.12 and was == 0.0 else (0.5 if up < 0.12 else 0.0)
	if blow == "sipa" and state in ["wind", "strike"]:
		var l := figure.legs[0]
		var cocked := Vector3(0.12, 0.72, 0.30)
		var out := Vector3(0.06, 1.02, 0.98)
		var e := 0.0 if state == "wind" else ease(minf(p * 1.6, 1.0), 0.4)
		var at := l.rest(l.end).lerp(cocked, smoothstep(0.1, 0.8, p) if state == "wind" else 1.0).lerp(out, e)
		l.solve(Transform3D(Basis(Vector3.RIGHT, 0.9 - 1.3 * e), at), Vector3(0.15, 0.3, 1.0), 0.0)
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		var swing := (-_gait.swing if i == 0 else _gait.swing) * 0.26
		var hang := Vector3(x * (0.32 + 0.10 * _lean), 0.98 + _gait.rise() - 0.3 * _slump + 0.20 * _rear, 0.14 + swing - 0.35 * (1.0 if run else 0.0) + 0.18 * _lean)
		grip(i, Basis(Vector3.BACK, x * 1.1) * Basis(Vector3.RIGHT, 1.25 - swing - _rear * 0.7), hang, 0.62, delta, 11.0)
		arms[i].pole = Vector3(x * 0.7, 0.0, -1.0)
	aim(delta, 1.1, 6.0, -0.9, 0.9, Vector2(0, 0.25), 0.5 * sin(time * 5.0) * _slump)
	figure.express("jaw", 1.4 if run or paw else (0.9 if state == "stun" else 0.15 + 0.08 * sin(time * 1.7)))
	figure.express("wide", 0.8)
	figure.express("angry", 1.0)
