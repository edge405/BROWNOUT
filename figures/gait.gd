class_name Gait
extends RefCounted
## Walks a figure: feet that stay where they land, hips that carry weight over them, and arms that answer.

var figure: Figure
var phase := randf()
var swing := 0.0                       ## -1..1, for arms: positive when the left foot is forward.
var crouch := 0.0
var _rest: Array[Vector3] = []
var _amount := 0.0
var _hips := Vector3.ZERO
var length := 1.0                      ## Scales the step, for tall or limping things.
var limp := 0.0
var heel := 0.0                        ## Radians the heel stands off the ground: hocks instead of ankles.
var _ball: Array[Vector3] = []         ## From ankle to the ball of the foot.

func _init(of: Figure) -> void:
	figure = of
	for l in of.legs:
		_rest.append(l.rest(l.end))
		_ball.append(l.rest(of.bone("toe_l" if _ball.is_empty() else "toe_r")) - _rest.back())

## `pace` is metres a second over the ground; negative walks backwards. `sway` moves the resting weight.
func pose(delta: float, pace: float, sway: Vector3, upper: Vector3) -> void:
	var speed := absf(pace)
	_amount = lerpf(_amount, clampf(speed / 0.7, 0.0, 1.0), 1.0 - exp(-8.0 * delta))
	var step := (0.34 + 0.20 * minf(speed, 3.0)) * length
	phase = fposmod(phase + delta * pace / (2.0 * step), 1.0)
	swing = cos(phase * TAU) * _amount
	var bob := cos(phase * TAU * 2.0)
	_hips = Vector3(sin(phase * TAU) * -0.018, -0.012 - 0.016 * bob - 0.02 * minf(speed, 3.0), 0.0) * _amount + sway + Vector3(0, rise() - crouch, 0)
	figure.shift("hips", _hips)
	figure.turn("hips", Quaternion.from_euler(Vector3(0.03 * minf(speed, 3.0) * _amount + crouch * 0.35, -0.10 * swing, 0.035 * sin(phase * TAU) * _amount)))
	figure.turn("spine", Quaternion.from_euler(upper * 0.45 + Vector3(0, 0.09 * swing, -0.02 * sin(phase * TAU) * _amount)))
	figure.turn("chest", Quaternion.from_euler(upper * 0.55 + Vector3(0, 0.09 * swing, 0)))
	for i in 2:
		var p := fposmod(phase + 0.5 * i, 1.0)
		var at := _rest[i]
		var pitch := 0.0
		if p < 0.58:                                    # on the ground, sliding back under the body
			var t := p / 0.58
			at.z += (0.5 - t) * step * 1.05 * _amount
			pitch = (smoothstep(0.75, 1.0, t) * 0.45 - smoothstep(0.15, 0.0, t) * 0.25) * _amount
			at.y += smoothstep(0.75, 1.0, t) * 0.045 * _amount
		else:                                           # swinging through
			var t := (p - 0.58) / 0.42
			var e := t * t * (3.0 - 2.0 * t)
			at.z += (-0.5 + e) * step * 1.05 * _amount
			at.y += (sin(t * PI) * (0.075 + 0.03 * speed) + (1.0 - t) * 0.045) * _amount
			pitch = lerpf(0.45, -0.25, e) * _amount
		if limp > 0.0 and i == 1:
			at.z -= limp * 0.10 * _amount
			pitch += limp * 0.5
		if heel > 0.0:
			# The toes keep the path; the ankle is wherever the raised foot puts it.
			pitch = heel + pitch * 0.8
			at += _ball[i] - Basis(Vector3.RIGHT, pitch) * _ball[i]
		var toes := 0.10 * (1.0 if i == 0 else -1.0)
		figure.legs[i].solve(Transform3D(Basis(Vector3.UP, toes * 0.3) * Basis(Vector3.RIGHT, pitch), at), Vector3((0.10 if i == 0 else -0.10), 0, 1.0), 0.0)

## How much taller standing on the toes makes it.
func rise() -> float:
	return (_ball[0] - Basis(Vector3.RIGHT, heel) * _ball[0]).y * 0.86 if heel > 0.0 else 0.0
