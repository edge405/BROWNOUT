class_name ShadowBody
extends LadyBody
## An aswang player without a shape: a person-sized hole in the rain.

func _dress() -> void:
	super()
	figure.tell("cold", 0.0)
	for m: ShaderMaterial in figure.looks.values():
		m.set_shader_parameter("tint", Color("040506"))
		m.set_shader_parameter("tone", Color("040506"))
	eyes_like(Color("101010"), 0.6)
