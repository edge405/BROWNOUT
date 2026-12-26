class_name MateBody
extends Node3D
## Another storekeeper: an ordinary person in a raincoat of their own colour, with a lamp.

const COATS := ["d8b23a", "3f7fb0", "b5483c", "4d8a57", "8a5fa8", "d9d3c4", "e07b2e", "2f3440"]

var _v := Visitor.new()
var _beam := SpotLight3D.new()
var _tag := Label3D.new()
var _down := 0.0

func dress(look: int, title: String) -> void:
	add_child(_v)
	# Berto's raincoat, on somebody half his age.
	_v.setup("berto", true)
	_v.figure.tell("age", 0.12)
	_v.figure.looks.hair.set_shader_parameter("grey", 0.0)
	_v.position = Vector3.ZERO
	_v.recolor(Color(COATS[look % COATS.size()]))
	_beam.light_color = Color("fff0d4")
	_beam.light_energy = 7.0
	_beam.spot_range = 14.0
	_beam.spot_angle = 27.0
	_beam.light_projector = preload("res://assets/textures/beam.png")
	add_child(_beam)
	_beam.position = Vector3(0.2, 1.25, 0.25)
	_tag.text = title
	_tag.font = Look.font("strong")
	_tag.font_size = 40
	_tag.pixel_size = 0.0035
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.modulate = Look.AMBER
	_tag.outline_size = 10
	add_child(_tag)
	_tag.position.y = 2.05

func show_player(p: Array, at: Vector3, yaw: float, delta: float) -> void:
	position = at
	rotation.y = yaw + PI
	_v.stride = p[12]
	_v.visible = p[10] < 0
	_tag.visible = p[10] < 0
	_beam.visible = p[8]
	_beam.rotation = Vector3(-p[6], PI, 0)
	_down = move_toward(_down, 1.0 if p[9] > 0.0 else 0.0, delta * 2.0)
	_v.rotation.x = -_down * 1.45
	_v.crouch = (0.30 if p[7] else 0.0) * (1.0 - _down)
	_v.position.y = _down * 0.16
	_v.hands = Visitor.Hands.BEG if p[11] != "" and _down < 0.1 else Visitor.Hands.WALK
