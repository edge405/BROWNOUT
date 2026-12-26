class_name ImpBody
extends HoundBody
## A tiyanak: a child's size, a head too large for it, and an old man's face.

func _wear() -> void:
	size = 0.56
	wear("aso", Color("9c8378"), {cloth = "5a1f1a", hair = "2a1c16"}, false, true)
	figure.scale = Vector3.ONE * size
	figure.tell("wet", 0.95)
	figure.tell("age", 1.0)
	figure.tell("pallor", 0.55)
	eyes_like(Color("ff5a2a"), 2.8, 0.0, 0.08)
	figure.skeleton.set_bone_pose_scale(figure.bone("head"), Vector3.ONE * 1.62)
