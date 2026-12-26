class_name Look
extends RefCounted
## Fonts, colours and widget styles shared by the HUD and every menu.

const AMBER := Color("f0b660")
const PAPER := Color("efe6d2")
const DIM := Color("a9a294")
const RED := Color("d8503c")
const GREEN := Color("8fbf7a")
const INK := Color(0.035, 0.038, 0.048, 0.86)

## The same meanings in pen on paper: black for text, pencil for asides, blue for headings, red for trouble.
const INKS := {AMBER: Color("17346a"), PAPER: Color("241d19"), DIM: Color("43372a"), RED: Color("7d0e08"), GREEN: Color("174519")}
const LCD := Color("1d2a14")

static var _theme: Theme
static var _paper_theme: Theme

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
	l.set_meta("tone", color)
	l.tree_entered.connect(func() -> void: tone(l, l.get_meta("tone")))
	return l

## Colours a label by meaning. On a Sheet the meaning is written in ink instead of light.
static func tone(l: Label, color: Color) -> void:
	l.set_meta("tone", color)
	var on := Sheet.under(l)
	if on:
		color = LCD if on.kind == Sheet.Kind.PHONE else Color(INKS.get(Color(color, 1.0), color.darkened(0.6)), lerpf(1.0, color.a, 0.5))
		l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
		l.add_theme_constant_override("shadow_outline_size", 0)
	l.add_theme_color_override("font_color", color)

static func panel(color := INK, pad := 18, edge := Color(0, 0, 0, 0)) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = color
	s.set_corner_radius_all(3)
	s.set_content_margin_all(pad)
	if edge.a > 0.0:
		s.border_color = edge
		s.border_width_left = 3
	return s

static func theme(paper := false) -> Theme:
	if paper and _paper_theme:
		return _paper_theme
	if not paper and _theme:
		return _theme
	var t := Theme.new()
	t.default_font = font("body")
	t.default_font_size = 22
	var ink: Color = INKS[PAPER] if paper else PAPER
	var live: Color = INKS[RED] if paper else AMBER
	for type: String in ["Button", "CheckButton", "OptionButton"]:
		t.set_font("font", type, font("strong"))
		t.set_font_size("font_size", type, 25)
		t.set_color("font_color", type, ink)
		for state: String in ["hover", "focus", "pressed", "hover_pressed"]:
			t.set_color("font_%s_color" % state, type, live if type == "Button" else ink)
		t.set_color("font_disabled_color", type, Color(INKS[DIM], 0.74) if paper else Color(DIM, 0.45))
		if paper:
			t.set_stylebox("normal", type, _stroke(Color(ink, 0.05), Color(ink, 0.30)))
			t.set_stylebox("disabled", type, _stroke(Color.TRANSPARENT, Color(ink, 0.12)))
			for state: String in ["hover", "focus", "pressed", "hover_pressed"]:
				# A ticked box already shows its tick; only the one being pointed at is highlighted.
				var ticked := type == "CheckButton" and state == "pressed"
				t.set_stylebox(state, type, _stroke(Color(ink, 0.05), Color(ink, 0.30)) if ticked else _stroke(Color("f0b429", 0.62), Color.TRANSPARENT))
		else:
			t.set_stylebox("normal", type, panel(Color(0.06, 0.065, 0.08, 0.55), 9))
			t.set_stylebox("disabled", type, panel(Color(0.06, 0.065, 0.08, 0.3), 9))
			t.set_stylebox("hover", type, panel(Color(0.20, 0.15, 0.08, 0.75), 9, AMBER))
			t.set_stylebox("pressed", type, panel(Color(0.28, 0.20, 0.09, 0.85), 9, AMBER))
			t.set_stylebox("hover_pressed", type, panel(Color(0.28, 0.20, 0.09, 0.85), 9, AMBER))
			t.set_stylebox("focus", type, panel(Color(0.30, 0.21, 0.09, 0.45), 9, AMBER))
	for on: bool in [false, true]:
		var mark := _tick(on) if paper else _switch(on)
		for kind: String in ["checked", "checked_disabled"] if on else ["unchecked", "unchecked_disabled"]:
			t.set_icon(kind, "CheckButton", mark)
	t.set_stylebox("panel", "PanelContainer", panel())
	var track := panel(Color(ink, 0.28) if paper else Color(0.2, 0.19, 0.18), 0)
	track.content_margin_top = 3
	track.content_margin_bottom = 3
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("background", "ProgressBar", panel(Color(ink, 0.20) if paper else Color(0.2, 0.19, 0.18), 0))
	var fill := panel(INKS[AMBER] if paper else AMBER, 0)
	t.set_stylebox("fill", "ProgressBar", fill)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	if paper:
		for state: String in ["grabber", "grabber_highlight"]:
			t.set_icon(state, "HSlider", _knob(INKS[AMBER] if state == "grabber" else INKS[RED]))
		t.set_color("font_color", "LineEdit", ink)
		t.set_color("caret_color", "LineEdit", ink)
		t.set_color("font_placeholder_color", "LineEdit", Color(INKS[DIM], 0.7))
		t.set_stylebox("normal", "LineEdit", _stroke(Color(1, 1, 1, 0.22), Color(ink, 0.6)))
		t.set_stylebox("focus", "LineEdit", _stroke(Color("f0b429", 0.25), INKS[RED]))
		for state: String in ["grabber", "grabber_highlight", "grabber_pressed"]:
			t.set_stylebox(state, "VScrollBar", panel(Color(ink, 0.55), 0))
		var rail := panel(Color(ink, 0.12), 0)
		rail.content_margin_left = 4
		rail.content_margin_right = 4
		t.set_stylebox("scroll", "VScrollBar", rail)
		var rule := StyleBoxLine.new()
		rule.color = Color(ink, 0.35)
		t.set_stylebox("separator", "HSeparator", rule)
		_paper_theme = t
	else:
		_theme = t
	return t

