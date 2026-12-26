class_name Curtain
extends CanvasLayer
## What stands on the screen while a night or the street is being built. Building blocks the game for a moment,
## so the card is drawn at once, straight to the rendering server, instead of waiting for the next frame.

const HOLD := 5              ## Frames to stay after the build: the first ones compile shaders and warm the effects.
const FADE := 0.35

var up := false
var _card := RID()
var _frames := 0
var _alpha := 0.0

func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_card = RenderingServer.canvas_item_create()
	RenderingServer.canvas_item_set_parent(_card, get_canvas())
	RenderingServer.canvas_item_set_visible(_card, false)
	set_process(false)

## Puts the card up and shows it now. `hint` is something worth reading in the meantime.
func raise(words: String, hint := "") -> void:
	up = true
	_frames = HOLD
	_alpha = 1.0
	set_process(true)
	if DisplayServer.get_name() == "headless":
		return
	_draw_card(words, hint)
	RenderingServer.canvas_item_set_modulate(_card, Color.WHITE)
	RenderingServer.canvas_item_set_visible(_card, true)
	RenderingServer.force_draw()

func _draw_card(words: String, hint: String) -> void:
	var size := get_viewport().get_visible_rect().size
	RenderingServer.canvas_item_clear(_card)
	RenderingServer.canvas_item_add_rect(_card, Rect2(Vector2(-4, -4), size + Vector2(8, 8)), Color.BLACK)
	# The same picture the engine shows while it starts, so the two read as one.
	var sign := preload("res://assets/splash.png")
	var k := minf(size.x / sign.get_width(), size.y / sign.get_height())
	RenderingServer.canvas_item_add_texture_rect(_card, Rect2((size - sign.get_size() * k) * 0.5, sign.get_size() * k), sign.get_rid())
	_line(words, Look.font("strong"), 30, size, 0.50 + 64.0 / size.y, Look.AMBER)
	if hint != "":
		var wide := minf(720.0, size.x - 80.0)
		Look.font("body").draw_multiline_string(_card, Vector2((size.x - wide) * 0.5, size.y * 0.80), hint, HORIZONTAL_ALIGNMENT_CENTER, wide, 23, -1, Look.DIM)

func _line(text: String, font: Font, px: int, size: Vector2, y: float, color: Color) -> void:
	font.draw_string(_card, Vector2(0.0, size.y * y), text, HORIZONTAL_ALIGNMENT_CENTER, size.x, px, color)

func _process(delta: float) -> void:
	if _frames > 0:
		_frames -= 1
		return
	_alpha -= minf(delta, 0.05) / FADE
	if _alpha <= 0.0:
		up = false
		set_process(false)
		RenderingServer.canvas_item_set_visible(_card, false)
	else:
		RenderingServer.canvas_item_set_modulate(_card, Color(1, 1, 1, _alpha))

func _exit_tree() -> void:
	if _card.is_valid():
		RenderingServer.free_rid(_card)
		_card = RID()
