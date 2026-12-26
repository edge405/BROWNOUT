class_name MananangBody
extends FigureBody
## Half a neighbour on wings. She lands on her hands.

const WAIST := 1.05

var _body := Node3D.new()
var _wings: Array[Figure] = []
var _flap := 0.0
var _pitch := 0.6
var _fold := 0.0
var beat := 0.0              ## 1 on the downstroke; the sound follows it.

func _ready() -> void:
	add_child(_body)
	_body.add_child(figure)
	figure.position.y = -WAIST
	wear("mananang", Color("8f6a58"), {cloth = "5a211d", hair = "0d0a09"}, true)
	figure.tell("pallor", 0.45)
	figure.tell("wet", 0.8)
	figure.tell("age", 0.7)
	figure.looks.cloth.set_shader_parameter("dirt", 0.5)
	figure.looks.hair.set_shader_parameter("sway", 0.03)
	eyes_like(Color("d8b850"), 1.5, 0.0, 0.06)
	for i in 2:
		var w := Figure.new()
		_body.add_child(w)
		w.setup("wing")
		w.looks.wing.set_shader_parameter("tone", Color("43211e"))
		_wings.append(w)

func _wing(i: int, sweep: float, lift: float, fold: float, delta: float) -> void:
	# The left wing is modelled; the right is its mirror.
	var w := _wings[i]
	var s := 1.0 if i == 0 else -1.0
	var from := figure.transform * figure.at("chest")
	var root := Transform3D(Basis.from_scale(Vector3(s, 1, 1)), from * Vector3(s * 0.07, 0.10, -0.12))
	var turn := Basis(Vector3.UP, s * sweep) * Basis(Vector3.BACK, s * lift)
	w.transform = Transform3D(from.basis * turn * root.basis, root.origin)
	_fold = lerpf(_fold, fold, 1.0 - exp(-5.0 * delta))
	w.turn("arm", Quaternion(Vector3.BACK, 0.55 * _fold))
	w.turn("fore", Quaternion(Vector3.BACK, -1.9 * _fold) * Quaternion(Vector3.UP, 0.25 * sin(_flap - 0.7)))
	for f in 4:
		w.turn("f%da" % f, Quaternion(Vector3.BACK, (-0.10 + 0.42 * f) * _fold) * Quaternion(Vector3.UP, 0.20 * sin(_flap - 1.1)))
		w.turn("f%db" % f, Quaternion(Vector3.UP, 0.30 * sin(_flap - 1.5) + 0.2) * Quaternion(Vector3.BACK, -0.35 * _fold))

func pose(delta: float) -> void:
	var dive := state == "dive"
	var perch := state == "perch" and pace < 0.5
	var low := state == "low"
	var rate := 2.2 if state in ["rest", "circle"] else (3.4 if state == "shriek" else 1.2)
	var was := sin(_flap)
	_flap += delta * rate * TAU * 0.5
	beat = 1.0 if was > 0.0 and sin(_flap) <= 0.0 else 0.0
	var f := sin(_flap)
	_body.position.y = (-0.10 * f if not dive else 0.0) + (0.40 if low else 0.0)
	_pitch = lerpf(_pitch, 1.5 if dive else (1.0 if perch or low else (0.35 if state == "shriek" else 0.85)), 1.0 - exp(-6.0 * delta))
	_body.rotation = Vector3(_pitch, 0, 0.05 * sin(time * 0.7))
	figure.turn("spine", Quaternion.from_euler(Vector3(0.10 * sin(time * 1.1) - (0.25 if perch else 0.0), 0.12 * sin(time * 0.8), 0.10 * sin(time * 0.6))))
	for i in 2:
		if dive:
			_wing(i, -0.95, 0.35, 0.25, delta)
		elif perch or low:
			_wing(i, -0.75 + 0.05 * f, 0.55, 1.0, delta)
		else:
			_wing(i, 0.60 * f - 0.05, 0.10 + 0.10 * f, 0.0, delta)
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		if dive or state == "shriek":
			grip(i, Basis(Vector3.UP, -x * 0.2) * Basis(Vector3.RIGHT, -0.9 if dive else 0.0), Vector3(x * 0.20, WAIST + (0.72 if dive else 0.30), 0.40), 0.10 if dive else 0.55, delta, 9.0)
			arms[i].spread = 1.6
		else:
			# Knuckles towards the ground, wherever the body has put it.
			grip(i, Basis(Vector3.RIGHT, -0.3 if perch or low else 1.0), Vector3(x * 0.24, WAIST + (0.10 if perch or low else -0.10) + 0.03 * sin(time + i), 0.44 if perch or low else 0.20), 0.45, delta)
			arms[i].spread = 0.4
		arms[i].pole = Vector3(x, 0.1, -0.7)
	aim(delta, 1.0, 5.0, -1.45, 0.4, Vector2.ZERO, 0.25 * sin(time * 0.7))
	var open := state in ["shriek", "dive"]
	figure.express("jaw", 2.1 if open else 0.35 + 0.25 * sin(time * 2.0))
	figure.express("angry", 1.0)
	figure.express("wide", 1.0)
	figure.express("tongue", clampf(0.65 + 0.4 * sin(time * 0.8), 0.0, 1.0) if perch or low else 0.0)
