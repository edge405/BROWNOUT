class_name ShadowBody
extends LadyBody
## An aswang player without a shape: a person-sized hole in the rain.

func _mat(_tint: Color, _glow: float, flow: float) -> ShaderMaterial:
	return super(Color("050608"), 0.0, flow)
