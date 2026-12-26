class_name HudBase
extends CanvasLayer
## Widgets every kind of night shares: speech, hints, warnings, texts, points and title cards.
## Subclasses read their own night and decide what to show.

var _root := Control.new()
var _clock := Look.label("", 34, Look.PAPER, "strong")
var _title := Look.label("", 20, Look.DIM)
var _score := Look.label("", 38, Look.PAPER, "strong")
var _mult := Look.label("", 24, Look.AMBER, "strong")
var _till := Look.label("", 22, Look.DIM)
var _prompt := Look.label("", 24, Look.PAPER, "strong")
var _key := PanelContainer.new()
var _ask := HBoxContainer.new()
var _band := ColorRect.new()
var _top := VBoxContainer.new()
var _hint_box := Sheet.new(Sheet.Kind.TAPE, Vector2(26, 7))
var _name := Look.label("", 23, Look.AMBER, "hand")
var _line := Look.label("", 30, Look.PAPER, "strong")
var _line_en := Look.label("", 21, Look.DIM)
var _hint := Look.label("", 23, Look.PAPER, "strong")
var _alert := Look.label("", 84, Look.RED, "title")
var _alert_en := Look.label("", 28, Look.PAPER, "strong")
var _lesson := Sheet.new(Sheet.Kind.CARD, Vector2(28, 14))
var _lesson_a := Look.label("", 27, Look.RED, "strong")
var _lesson_b := Look.label("", 21, Look.DIM)
var _toast := Sheet.new(Sheet.Kind.PHONE, Vector2(15, 9))
var _toast_from := Look.label("", 17, Look.AMBER, "strong")
var _toast_a := Look.label("", 20, Look.PAPER, "strong")
var _toast_b := Look.label("", 17, Look.DIM)
var _notes := Sheet.new(Sheet.Kind.LEDGER, Vector2(32, 26)).aged(6.3).ruled(27.0, 17.0)
var _veil := ColorRect.new()
var _black := ColorRect.new()
var _feed := VBoxContainer.new()
var _t := {speak = 0.0, hint = 0.0, alert = 0.0, lesson = 0.0, toast = 0.0}
var _hurt := 0.0
var _card := Look.label("", 92, Look.PAPER, "title")
var _card_en := Look.label("", 26, Look.AMBER, "strong")
var _card_t := 4.0
var _opened := false

func _ready() -> void:
	layer = 5
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.theme = Look.theme()
	add_child(_root)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://shaders/veil.gdshader")
	_veil.material = vm
	_root.add_child(_veil)
	_root.add_child(_make_gauges())
	_corner(_title, 36, 24)
	_corner(_clock, 36, 46)
	_right(_score, 22)
	_right(_mult, 94)
	_right(_till, 66)
	# One line, low on the counter: hands and faces must stay uncovered.
	_band.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_band.offset_left = 0
	_band.offset_top = -158
	_band.offset_bottom = -34
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var smear := ShaderMaterial.new()
	smear.shader = preload("res://shaders/band.gdshader")
	_band.material = smear
	_root.add_child(_band)
	_root.move_child(_band, 1)
	_ask_line()
	_middle(_name, 1.0, -146)
	_middle(_line, 1.0, -114)
	_middle(_line_en, 1.0, -75)
	_middle(_alert, 0.24, 0)
	_middle(_alert_en, 0.24, 108)
	_middle(_card, 0.36, 0)
	_middle(_card_en, 0.36, 116)
	# Notes to the player are stuck along the top edge, clear of whoever is at the window.
	_top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_top.offset_top = 66
	_top.add_theme_constant_override("separation", 12)
	_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_top)
	_box(_lesson, [_lesson_a, _lesson_b], _top)
	_box(_hint_box, [_hint], _top)
	_box(_toast, [_toast_from, _toast_a, _toast_b], _root)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_RIGHT)
	_toast.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_toast.offset_right = -36
	_toast.offset_top = -150     # above the line of sight, below the points
	for l: Label in [_toast_a, _toast_b]:
		l.custom_minimum_size.x = 268
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_feed.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	_feed.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_feed.offset_right = -36
	_feed.offset_top = 136
	_root.add_child(_feed)
	_build_notes()
	_black.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_black.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_black.color = Color.BLACK
	_root.add_child(_black)
	for l: Label in [_card, _alert]:
		var paint := ShaderMaterial.new()
		paint.shader = preload("res://shaders/brown_sign.gdshader")
		l.material = paint
	var words := _card_words()
	_card.text = words[0]
	_card_en.text = words[1]
	_black.move_to_front()
	_card.move_to_front()
	_card_en.move_to_front()

