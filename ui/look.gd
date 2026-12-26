class_name Look
extends RefCounted
## Fonts, colours and widget styles shared by the HUD and every menu.

const AMBER := Color("f0b660")
const PAPER := Color("efe6d2")
const DIM := Color("a9a294")
const RED := Color("d8503c")
const GREEN := Color("8fbf7a")
const INK := Color(0.035, 0.038, 0.048, 0.86)

static var _theme: Theme

static func font(kind: String) -> Font:
	return load("res://assets/fonts/%s.ttf" % {"title": "Anton-Regular", "body": "BarlowCondensed-Medium", "strong": "BarlowCondensed-SemiBold", "hand": "Kalam-Bold"}[kind])

static func label(text: String, size: int, color := PAPER, kind := "body") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(kind))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.add_theme_constant_override("shadow_outline_size", 5)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l

static func panel(color := INK, pad := 18, edge := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(3)
	s.set_content_margin_all(pad)
	if edge.a > 0.0:
		s.border_color = edge
		s.border_width_left = 3
	return s

static func theme() -> Theme:
	if _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 22
	for type: String in ["Button", "CheckButton", "OptionButton"]:
		t.set_font("font", type, font("strong"))
		t.set_font_size("font_size", type, 25)
		t.set_color("font_color", type, PAPER)
		t.set_color("font_hover_color", type, AMBER)
		t.set_color("font_focus_color", type, AMBER)
		t.set_color("font_pressed_color", type, AMBER)
		t.set_color("font_hover_pressed_color", type, AMBER)
		t.set_color("font_disabled_color", type, Color(DIM, 0.45))
		t.set_stylebox("normal", type, panel(Color(0.06, 0.065, 0.08, 0.55), 9))
		t.set_stylebox("disabled", type, panel(Color(0.06, 0.065, 0.08, 0.3), 9))
		t.set_stylebox("hover", type, panel(Color(0.20, 0.15, 0.08, 0.75), 9, AMBER))
		t.set_stylebox("pressed", type, panel(Color(0.28, 0.20, 0.09, 0.85), 9, AMBER))
		t.set_stylebox("hover_pressed", type, panel(Color(0.28, 0.20, 0.09, 0.85), 9, AMBER))
		t.set_stylebox("focus", type, panel(Color(0.30, 0.21, 0.09, 0.45), 9, AMBER))
	for on: bool in [false, true]:
		var icon := _switch(on)
		for kind: String in ["checked", "checked_disabled"] if on else ["unchecked", "unchecked_disabled"]:
			t.set_icon(kind, "CheckButton", icon)
	t.set_stylebox("panel", "PanelContainer", panel())
	var track := panel(Color(0.2, 0.19, 0.18), 0)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", track)
	var fill := panel(AMBER, 0)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	_theme = t
	return t

## A pill with a knob, drawn here so on and off read at a glance.
static func _switch(on: bool) -> ImageTexture:
	const W := 46
	const H := 24
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var r := H * 0.5
	for y in H:
		for x in W:
			var p := Vector2(x + 0.5, y + 0.5)
			var a := clampf(r - p.distance_to(Vector2(clampf(p.x, r, W - r), r)), 0.0, 1.0)
			var c := AMBER.darkened(0.25) if on else Color("3a3937")
			var k := clampf(r - 3.0 - p.distance_to(Vector2(W - r if on else r, r)), 0.0, 1.0)
			c = c.lerp(PAPER if on else DIM, k)
			img.set_pixel(x, y, Color(c, a))
	return ImageTexture.create_from_image(img)

static func release() -> void:
	_theme = null
