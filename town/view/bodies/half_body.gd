class_name HalfBody
extends FigureBody
## What the manananggal left standing. It has not been told.

var _gait: Gait
var _shuffle := 0.0

func _ready() -> void:
	wear("half", Color("8f6a58"), {cloth = "5a211d"}, true)
	figure.tell("wet", 0.6)
	figure.looks.gore.set_shader_parameter("wet", 1.0)
	figure.looks.cloth.set_shader_parameter("dirt", 0.45)
	_gait = Gait.new(figure)
	_gait.length = 0.5

func pose(delta: float) -> void:
	# Mostly it waits. Sometimes the weight shifts, or a knee gives and catches itself.
	var give := smoothstep(0.93, 1.0, sin(time * 0.53)) * (0.5 + 0.5 * sin(time * 9.0))
	_shuffle = 0.35 if sin(time * 0.31) > 0.94 else 0.0
	_gait.crouch = 0.07 * give
	_gait.pose(delta, _shuffle, Vector3(0.022 * sin(time * 0.6), 0, 0.012 * sin(time * 0.47)), Vector3.ZERO)
