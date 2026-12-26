class_name LooseArm
extends Node3D
## An arm on its own. The origin is its shoulder; targets are in the parent's space.

var reach: Reach
var skin: ShaderMaterial

func setup(kind: String, paint: String, tone: Color, female := false) -> void:
	var f := Figure.new()
	add_child(f)
	f.setup("arm_" + kind, paint, tone, female)
	skin = f.looks.skin
	reach = Reach.new(f.arms[0])

func pose(delta: float, time: float) -> void:
	var keep := reach.target
	reach.target = Transform3D(keep.basis, keep.origin - position)
	reach.pose(delta, time)
	reach.target = keep

func snap() -> void:
	reach.wrist = Transform3D(reach.target.basis, reach.target.origin - position)
