class_name WatchHud
extends CanvasLayer
## Everything written over the fight. One place for each kind of news, so nothing covers anything else:
## top: where to go. Lower left: you. Lower right: what you hold. Middle: only what is about to touch you.

var night: WatchNight
var root := Control.new()
var draw := WatchGauges.new()
var _goal := Label.new()
var _goal_sub := Label.new()
var _prompt := Label.new()
var _prompt_key := Label.new()
var _prompt_box := PanelContainer.new()
var _big := Label.new()
var _big_sub := Label.new()
var _big_t := 0.0
var _big_plate := _plate(0.55)
var _big_queue: Array = []
var _coach := PanelContainer.new()
var _coach_text := Label.new()
var _coach_keys := HBoxContainer.new()
var _coach_id := ""
var _toasts := VBoxContainer.new()
var _speech := Label.new()
var _speech_t := 0.0
var _boss := Label.new()
var _build := HBoxContainer.new()
var _build_cards := {}
var _held := Label.new()
var _ammo := Label.new()
var _held_what := ""
var _held_t := 0.0
var _stuff := {}
var _keys := {}
var _veil := ColorRect.new()
var _lamp_text := Label.new()
var _other := Label.new()
var _hurt := 0.0
var _heal := 0.0
var _dark := 0.0

func _ready() -> void:
	layer = 5
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.theme = Look.theme()
	add_child(root)
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vm := ShaderMaterial.new()
	vm.shader = preload("res://shaders/hurt.gdshader")
	_veil.material = vm
	root.add_child(_veil)
	draw.hud = self
	root.add_child(draw)
	_pin(_plate(0.62), 0.5, 0.0, -330, 36, 660, 92)
	_pin(_big_plate, 0.5, 0.0, -430, 104, 860, 138)
	_big_plate.modulate.a = 0.0
	_goal = _text(28, Look.PAPER, "strong", HORIZONTAL_ALIGNMENT_CENTER)
	_goal_sub = _text(21, Color(Look.PAPER, 0.9), "body", HORIZONTAL_ALIGNMENT_CENTER)
	_pin(_goal, 0.5, 0.0, -330, 52, 660, 34)
	_pin(_goal_sub, 0.5, 0.0, -330, 84, 660, 26)
	_boss = _text(24, Look.PAPER, "strong", HORIZONTAL_ALIGNMENT_CENTER)
	_pin(_boss, 0.5, 0.0, -330, 116, 660, 30)
	_lamp_text = _text(21, Look.AMBER, "strong")
	_pin(_lamp_text, 0.0, 0.0, 74, 24, 260, 26)
	_other = _text(20, Look.PAPER)
	_pin(_other, 0.0, 0.0, 40, 72, 310, 52)
	_other.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_big = _text(46, Look.PAPER, "title", HORIZONTAL_ALIGNMENT_CENTER)
	_big_sub = _text(23, Look.PAPER, "body", HORIZONTAL_ALIGNMENT_CENTER)
	_pin(_big, 0.5, 0.0, -520, 118, 1040, 56)
	_pin(_big_sub, 0.5, 0.0, -430, 172, 860, 58)
	_big_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_speech = _text(24, Look.PAPER, "body", HORIZONTAL_ALIGNMENT_CENTER)
	_speech.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_pin(_speech, 0.5, 1.0, -360, -196, 720, 62)
	_make_prompt()
	_make_coach()
	_make_right()
	_make_build()
	_toasts.alignment = BoxContainer.ALIGNMENT_END
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toasts.add_theme_constant_override("separation", 2)
	root.add_child(_toasts)
	_pin(_toasts, 0.0, 1.0, 40, -330, 330, 170)
	Settings.changed.connect(_scale)
	get_viewport().size_changed.connect(_scale)
	_scale()

func _scale() -> void:
	# The HUD keeps its size on wide screens and shrinks before it would collide on narrow ones.
	var at := get_viewport().get_visible_rect().size
	var k: float = Settings.values.ui_scale * minf(1.0, at.x / 1180.0)
	root.scale = Vector2.ONE * k
	root.set_anchors_preset(Control.PRESET_TOP_LEFT)
	root.size = at / k

