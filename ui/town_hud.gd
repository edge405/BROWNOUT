class_name TownHud
extends HudBase
## Interface for barangay nights. Reads snapshots only.

var night: TownNight
var watching := false
var watch_speed := 1.0
var _lens := ColorRect.new()
var _map := TownMapCard.new()
var _goal := Look.label("", 22, Look.GREEN, "strong")
var _cam := Look.label("", 26, Color("bfe8d4"), "strong")
var _line_down := Look.label("", 28, Look.AMBER, "strong")
var _down := Look.label("", 30, Look.PAPER, "strong")

func _ready() -> void:
	super()
	_lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/lens.gdshader")
	_lens.material = m
	_lens.visible = false
	_root.add_child(_lens)
	_root.move_child(_lens, 0)
	_corner(_goal, 36, 156)
	_corner(_cam, 36, 0)
	_cam.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_cam.offset_left = 36
	_cam.offset_top = -168
	_middle(_down, 0.62, 0)
	_middle(_line_down, 0.14, 0)
	_down.visible = false

func _make_gauges() -> Control:
	var g := TownGauges.new()
	g.night = night
	return g

func _card_words() -> Array:
	var under := "11:00 PM   ·   Quota P%d   ·   %s. %s" % [int(night.config.quota), night.scape.sky.name, night.scape.sky.en]
	if night.hunter:
		under = "Ikaw ang aswang. Patayin ang tatlong kandila bago mag-umaga.   ·   Put out three candles before dawn"
	return [String(night.config.title).to_upper(), under]

func _fill_notes(to: VBoxContainer) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 26)
	to.add_child(row)
	_map.custom_minimum_size = Vector2(480, 436)
	row.add_child(_map)
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = 520
	v.add_theme_constant_override("separation", 3)
	row.add_child(v)
	if night.hunter:
		v.add_child(Look.label("ANG ASWANG", 34, Look.RED, "title"))
		for l: Array in [["1 Anino", "Shadow: silent and hard to see. Cannot bite."], ["2 Tao", "Wear the neighbour chosen with X. You always carry one flaw. Buy at the window; if you are served, a candle dies."],
				["3 Aso", "Dog: fast, breaks planks and shutters, bites. E near a keeper to pounce. They hear you wind up."], ["R  Ingay", "Throw a sound where you look."], ["F  Sira", "Cut the generator, transformer or a camera beside you."],
				["", "Their lamp drains you. Salt and the whip burn. Light slows your strength's return."]]:
			if l[0] != "":
				v.add_child(Look.label(l[0], 23, Look.PAPER, "strong"))
			v.add_child(_wrapped(l[1], 19))
		return
	v.add_child(Look.label("MGA BILIN NI LOLA", 34, Look.AMBER, "title"))
	for t: String in night.config.tells:
		v.add_child(_wrapped("%s   %s" % [Nights.TELLS[t].rule, Nights.TELLS[t].en], 19, Look.PAPER))
	for k: String in night.config.beings:
		v.add_child(_wrapped({"kapre": "Kapre. By the big trees press X to ask to pass. He likes tobacco.", "white": "White Lady. Put out your light, face her, and hold still. A lit candle sends her off.",
			"tiktik": "Tiktik. Loud is far, faint is overhead. Burn it with your light or get under a roof.", "aswang": "Aswang. After the howl, close and bar the door, hide somewhere new, or use salt or the whip.",
			"tikbalang": "Tikbalang. Paths repeat: hold X to turn your shirt inside out. Hooves: stand still.", "manananggal": "Manananggal. Loud wings mean she is near. Get under a roof. Salt the half she leaves standing."}[k], 19))
	v.add_child(HSeparator.new())
	for s: String in ["E  use        Q (hold)  shut the window on them        F  flashlight", "1-5 / wheel  choose        R  use what you hold        G  put down", "X  tabi-tabi po; hold it still for shirt inside out", "Shift  run        C  crouch        E  leave a hiding place or next camera"]:
		v.add_child(_wrapped(s, 17))

func _wrapped(text: String, px: int, color := Look.DIM) -> Label:
	var l := Look.label(text, px, color)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 520
	return l

func _process(delta: float) -> void:
	var s: Dictionary = night.session.now
	var me: Dictionary = s.me
	var english: bool = Settings.values.english and not night.quiet
	_tick_messages(delta, night.quiet, english)
	_title.text = night.config.title
	_clock.text = clock_text(s.t, s.len)
	_score.text = str(s.run[0]) if not night.hunter else ""
	_mult.text = "x%.1f   sunod %d" % [Scoring.multiplier(s.run[1]), s.run[1]] if s.run[1] > 1 and not night.hunter else ""
	_till.text = "P%d / %d" % [s.run[4], s.run[5]] if not night.hunter else "Kandila: %d" % s.run[3]
	_till.add_theme_color_override("font_color", Look.GREEN if s.run[4] >= s.run[5] else Look.DIM)
	_goal.text = ""
	if not s.delivery.is_empty() and not night.hunter:
		_goal.text = "Ihatid: %s kay %s   %ds" % [Gear.describe(s.delivery.item), People.get_person(s.delivery.who).name, int(s.delivery.left)]
	_show_prompt(night.prompt(), english)
	var trouble := night.session.trouble()
	_line_down.visible = trouble != ""
	_line_down.text = "%s\n%s" % [trouble.get_slice("|", 0), trouble.get_slice("|", 1)]
	if watching:
		_ask.visible = true
		_key.visible = false
		_prompt.text = "PINAPANOOD   x%d        E  speed        Esc  leave" % int(watch_speed)
	_hold_notes(Input.is_action_pressed("notes") and not night.ending)
	for c: Control in [_cam, _goal]:
		c.modulate.a = 0.0 if _notes.visible else 1.0
	if _notes.visible:
		_map.me = night.session.own if me.get("turns", 0) == 0 else Vector2.INF
		_map.heading = night.eye._yaw
		_map.goal = TownMap.HOUSES[s.delivery.home].door if not s.delivery.is_empty() and not night.hunter else Vector2.INF
		_map.queue_redraw()
	_tick_veil(delta, clampf(float(me.get("seen", 0.0)) * 0.6 + (0.5 if me.get("chased", false) else 0.0), 0.0, 0.8))
	_tick_card(delta, night.ending, night.failed)
	var mode := 0
	if me.watch >= 0:
		mode = 1 if s.lit and s.cams[me.watch] else 3
	elif me.hide >= 0 and TownMap.HIDES[me.hide].kind == "cabinet":
		mode = 2
	_lens.visible = mode > 0
	(_lens.material as ShaderMaterial).set_shader_parameter("mode", mode)
	_cam.visible = me.watch >= 0
	if me.watch >= 0:
		_cam.text = String(TownMap.CAMS[me.watch].name) + ("" if mode == 1 else "   WALANG SIGNAL") + ("\nE  susunod na kamera  ·  next camera        WASD  umalis  ·  leave" if english else "")
	_down.visible = me.down > 0.0 and me.down < 90.0 and not s.players.is_empty() and not night.hunter
	if _down.visible:
		_down.text = "Tinatawag mo ang kasama mo... %d" % ceili(me.down)
