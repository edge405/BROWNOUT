class_name Reach
extends RefCounted
## A limb with somewhere to be. Moves smoothly towards `target`, in the figure's own space.

var limb: LimbSolver
var target := Transform3D.IDENTITY
var wrist := Transform3D.IDENTITY
var pole := Vector3(0.6, -1.0, -0.2)
var speed := 7.0
var curl := 0.18
var spread := 0.0
var _curl := 0.18
var _phase := randf() * TAU

func _init(solver: LimbSolver) -> void:
	limb = solver

func snap() -> void:
	wrist = target
	_curl = curl

func pose(delta: float, time: float) -> void:
	var k := 1.0 - exp(-speed * delta)
	wrist = wrist.interpolate_with(target, k)
	_curl = lerpf(_curl, curl, k)
	limb.solve(wrist, pole)
	limb.curl(_curl, spread, time, _phase)