func _text(px: int, color: Color, kind := "body", align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Look.label("", px, color, kind)
	l.horizontal_alignment = align
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	# Words must stand out from a sunset as well as from the dark.
	l.add_theme_color_override("font_outline_color", Color(0.02, 0.02, 0.03, 0.72))
	l.add_theme_constant_override("outline_size", 6)
	return l

## A soft dark patch for words to lie on.
func _plate(strength: float) -> TextureRect:
	var g := GradientTexture2D.new()
	g.gradient = Gradient.new()
	g.gradient.offsets = [0.0, 0.45, 1.0]
	g.gradient.colors = [Color(0, 0, 0, strength), Color(0, 0, 0, strength * 0.75), Color(0, 0, 0, 0)]
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.0, 0.5)
	g.width = 128
	g.height = 64
	var r := TextureRect.new()
	r.texture = g
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r

func _pin(c: Control, ax: float, ay: float, x: float, y: float, w: float, h: float) -> void:
	if not c.get_parent():
		root.add_child(c)
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = x
	c.offset_top = y
	c.offset_right = x + w
	c.offset_bottom = y + h

static func cap(text: String, px := 20) -> PanelContainer:
	var box := PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color("efe6d2")
	s.border_color = Color("9b917c")
	s.border_width_bottom = 3
	s.set_corner_radius_all(4)
	s.content_margin_left = 8
	s.content_margin_right = 8
	s.content_margin_top = 0
	s.content_margin_bottom = 1
	box.add_theme_stylebox_override("panel", s)
	var l := Look.label(text, px, Color("221c18"), "strong")
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	box.add_child(l)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return box

func _make_prompt() -> void:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 10)
	_prompt_box.add_theme_stylebox_override("panel", Look.panel(Color(0.03, 0.035, 0.05, 0.72), 9))
	_prompt_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_prompt_box)
	_prompt_box.add_child(h)
	var c := cap("E")
	_prompt_key = c.get_child(0)
	h.add_child(c)
	_prompt = _text(23, Look.PAPER, "strong")
	h.add_child(_prompt)
	_prompt_box.anchor_left = 0.5
	_prompt_box.anchor_right = 0.5
	_prompt_box.anchor_top = 0.60
	_prompt_box.anchor_bottom = 0.60
	_prompt_box.grow_horizontal = Control.GROW_DIRECTION_BOTH

func _make_coach() -> void:
	_coach.add_theme_stylebox_override("panel", Look.panel(Color(0.03, 0.035, 0.05, 0.80), 14, Look.AMBER))
	_coach.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(_coach)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	_coach.add_child(v)
	_coach_keys.add_theme_constant_override("separation", 6)
	v.add_child(_coach_keys)
	_coach_text = _text(22, Look.PAPER)
	_coach_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_coach_text.custom_minimum_size.x = 270
	v.add_child(_coach_text)
	_coach.anchor_left = 1.0
	_coach.anchor_right = 1.0
	_coach.anchor_top = 0.30
	_coach.anchor_bottom = 0.30
	_coach.offset_right = -30
	_coach.offset_left = -330
	_coach.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_coach.visible = false

func _make_right() -> void:
	_held = _text(27, Look.PAPER, "strong", HORIZONTAL_ALIGNMENT_RIGHT)
	_pin(_held, 1.0, 1.0, -430, -126, 396, 34)
	_ammo = _text(20, Look.DIM, "body", HORIZONTAL_ALIGNMENT_RIGHT)
	_pin(_ammo, 1.0, 1.0, -430, -94, 396, 26)
	for i in Armory.STUFF.size():
		var l := _text(23, Look.PAPER, "strong")
		_pin(l, 1.0, 1.0, -300 + i * 72, -52, 40, 30)
		_stuff[Armory.STUFF[i]] = l
	for k: Array in [["salt", 2], ["fire", 3]]:
		var c := cap("Q", 15)
		root.add_child(c)
		_pin(c, 1.0, 1.0, -330 + int(k[1]) * 72, -26, 24, 18)
		_keys[k[0]] = c.get_child(0)
	var c := cap("R", 15)
	_pin(c, 0.0, 1.0, 40, -112, 24, 18)
	_keys["heal"] = c.get_child(0)