## A pen line under a choice, or a highlighter dragged across it.
static func _stroke(fill: Color, line: Color) -> StyleBoxFlat:
	var s := panel(fill, 8)
	s.border_color = line
	s.border_width_bottom = 1 if line.a > 0.0 else 0
	s.set_corner_radius_all(0)
	if line.a == 0.0:
		s.corner_radius_top_left = 5
		s.corner_radius_bottom_right = 6
		s.skew = Vector2(0.10, 0.0)
	return s

## A box on a list, ticked in pen.
static func _tick(on: bool) -> ImageTexture:
	const N := 26
	var img := Image.create(N, N, false, Image.FORMAT_RGBA8)
	for y in N:
		for x in N:
			var p := Vector2(x + 0.5, y + 0.5)
			var edge := absf(maxf(absf(p.x - 11.0), absf(p.y - 15.0)) - 9.0)
			var a := clampf(1.6 - edge, 0.0, 1.0) * 0.75
			var c: Color = INKS[PAPER]
			if on:
				var d := minf(Geometry2D.get_closest_point_to_segment(p, Vector2(5, 13), Vector2(10, 20)).distance_to(p), Geometry2D.get_closest_point_to_segment(p, Vector2(10, 20), Vector2(24, 2)).distance_to(p))
				var k := clampf(2.4 - d, 0.0, 1.0)
				c = c.lerp(INKS[RED], k)
				a = maxf(a, k)
			img.set_pixel(x, y, Color(c, a))
	return ImageTexture.create_from_image(img)

static func _knob(color: Color) -> ImageTexture:
	var img := Image.create(18, 18, false, Image.FORMAT_RGBA8)
	for y in 18:
		for x in 18:
			img.set_pixel(x, y, Color(color, clampf(8.0 - Vector2(x + 0.5, y + 0.5).distance_to(Vector2(9, 9)), 0.0, 1.0)))
	return ImageTexture.create_from_image(img)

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
	_paper_theme = null