# --- for subclasses

func _make_gauges() -> Control:
	return Control.new()

## [title, line under it]
func _card_words() -> Array:
	return ["", ""]

func _fill_notes(_to: VBoxContainer) -> void:
	pass

## Counts every message down. `quiet` is the Tahimik modifier: no hints.
func _tick_messages(delta: float, quiet: bool, english: bool) -> void:
	for k: String in _t:
		_t[k] = maxf(0.0, _t[k] - delta)
	_fade(_name, _t.speak)
	_fade(_band, _t.speak)
	_fade(_line, _t.speak)
	_fade(_line_en, _t.speak if english else 0.0)
	_fade(_hint_box, _t.hint if not quiet else 0.0)
	_fade(_alert, _t.alert)
	_fade(_alert_en, _t.alert)
	_alert.position.x = sin(Time.get_ticks_msec() * 0.06) * 2.0
	_fade(_lesson, _t.lesson)
	_fade(_toast, _t.toast)
	_toast_b.visible = english
	# While the opening card hides the view, everything is drawn once so nothing stalls on first use.
	if _card_t > 3.0:
		for c: Control in [_band, _hint_box, _lesson, _toast, _alert, _notes]:
			c.visible = true
			c.modulate.a = 0.004
	else:
		_notes.modulate.a = 1.0

func _tick_veil(delta: float, dread: float) -> void:
	_hurt = maxf(0.0, _hurt - delta * 0.7)
	var vm: ShaderMaterial = _veil.material
	vm.set_shader_parameter("hurt", _hurt)
	vm.set_shader_parameter("dread", lerpf(float(vm.get_shader_parameter("dread") if vm.get_shader_parameter("dread") != null else 0.0), dread, 1.0 - exp(-2.0 * delta)))

## The opening card, the dawn card and the final blackout.
func _tick_card(delta: float, ending: bool, failed: bool) -> void:
	_card_t -= delta
	var show := clampf(_card_t, 0.0, 1.0) if not ending else (0.0 if failed else 1.0)
	_card.modulate.a = show
	_card_en.modulate.a = show
	if failed:
		_black.color.a = move_toward(_black.color.a, 1.0, delta * 0.9)
	elif not ending and not _opened:
		_black.color.a = clampf((_card_t - 1.6) * 0.8, 0.0, 1.0)
		_opened = _card_t <= 1.6

func _show_prompt(text: String, english: bool) -> void:
	var parts := text.split("|")
	_prompt.text = parts[0]
	_key.visible = true
	_ask.visible = parts[0] != ""
	if parts.size() > 1 and parts[1] != "" and english:
		_prompt.text += "   ·   " + parts[1]

func _corner(l: Label, x: float, y: float) -> void:
	_root.add_child(l)
	l.position = Vector2(x, y)