func _make_build() -> void:
	_build.alignment = BoxContainer.ALIGNMENT_CENTER
	_build.add_theme_constant_override("separation", 10)
	_build.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_pin(_build, 0.5, 1.0, -380, -262, 760, 100)
	for i in Armory.BUILD_ORDER.size():
		var id: String = Armory.BUILD_ORDER[i]
		var p := PanelContainer.new()
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.custom_minimum_size = Vector2(178, 0)
		var v := VBoxContainer.new()
		v.add_theme_constant_override("separation", 0)
		p.add_child(v)
		var name := _text(22, Look.PAPER, "strong")
		var cost := _text(19, Look.DIM)
		var what := _text(17, Look.DIM)
		what.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		what.custom_minimum_size.x = 156
		v.add_child(name)
		v.add_child(cost)
		v.add_child(what)
		_build.add_child(p)
		_build_cards[id] = [p, name, cost, what, i + 1]
	_build.visible = false

# --- each frame

func update(f: Fighter, b: Battle, delta: float) -> void:
	_hurt = maxf(0.0, _hurt - delta * 1.7)
	_heal = maxf(0.0, _heal - delta * 1.5)
	var vm: ShaderMaterial = _veil.material
	vm.set_shader_parameter("hurt", _hurt)
	vm.set_shader_parameter("low", clampf((38.0 - f.hp) / 38.0, 0.0, 1.0) if f.alive() else 1.0)
	vm.set_shader_parameter("heal", _heal)
	vm.set_shader_parameter("dark", _dark)
	_dark = move_toward(_dark, 1.0 if f.act == "down" and f.down > 0.4 or b.over == "dark" else 0.0, delta * (0.55 if f.act == "down" or b.over != "" else 2.5))
	_goal.text = night.goal[0]
	_goal_sub.text = night.goal[1]
	_lamp_text.text = "%s  %d" % [Lang.say("HUD_LAMP"), ceili(b.lamp)]
	Look.tone(_lamp_text, Look.RED if b.lamp < 30.0 else Look.AMBER)
	_other.text = _say_other(b)
	_boss.visible = b.boss != null and b.over == ""
	var low := 40.0 if _boss.visible else 0.0
	if b.boss is Serpent and (b.boss as Serpent).up:
		low += 26.0                # room for the noise
	_big.offset_top = 118 + low
	_big.offset_bottom = 174 + low
	_big_sub.offset_top = 172 + low
	_big_sub.offset_bottom = 230 + low
	if _boss.visible:
		_boss.text = Lang.say("BEAST_" + b.boss.kind.to_upper())
	_say_prompt(f, b)
	_say_held(f, delta)
	_say_build(f, b)
	for id: String in _stuff:
		var n := int(f.stuff[id])
		_stuff[id].text = str(n)
		Look.tone(_stuff[id], Look.PAPER if n > 0 else Color(Look.DIM, 0.6))
	for a: String in _keys:
		_keys[a].text = Controls.cap(a)
	_speech_t = maxf(0.0, _speech_t - delta)
	_speech.modulate.a = clampf(_speech_t * 2.0, 0.0, 1.0)
	_big_t = maxf(0.0, _big_t - delta)
	if _big_t == 0.0 and not _big_queue.is_empty():
		var m: Array = _big_queue.pop_front()
		_big.text = m[0]
		_big_sub.text = m[1]
		_big_t = m[2]
		Look.tone(_big, m[3])
	var a := clampf(_big_t * 2.5, 0.0, 1.0)
	_big.modulate.a = a
	_big_plate.modulate.a = a
	_big_plate.offset_top = 104 + low
	_big_plate.offset_bottom = 242 + low
	_big_sub.modulate.a = a
	for t: Control in _toasts.get_children():
		var left: float = t.get_meta("left") - delta
		t.set_meta("left", left)
		t.modulate.a = clampf(left * 2.0, 0.0, 1.0)
		if left <= 0.0:
			t.queue_free()

## How the other player is doing: their health beside you, or their whole village in a race.
func _say_other(b: Battle) -> String:
	if night.link is WatchRace:
		var r: Dictionary = (night.link as WatchRace).rival
		return Lang.say("RIVAL_BOSS" if r.boss >= 0.0 else "RIVAL_LINE", {who = night.partner, n = r.nests, lamp = ceili(r.lamp), boss = ceili(maxf(r.boss, 0.0) * 100.0)})
	for f: Fighter in b.fighters.values():
		if f != night.me:
			Look.tone(_other, Look.GREEN if f.hp > 35.0 else Look.RED)
			return "%s   %d" % [night.partner, ceili(f.hp)]
	return ""

