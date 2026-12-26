class_name BirdBody
extends TownBody

var _wings: Array[Node3D] = []

func _ready() -> void:
	var m := skin(Color(0.13, 0.115, 0.11), 0.6)
	part("tiktik_bird", "body", self, m)
	eyes(self, [Vector3(-0.040, 0.060, 0.175), Vector3(0.040, 0.060, 0.175)], 0.012, Color("e8d9a0"), 2.8)
	for side: float in [-1.0, 1.0]:
		var w := pivot(self, Vector3(side * 0.055, 0.03, 0.02))
		part("tiktik_bird", "wing", w, m, Vector3.ZERO, side < 0.0)
		_wings.append(w)
	scale = Vector3.ONE * 1.5

func pose(_delta: float) -> void:
	var f := sin(time * (9.0 if state == "over" else 6.0))
	for i in 2:
		_wings[i].rotation.z = (0.65 * f + 0.1) * (-1.0 if i == 0 else 1.0)
	rotation.x = 0.15
