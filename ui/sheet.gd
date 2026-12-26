class_name Sheet
extends PanelContainer
## Something with words on it: a ledger page, a strip of tape, a piece of cardboard, a phone screen.
## Text placed inside is inked to suit it. See Look.label.

enum Kind {LEDGER, TAPE, CARD, PHONE}

const TINTS := [Color("ddd2b4"), Color("d9c489"), Color("b99970"), Color("93a863")]

var kind := Kind.LEDGER
var _mat := ShaderMaterial.new()

func _init(what := Kind.LEDGER, pad := Vector2(30, 24)) -> void:
	kind = what
	_mat.shader = preload("res://shaders/paper.gdshader")
	_mat.set_shader_parameter("kind", kind)
	_mat.set_shader_parameter("tint", TINTS[kind])
	_mat.set_shader_parameter("seed", randf() * 9.0)
	material = _mat
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var box := StyleBoxFlat.new()
	box.bg_color = Color.WHITE
	box.set_expand_margin_all(24)      # room for the shadow
	box.content_margin_left = pad.x
	box.content_margin_right = pad.x
	box.content_margin_top = pad.y
	box.content_margin_bottom = pad.y
	add_theme_stylebox_override("panel", box)
	theme = Look.theme(true)
	resized.connect(func() -> void: _mat.set_shader_parameter("size", size))

## The same page keeps the same stains when it is written again.
func aged(number: float) -> Sheet:
	_mat.set_shader_parameter("seed", number)
	return self

func ruled(spacing: float, margin := 0.0) -> Sheet:
	_mat.set_shader_parameter("rules", spacing)
	_mat.set_shader_parameter("margin_line", margin)
	return self

static func under(c: Node) -> Sheet:
	while c:
		if c is Sheet:
			return c
		c = c.get_parent()
	return null