func _say_prompt(f: Fighter, b: Battle) -> void:
	var o := b.offer(f) if night.eye.active and night.eye.building == "" and f.act != "search" else {}
	_prompt_box.visible = not o.is_empty()
	if o.is_empty():
		return
	_prompt_key.text = Controls.cap("act")
	var with := {}
	if o.has("item"):
		with.item = Lang.say("ITEM_" + String(o.item).to_upper())
	if o.has("has"):
		with.what = things(o.has)
	var down: bool = o.kind == "bell" and b.boss != null
	_prompt.text = Lang.say("USE_BELL_DOWN" if down else "USE_" + String(o.kind).to_upper(), with)

static func things(d: Dictionary) -> String:
	var out: Array = []
	for k: String in d:
		out.append("%d %s" % [d[k], Lang.say("STUFF_" + k.to_upper())])
	return ", ".join(PackedStringArray(out))

func _say_held(f: Fighter, delta: float) -> void:
	# What a weapon is for is worth saying once, when it comes to hand.
	_held_t = maxf(0.0, _held_t - delta) if f.weapon == _held_what else 6.0
	_held_what = f.weapon
	_held.text = Lang.say("ARM_" + f.weapon.to_upper())
	var sub := Lang.say("ARMSUB_" + f.weapon.to_upper())
	if f.weapon == "sumpak":
		sub = Lang.say("HUD_LOADED" if f.loaded else "HUD_EMPTY", {n = f.stuff.bakal})
	elif f.focus > 0.0:
		sub = Lang.say("HUD_FOCUS")
	_ammo.text = sub
	_ammo.modulate.a = 1.0 if f.weapon == "sumpak" or f.focus > 0.0 else clampf(_held_t * 2.0, 0.0, 1.0)
	Look.tone(_ammo, Look.AMBER if f.focus > 0.0 else Look.DIM)

func _say_build(f: Fighter, _b: Battle) -> void:
	var on := night.eye.building != ""
	_build.visible = on
	if not on:
		return
	for id: String in _build_cards:
		var c: Array = _build_cards[id]
		var chosen := id == night.eye.building
		var can := Armory.afford(f.stuff, Armory.BUILDS[id].cost)
		c[1].text = "%d  %s" % [c[4], Lang.say("BUILD_" + id.to_upper())]
		c[2].text = things(Armory.BUILDS[id].cost)
		c[3].text = Lang.say("BUILDSUB_" + id.to_upper()) if chosen else ""
		c[3].visible = chosen
		Look.tone(c[2], Look.GREEN if can else Look.RED)
		c[0].add_theme_stylebox_override("panel", Look.panel(Color(0.16, 0.12, 0.06, 0.92) if chosen else Color(0.03, 0.035, 0.05, 0.75), 10, Look.AMBER if chosen else Color(0, 0, 0, 0)))

# --- news

func say(who: String, line: String, seconds := 3.6) -> void:
	_speech.text = line if who == "" else "%s: %s" % [who, line]
	_speech_t = seconds

func headline(title: String, sub := "", seconds := 3.0, color := Look.PAPER) -> void:
	if _big_queue.size() > 2:
		_big_queue.pop_front()
	_big_queue.append([title, sub, seconds, color])
	if _big_t > 0.6:
		_big_t = 0.6

func toast(line: String, color := Look.PAPER) -> void:
	var l := _text(22, color, "strong")
	l.text = line
	l.set_meta("left", 2.6)
	_toasts.add_child(l)
	while _toasts.get_child_count() > 5:
		_toasts.get_child(0).free()

func hurt(from: Vector2, amount: float) -> void:
	_hurt = clampf(_hurt + amount * 0.035, 0.25, 1.0)
	draw.pain(from)

func healed() -> void:
	_heal = 1.0

## One short lesson, with the keys it is about. Goes away when done or when there is something better to say.
func coach(id: String, keys: Array = [], with := {}) -> void:
	if not Settings.values.hints:
		id = ""
	if id == _coach_id:
		return
	_coach_id = id
	_coach.visible = id != ""
	if id == "":
		return
	for c in _coach_keys.get_children():
		c.free()
	for k: String in keys:
		_coach_keys.add_child(cap(Controls.cap(k), 21))
	_coach_keys.visible = not keys.is_empty()
	_coach_text.text = Lang.say(id, with)
	_coach.reset_size()

func coaching() -> String:
	return _coach_id