func _right(l: Label, y: float) -> void:
	_root.add_child(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	l.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	l.offset_right = -36
	l.offset_top = y

func _middle(l: Label, anchor_y: float, y: float) -> void:
	_root.add_child(l)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.anchor_left = 0.0
	l.anchor_right = 1.0
	l.anchor_top = anchor_y
	l.anchor_bottom = anchor_y
	l.offset_left = 0
	l.offset_right = 0
	l.offset_top = y
	l.offset_bottom = y + 1      # grows down to the words

## What the use key would do, with the key drawn as a key.
func _ask_line() -> void:
	var cap := StyleBoxFlat.new()
	cap.bg_color = Color("e4d9bf")
	cap.border_color = Color("8d8064")
	cap.border_width_bottom = 4
	cap.set_corner_radius_all(5)
	cap.content_margin_left = 9
	cap.content_margin_right = 9
	cap.shadow_color = Color(0, 0, 0, 0.5)
	cap.shadow_size = 4
	_key.add_theme_stylebox_override("panel", cap)
	_key.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var e := Look.label("E", 21, Color("2a231c"), "strong")
	e.add_theme_constant_override("shadow_outline_size", 0)
	e.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	_key.add_child(e)
	_ask.add_theme_constant_override("separation", 11)
	_ask.add_child(_key)
	_ask.add_child(_prompt)
	_ask.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_ask.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_ask.grow_vertical = Control.GROW_DIRECTION_END
	_ask.offset_top = -192
	_ask.offset_bottom = -160
	_ask.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_ask)

func _box(p: Sheet, lines: Array, to: Control) -> void:
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 2)
	p.add_child(v)
	for l: Label in lines:
		if to == _top:
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
	to.add_child(p)
	p.visible = false

func _build_notes() -> void:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 5)
	_notes.add_child(v)
	_fill_notes(v)
	_notes.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_notes.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_notes.grow_vertical = Control.GROW_DIRECTION_BOTH
	_root.add_child(_notes)
	_notes.visible = false

## The page held up covers every other note.
func _hold_notes(up: bool) -> void:
	_notes.visible = up or _card_t > 3.0
	for c: Control in [_top, _ask]:
		c.modulate.a = 0.0 if up else 1.0
	if up:
		_toast.modulate.a = 0.0

static func clock_text(t: float, length: float) -> String:
	var minutes := int(clampf(t / length, 0.0, 1.0) * 360.0)
	var h := 23 + minutes / 60
	var h12 := (h - 1) % 12 + 1
	return "%d:%02d %s" % [h12, minutes % 60 / 5 * 5, "PM" if h < 24 else "AM"]

func _fade(c: Control, left: float) -> void:
	c.visible = left > 0.0
	c.modulate.a = clampf(left * 3.0, 0.0, 1.0)

func speak(who: String, line: String, en: String, seconds := 3.5) -> void:
	_name.text = who
	_line.text = "“%s”" % line
	_line_en.text = en
	_t.speak = seconds

func hint(line: String, en: String) -> void:
	_hint.text = line + ("   " + en if Settings.values.english else "")
	_hint_box.reset_size()
	_t.hint = 7.0

func lesson(line: String, en: String) -> void:
	_lesson_a.text = line
	_lesson_b.text = en
	_lesson.reset_size()
	_t.lesson = 6.5

func alert(line: String, en: String, seconds: float) -> void:
	_alert.text = line
	_alert_en.text = en
	_t.alert = seconds

func text_message(who: String, line: String, en: String) -> void:
	_toast_from.text = who
	_toast_a.text = line
	_toast_b.text = en
	_toast.reset_size()
	_t.toast = 9.0

func points(amount: int, why: String) -> void:
	var l := Look.label("%s  %+d" % [why, amount], 24, Look.GREEN if amount >= 0 else Look.RED, "hand")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_feed.add_child(l)
	var tw := l.create_tween()
	tw.tween_interval(1.8)
	tw.tween_property(l, "modulate:a", 0.0, 0.7)
	tw.tween_callback(l.queue_free)

## A blink of black, for when the world changes under you.
func fade_through() -> void:
	var tw := create_tween()
	tw.tween_property(_black, "color:a", 1.0, 0.10)
	tw.tween_interval(0.12)
	tw.tween_property(_black, "color:a", 0.0, 0.5)

func hurt() -> void:
	_hurt = 1.0

func dawn(title: String) -> void:
	_card.text = "UMAGA NA"
	_card_en.text = "5:00 AM   ·   %s" % title
	for l: Control in [_ask, _band, _name, _line, _line_en, _hint_box]:
		l.visible = false
	_t.speak = 0.0

func blackout() -> void:
	_t.speak = 0.0
