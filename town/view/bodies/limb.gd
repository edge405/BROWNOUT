class_name Limb
extends Node3D
## A two-part rigid leg. `swing` turns the hip, `bend` the second joint.

var lower: Node3D

static func create(to: Node3D, at: Vector3, file: String, up: String, low: String, joint: Vector3, m: Material, m2: Material = null) -> Limb:
	var l := Limb.new()
	to.add_child(l)
	l.position = at
	TownBody.part(file, up, l, m)
	l.lower = TownBody.pivot(l, joint)
	TownBody.part(file, low, l.lower, m2 if m2 else m)
	return l

func pose(swing: float, bend: float) -> void:
	rotation.x = swing
	lower.rotation.x = bend

## Ordinary human stride for a leg `offset` out of step.
func stride(phase: float, amount: float, idle := 0.03) -> void:
	var s := sin(phase)
	pose(-s * 0.52 * amount - idle, maxf(0.0, cos(phase)) * 0.95 * amount + 0.12 * amount + idle * 1.6)
