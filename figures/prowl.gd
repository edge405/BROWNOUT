class_name Prowl
extends RefCounted
## Four-legged walking for a two-legged skeleton. `stand` straightens it up again.

var figure: Figure
var phase := randf()
var stand := 0.0
var low := 0.0
var length := 0.62                    ## Shoulders to hips over the ground.
var swing := 0.0
var _ball: Array[Vector3] = []
var _toe: Array[Vector3] = []
var _run := 0.0
const HEEL := 0.80

func _init(of: Figure) -> void:
	figure = of
	for i in 2:
		var ankle := of.legs[i].rest(of.legs[i].end)
		_toe.append(of.legs[i].rest(of.bone("toe_l" if i == 0 else "toe_r")))
		_ball.append(_toe[i] - ankle)

## Where a paw is at `p` through its cycle: x forward, y up, z how far the foot is off its flat.
func _path(p: float, step: float, lift: float, duty: float) -> Vector3:
	if p < duty:
		return Vector3((0.5 - p / duty) * step, 0, smoothstep(0.7, 1.0, p / duty) * 0.5)
	var t := (p - duty) / (1.0 - duty)
	return Vector3((-0.5 + t * t * (3.0 - 2.0 * t)) * step, sin(t * PI) * lift, 0.5 + 0.4 * sin(t * PI))

func pose(delta: float, arms: Array[Reach], pace: float, time: float) -> void:
	var speed := absf(pace)
	_run = lerpf(_run, smoothstep(2.0, 3.6, speed), 1.0 - exp(-5.0 * delta))
	var moving := clampf(speed / 0.8, 0.0, 1.0)
	var step := lerpf(0.42, 0.95, _run) * moving
	var duty := lerpf(0.62, 0.40, _run)
	phase = fposmod(phase + delta * pace * duty / maxf(step, 0.25), 1.0)
	var beat := phase * TAU
	var bound := sin(beat) * _run
	var breath := sin(time * 2.3) * 0.006
	var tall := figure.legs[0].rest(figure.legs[0].a).y
	var hips := lerpf(tall - 0.10 - low, tall + 0.12, stand) + (0.045 * bound - 0.03 * _run) * (1.0 - stand) + breath
	var pitch := lerpf(1.34 + low * 0.35, 0.34, stand)
	figure.shift("hips", Vector3(0, hips - tall, lerpf(-0.30, 0.02, stand)))
	figure.turn("hips", Quaternion.from_euler(Vector3(pitch + 0.16 * bound * (1.0 - stand), 0.07 * sin(beat) * moving * (1.0 - _run), 0.05 * sin(beat) * moving * (1.0 - _run))))
	# A gallop folds and opens the back; a walk only rolls the shoulders.
	figure.turn("spine", Quaternion.from_euler(Vector3(lerpf(0.10 - 0.26 * bound, 0.16, stand), 0, 0)))
	figure.turn("chest", Quaternion.from_euler(Vector3(lerpf(0.06 - 0.20 * bound, 0.12, stand), 0, -0.06 * sin(beat) * moving * (1.0 - _run))))
	var chest := figure.at("chest")
	for i in 2:
		var side := 1.0 if i == 0 else -1.0
		# Hind feet: together at a gallop, crossed with the front at a walk.
		var h := _path(fposmod(phase + lerpf(0.5 * i, 0.12 * i, _run), 1.0), step, lerpf(0.10, 0.20, _run), duty)
		var turn := Basis(Vector3.RIGHT, HEEL + h.z)
		var ball := Vector3(_toe[i].x * lerpf(1.0, 1.25, low * 2.0), _toe[i].y + h.y, lerpf(-0.30, _toe[i].z, stand) + h.x)
		figure.legs[i].solve(Transform3D(turn, ball - turn * _ball[i]), Vector3(side * 0.25, 0, 1.0), 0.0)
		# Hands: planted under the shoulders, or hanging when it stands.
		var f := _path(fposmod(phase + lerpf(0.75 + 0.5 * i, 0.55 + 0.14 * i, _run), 1.0), step, lerpf(0.09, 0.22, _run), duty)
		var plant := Vector3(side * (0.13 + low * 0.12), 0.062 + f.y, chest.origin.z + 0.20 + f.x + low * 0.25)
		var hang := chest.origin + Vector3(side * 0.24, -0.52 + 0.03 * sin(time * 1.3 + i), 0.20)
		var down := Basis(Vector3.UP, side * -0.12) * Basis(Vector3.RIGHT, f.z * 0.9 if f.y > 0.0 else f.z * 0.35)
		arms[i].limb.solve(Transform3D(down, plant).interpolate_with(Transform3D(Basis(Vector3.RIGHT, 1.35) * Basis(Vector3.BACK, side * 1.2), hang), stand), Vector3(side * 0.55, 0.1, -1.0))
		arms[i].limb.curl(lerpf(0.06 + f.y * 3.0, 0.42, stand), 0.8, time, i)
