class_name HalfBody
extends TownBody
## What the manananggal left standing.

func _ready() -> void:
	part("lower_half", "cloth", self, cloth(Color("6d2a24")))
	part("lower_half", "skin", self, skin(Color("8a3328"), 1.0))

func pose(_delta: float) -> void:
	rotation.z = 0.015 * sin(time * 0.8)
