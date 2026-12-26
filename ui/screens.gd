class_name Screens
extends CanvasLayer
## Menus: title, pause, settings, results, boons, records and endings.
## Emits choices; the main scene decides what they mean.

signal chosen(action: String, data: Variant)

const ENDINGS := {
	"home": ["PAUWI NA SI LOLA", "She was wet to the bone, with two cold hands. You gave her a candle and opened the door."],
	"caught": ["HINDI SI LOLA 'YON", "At 5:12 your phone rings. “Apo, the road just opened. I am still at Ising's.” Something had been wearing her face."],
	"refused": ["TAO SIYA", "The knocking stopped before sunrise. A pair of wet slippers waits outside, side by side."],
	"fooled": ["PINAPASOK MO", "It took the candle. It said, “Salamat, apo.” It is still in the house, humming her song."],
	"taken": ["TATLONG KANDILA", "The last candle went out. By morning the store was open again, and something was minding it with your hands."],
	"tiktik": ["TIKTIK", "It did not need the door. It only needed you to stop listening."],
	"alone": ["WALANG KAPITBAHAY", "You turned away everyone who was real. Nobody was left to hear you call."],
	"quota": ["SARADO", "No sales, no fuel, no candles. The dark does not need to break in."],
}

const HIDDEN := 1.24         ## Shade that leaves nothing of the scene to study.

var _root := Control.new()
var _shade := ColorRect.new()
var _page: Control
var _mods: Array = []
var _back := ""
var title_mode := true
var _deaf_until := 0
var curtain := Curtain.new()
var town := TownPages.new(self)
var lan := LanPages.new(self)
var watch := WatchPages.new(self)
var watch_lan := WatchLanPages.new(self)

func _ready() -> void:
	layer = 10
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_root.theme = Look.theme()
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE      # It outlives every page, and must not hold the mouse during a night.
	add_child(_root)
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_shade)
	add_child(curtain)
	Profile.unlocked.connect(_announce)
	clear()

func clear() -> void:
	_waiting = ""
	if _page:
		_page.queue_free()
		_page = null
	_shade.visible = false

## Covers the screen while the caller builds something slow. Call it before any of that work.
func loading(hint := "") -> void:
	curtain.raise(Lang.say("LOADING"), hint)

## A page that appears in the middle of a fight must not take the next swing for a choice.
func hold(seconds := 0.5) -> void:
	_deaf_until = Time.get_ticks_msec() + int(seconds * 1000.0)

func holding() -> bool:
	return Time.get_ticks_msec() < _deaf_until

func open() -> bool:
	return _page != null

## A ledger page over the scene, or bare words in the dark when `paper` is false.
func page(shade: float, wide := 460.0, left := false, paper := true) -> VBoxContainer:
	clear()
	_shade.visible = true
	_shade.color = Color(0.01, 0.012, 0.02, shade * (0.8 if paper else 1.0))
	var holder := MarginContainer.new()
	holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		holder.add_theme_constant_override("margin_" + side, (14 if paper else 36) if side in ["top", "bottom"] else (40 if paper else 84))
	_root.add_child(holder)
	var v := VBoxContainer.new()
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	var body: Control = v
	if paper:
		body = Sheet.new(Sheet.Kind.LEDGER, Vector2(34, 22)).aged(wide * 0.013).ruled(27.0, 17.0)
		body.add_child(v)
		body.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	body.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN if left else Control.SIZE_SHRINK_CENTER
	v.custom_minimum_size.x = wide
	v.add_theme_constant_override("separation", 7)
	holder.add_child(body)
	_page = holder
	return v

func button(to: Container, text: String, action: String, data: Variant = null, enabled := true) -> Button:
	var b := Button.new()
	b.text = text
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.disabled = not enabled
	b.focus_mode = Control.FOCUS_ALL if enabled else Control.FOCUS_NONE
	b.set_meta("action", action)
	b.set_meta("data", data)
	b.mouse_entered.connect(func() -> void: if not b.disabled: b.grab_focus())
	b.pressed.connect(func() -> void:
		if holding():
			return
		Sfx.play("ui", -4.0)
		if action != "":
			chosen.emit(action, data))
	to.add_child(b)
	return b

## A choice with more to say than its name: a small line, a title, and what it does.
func card(to: Container, wide: float, top: String, name: String, what: String, action: String, data: Variant, enabled := true, tall := 168.0) -> Button:
	var b := button(to, "", action, data, enabled)
	b.custom_minimum_size = Vector2(wide, tall)
	var m := MarginContainer.new()
	m.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12 if side in ["left", "right"] else 7)
	b.add_child(m)
	var v := VBoxContainer.new()
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_theme_constant_override("separation", 0)
	m.add_child(v)
	v.add_child(Look.label(top, 18, Look.AMBER if enabled else Look.DIM, "strong"))
	v.add_child(Look.label(name, 29, Look.PAPER if enabled else Look.DIM, "strong"))
	v.add_child(para(Look.label(what, 20, Look.PAPER if enabled else Look.DIM), wide - 24.0))
	# The button grows to hold whatever language is written on it.
	m.minimum_size_changed.connect(func() -> void: b.custom_minimum_size.y = maxf(tall, m.get_combined_minimum_size().y))
	b.custom_minimum_size.y = maxf(tall, m.get_combined_minimum_size().y)
	return b

## The mark on whichever of a row of buttons is in force.
static func chosen_box() -> StyleBox:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.09, 0.20, 0.42, 0.16)
	s.border_color = Look.INKS[Look.AMBER]
	s.set_border_width_all(2)
	s.set_corner_radius_all(3)
	s.set_content_margin_all(8)
	return s

## Painted letters under a failing bulb.
func lettering(text: String, px: int, color := Look.PAPER) -> Label:
	var l := Look.label(text, px, color, "title")
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/brown_sign.gdshader")
	l.material = m
	return l

func focus_first() -> void:
	for b in _page.find_children("*", "Button", true, false):
		if not b.disabled:
			b.grab_focus.call_deferred()
			return

## The pointer comes back in the middle of the screen, where it could lie on Restart. Put it on the first button.
func point_first() -> void:
	focus_first()
	var page_now := _page
	await get_tree().process_frame
	var b := get_viewport().gui_get_focus_owner()
	if _page == page_now and b and DisplayServer.get_name() != "headless" and DisplayServer.window_is_focused():
		b.warp_mouse(b.size * Vector2(0.6, 0.5))

func gap(to: Container, px: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = px
	to.add_child(c)

func para(l: Label, w: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w
	return l

func scroller(inside: Control, area: Vector2) -> ScrollContainer:
	var c := ScrollContainer.new()
	c.custom_minimum_size = area
	c.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	c.follow_focus = true
	inside.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.add_child(inside)
	return c

# --- pages

func title() -> void:
	title_mode = true
	var all := page(0.18, 430, true, false)
	all.add_theme_constant_override("separation", 0)
	all.add_child(lettering("BROWNOUT", 112))
	all.add_child(Look.label(Lang.say("TAGLINE"), 30, Look.AMBER, "hand"))
	gap(all, 12)
	var list := Sheet.new(Sheet.Kind.LEDGER, Vector2(24, 16)).aged(3.1).ruled(27.0, 12.0)
	all.add_child(list)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	list.add_child(v)
	var play := button(v, Lang.say("PLAY"), "watch")
	play.add_theme_font_size_override("font_size", 32)
	button(v, Lang.say("LEGACY"), "legacy")
	button(v, Lang.say("RECORDS"), "watch_boards")
	button(v, Lang.say("SETTINGS"), "settings", "title")
	button(v, Lang.say("QUIT"), "quit")
	gap(all, 10)
	languages(all, title)
	gap(all, 6)
	all.add_child(Look.label(str(ProjectSettings.get_setting("application/config/version")), 17, Look.DIM))
	focus_first()

## The three languages by their own names, always in reach from the title.
func languages(to: Container, again: Callable) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	to.add_child(row)
	for code: String in Lang.ORDER:
		var b := button(row, Lang.NAMES[code], "")
		b.add_theme_font_size_override("font_size", 19)
		b.set_meta("language", code)
		if code == Settings.values.language:
			b.add_theme_stylebox_override("normal", chosen_box())
		b.pressed.connect(func() -> void:
			Settings.put("language", code)
			again.call_deferred())

## The shifts BROWNOUT was before the watch. Kept whole.
func legacy() -> void:
	var v := page(0.42, 620, true)
	v.add_child(Look.label(Lang.say("LEGACY"), 54, Look.PAPER, "title"))
	v.add_child(para(Look.label(Lang.say("LEGACY_SUB"), 21, Look.DIM), 600))
	gap(v, 6)
	if Profile.data.run != null:
		button(v, Lang.say("LEGACY_CONTINUE_STORY", {n = int(Profile.data.run.night) + (2 if Profile.data.run.get("shop", false) else 1)}), "continue")
	if Profile.town.run != null:
		button(v, town.saved_line(), "town_continue")
	button(v, Lang.say("LEGACY_TOWN"), "town_setup", "town")
	button(v, Lang.say("LEGACY_STORY"), "setup", "story")
	button(v, Lang.say("LEGACY_CHALLENGES"), "challenges")
	button(v, Lang.say("LEGACY_LAN"), "lan")
	button(v, Lang.say("BACK"), "title")
	focus_first()

func setup(mode: String) -> void:
	var v := page(0.55, 640, true)
	var names := {"story": ["LIMANG GABI", "Five nights, each with one new rule. Three candles for all of them. Neighbours you turn away stay gone."],
		"daily": ["HAMON NG ARAW", "One long night. Everyone who plays today meets the same visitors in the same order. Your first attempt is the official one."],
		"endless": ["WALANG UMAGA", "Short waves that keep tightening. Dawn never comes. How long can you mind the store?"]}
	v.add_child(Look.label(names[mode][0], 66, Look.PAPER, "title"))
	v.add_child(para(Look.label(names[mode][1], 23, Look.DIM), 620))
	gap(v, 8)
	var best := Look.label("", 23, Look.AMBER, "strong")
	var factor := Look.label("", 23, Look.PAPER, "strong")
	var refresh := func() -> void:
		var m := _mods.duplicate()
		m.sort()
		best.text = Lang.t("Personal best: %d") % Profile.best_score(mode, m)
		if mode == "daily":
			var first := Profile.daily_official(RunState.daily_seed(), m)
			best.text += Lang.t("    Today: %s") % (str(first) if first >= 0 else Lang.t("not played"))
		factor.text = Lang.t("Score x%.2f") % Modifiers.factor(_mods)
	for id: String in Modifiers.ALL:
		if Modifiers.ALL[id].get("town", false):
			_mods.erase(id)
			continue
		var c := CheckButton.new()
		c.text = "%s   x%.2f   %s" % [Lang.t(Modifiers.ALL[id].name), Modifiers.ALL[id].factor, Lang.t(Modifiers.ALL[id].en)]
		c.button_pressed = id in _mods
		c.add_theme_font_size_override("font_size", 21)
		c.toggled.connect(func(on: bool) -> void:
			Sfx.play("ui", -4.0)
			if on: _mods.append(id)
			else: _mods.erase(id)
			refresh.call())
		v.add_child(c)
	refresh.call()
	v.add_child(best)
	v.add_child(factor)
	gap(v, 8)
	var start := button(v, "Start", "start", mode)
	button(v, "Back", "title" if mode == "story" else "challenges")
	start.grab_focus.call_deferred()

func set_mod(id: String, on: bool) -> void:
	_mods.erase(id)
	if on:
		_mods.append(id)

func mods() -> Array:
	return _mods.duplicate()

func pause(live := false) -> void:
	# A stopped clock must not be free time to count hands, so the window goes dark.
	var v := page(0.72 if live else HIDDEN, 420)
	v.add_child(Look.label(Lang.say("PAUSED"), 72, Look.PAPER, "title"))
	if live:
		v.add_child(para(Look.label(Lang.say("PAUSED_LIVE"), 23, Look.RED), 400))
	gap(v, 10)
	button(v, Lang.say("RESUME"), "resume")
	if not live:
		button(v, Lang.say("RESTART_NIGHT"), "restart")
		v.add_child(para(Look.label(Lang.say("RESTART_NOTE"), 18, Look.DIM), 400))
	button(v, Lang.say("SETTINGS"), "settings", "pause")
	button(v, Lang.say("LEAVE_NIGHT"), "title_confirm")
	point_first()

const TABS := ["GAME", "KEYS", "PICTURE", "SOUND"]
var _tab := "GAME"
var _waiting := ""           ## The action whose new key is being asked for.

func settings(back: String, tab := "") -> void:
	_back = back
	_waiting = ""
	if tab != "":
		_tab = tab
	var v := page(HIDDEN if back == "pause" else 0.80, 760)
	v.add_child(Look.label(Lang.say("SETTINGS"), 50, Look.PAPER, "title"))
	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	var here: Button
	for t: String in TABS:
		var b := button(tabs, Lang.say("TAB_" + t), "")
		b.set_meta("tab", t)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(func() -> void: settings.call_deferred(back, t))
		if t == _tab:
			b.add_theme_stylebox_override("normal", chosen_box())
			here = b
	var body := VBoxContainer.new()
	body.custom_minimum_size.y = 404
	body.add_theme_constant_override("separation", 8)
	v.add_child(body)
	match _tab:
		"GAME":
			body.add_child(Look.label(Lang.say("SET_LANGUAGE"), 22, Look.AMBER, "strong"))
			languages(body, settings.bind(back))
			gap(body, 4)
			_sliders(body, [["ui_scale", 0.05]])
			_flags(body, ["hints", "numbers", "cues", "shake", "bob"])
		"KEYS":
			_sliders(body, [["sensitivity", 0.05]])
			_flags(body, ["invert_y"])
			_rebinding(body)
		"PICTURE":
			_sliders(body, [["brightness", 0.05], ["fov", 1.0]])
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 8)
			body.add_child(Look.label(Lang.say("SET_QUALITY"), 22))
			body.add_child(row)
			for q in 3:
				var b := button(row, Lang.say("QUALITY_%d" % q), "")
				b.set_meta("quality", q)
				b.alignment = HORIZONTAL_ALIGNMENT_CENTER
				b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				b.pressed.connect(func() -> void:
					Settings.put("quality", q)
					settings.call_deferred(back))
				if q == Settings.values.quality:
					b.add_theme_stylebox_override("normal", chosen_box())
			body.add_child(para(Look.label(Lang.say("QUALITYSUB_%d" % Settings.values.quality), 19, Look.DIM), 740))
			_flags(body, ["fullscreen", "vsync"])
		"SOUND":
			_sliders(body, [["master", 0.05], ["music", 0.05], ["sfx", 0.05]])
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 8)
	v.add_child(h)
	button(h, Lang.say("DONE"), "settings_back", back)
	button(h, Lang.say("RESET"), "settings_reset", back)
	here.grab_focus.call_deferred()

func _sliders(to: Container, rows: Array) -> void:
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 24)
	grid.add_theme_constant_override("v_separation", 8)
	to.add_child(grid)
	for row: Array in rows:
		var key: String = row[0]
		var name := Look.label(Lang.say("SET_" + key.to_upper()), 22)
		name.custom_minimum_size.x = 240
		grid.add_child(name)
		var s := HSlider.new()
		s.min_value = Settings.RANGES[key][0]
		s.max_value = Settings.RANGES[key][1]
		s.step = row[1]
		s.value = Settings.values[key]
		s.custom_minimum_size = Vector2(380, 30)
		s.set_meta("setting", key)
		grid.add_child(s)
		var shown := Look.label("", 22, Look.DIM, "strong")
		shown.custom_minimum_size.x = 60
		grid.add_child(shown)
		var tell := func(x: float) -> void: shown.text = "%d°" % x if key == "fov" else "%d%%" % roundi(x * 100.0)
		tell.call(s.value)
		s.value_changed.connect(func(x: float) -> void:
			Settings.put(key, x)
			tell.call(x))

func _flags(to: Container, keys: Array) -> void:
	for key: String in keys:
		var c := CheckButton.new()
		c.text = Lang.say("SET_" + key.to_upper())
		c.button_pressed = Settings.values[key]
		c.set_meta("setting", key)
		c.add_theme_font_size_override("font_size", 22)
		c.toggled.connect(func(on: bool) -> void:
			Sfx.play("ui", -4.0)
			Settings.put(key, on))
		to.add_child(c)

func _rebinding(to: Container) -> void:
	to.add_child(Look.label(Lang.say("KEYS_SUB"), 19, Look.DIM))
	var grid := GridContainer.new()
	grid.columns = 6
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 3)
	to.add_child(grid)
	for action: String in Controls.REBIND:
		var name := Look.label(Lang.say("KEY_" + action.to_upper()), 20)
		name.custom_minimum_size.x = 152
		grid.add_child(name)
		var b := button(grid, Controls.cap(action), "")
		b.set_meta("rebind", action)
		b.add_theme_font_size_override("font_size", 19)
		b.custom_minimum_size.x = 82
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.pressed.connect(func() -> void:
			_waiting = action
			b.text = Lang.say("PRESS_A_KEY"))
	var back := button(to, Lang.say("KEYS_RESTORE"), "")
	back.add_theme_font_size_override("font_size", 19)
	back.pressed.connect(func() -> void:
		Controls.restore()
		settings.call_deferred(_back))

func _input(event: InputEvent) -> void:
	if _waiting == "" or not (event is InputEventKey or event is InputEventMouseButton) or not event.is_pressed() or event.is_echo():
		return
	if not (event is InputEventKey and event.physical_keycode == KEY_ESCAPE):
		Controls.bind(_waiting, event)
	get_viewport().set_input_as_handled()
	settings.call_deferred(_back)

func records() -> void:
	var v := page(0.86, 1060)
	v.add_child(Look.label("MGA REKORD", 60, Look.PAPER, "title"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 44)
	v.add_child(h)
	var a := VBoxContainer.new()
	a.custom_minimum_size.x = 380
	h.add_child(a)
	a.add_child(Look.label("Personal bests", 25, Look.AMBER, "strong"))
	var keys: Array = Profile.data.best.keys()
	if keys.is_empty():
		a.add_child(Look.label("No finished runs yet.", 21, Look.DIM))
	keys.sort_custom(func(x: String, y: String) -> bool: return Profile.data.best[x].score > Profile.data.best[y].score)
	for k: String in keys.slice(0, 9):
		var r: Dictionary = Profile.data.best[k]
		var bits := k.split("+")
		var label: String = {"story": "Limang Gabi", "daily": "Hamon ng Araw", "endless": "Walang Umaga"}[bits[0]]
		label = Lang.t(label)
		for m in bits.slice(1):
			label += "  +" + Lang.t(Modifiers.ALL[m].name if Modifiers.ALL.has(m) else m)
		a.add_child(Look.label("%d    %s" % [r.score, label], 22, Look.PAPER, "strong"))
		a.add_child(Look.label(Lang.t("streak %d,  night %d,  %d:%02d survived") % [r.streak, int(r.night) + 1, int(r.seconds) / 60, int(r.seconds) % 60], 18, Look.DIM))
	gap(a, 8)
	a.add_child(Look.label(Lang.t("Endings seen  %d / %d") % [Profile.data.endings.size(), ENDINGS.size()], 22, Look.AMBER, "strong"))
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 6)
	h.add_child(b)
	b.add_child(Look.label(Lang.t("Achievements  %d / %d") % [Profile.data.achievements.size(), Profile.ACHIEVEMENTS.size()], 25, Look.AMBER, "strong"))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	for id: String in Profile.ACHIEVEMENTS:
		var got: bool = id in Profile.data.achievements
		var line: Array = Profile.ACHIEVEMENTS[id]
		list.add_child(Look.label("%s   %s" % [Lang.t(line[0]), Lang.t(line[1])], 20, Look.PAPER if got else Color(Look.DIM, 0.55)))
	b.add_child(scroller(list, Vector2(600, 400)))
	gap(v, 4)
	var row := HBoxContainer.new()
	v.add_child(row)
	button(row, "Boards and replays", "town_boards")
	button(row, "Mga Papel", "town_journal", "records")
	button(row, "Ayos ng tindahan", "town_looks")
	button(row, "Back", "title")
	focus_first()

func results(r: Dictionary, run: RunState, last: bool) -> void:
	var v := page(0.62, 560)
	v.add_child(Look.label("UMAGA NA", 72, Look.PAPER, "title"))
	v.add_child(Look.label(Lang.title(r.title), 24, Look.DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	v.add_child(row)
	row.add_child(Look.label(r.rank, 128, {"S": Look.AMBER, "A": Look.GREEN}.get(r.rank, Look.PAPER), "title"))
	var s := VBoxContainer.new()
	s.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(s)
	for line: String in [Lang.t("Night score  %d") % r.points, Lang.t("Run total  %d") % run.score(), Lang.t("Served %d,  refused %d impostors") % [r.tally.served, r.tally.caught], Lang.t("Sales P%d of P%d") % [r.pesos, r.quota], Lang.t("Candles left  %d") % run.candles]:
		s.add_child(Look.label(line, 24, Look.PAPER, "strong"))
	if r.tally.mistakes == 0:
		v.add_child(Look.label("A flawless night relights a candle." if run.mode != "endless" else "A flawless wave.", 23, Look.AMBER, "strong"))
	if r.tally.turned_away > 0:
		v.add_child(Look.label(Lang.t("Neighbours lost this run: %d of 3") % run.lost.size(), 23, Look.RED, "strong"))
	gap(v, 8)
	button(v, "Continue", "after_results", last)
	focus_first()

func boons(run: RunState) -> void:
	var v := page(0.70, 640)
	v.add_child(Look.label("PAMANA NI LOLA", 60, Look.PAPER, "title"))
	v.add_child(Look.label(Lang.t("One thing before dark. You have P%d.") % run.pesos, 24, Look.DIM))
	gap(v, 6)
	for id in Boons.offer(hash([run.run_seed, run.night]), run.boons, run.candles, run.max_candles()):
		var b: Dictionary = Boons.ALL[id]
		button(v, "%s   P%d\n%s" % [Lang.t(b.name), b.cost, Lang.t(b.en)], "buy", id, run.pesos >= int(b.cost))
	button(v, "Save the money", "buy", "")
	focus_first()

func game_over(ending: String, r: Dictionary, run: RunState, filed: Dictionary) -> void:
	var good := ending in ["home", "caught"]
	var v := page(0.88, 700, false, good)
	var e: Array = ENDINGS.get(ending, ["UMAGA NA", "The night is over. The street is wet and ordinary."])
	v.add_child(Look.label(e[0], 68, Look.PAPER if good or r.failed == "" else Look.RED, "title"))
	v.add_child(para(Look.label(e[1], 25, Look.PAPER), 680))
	if r.failed != "" and r.tally.has("last_tell"):
		v.add_child(para(Look.label(Lang.t("Remember: %s") % Lang.t(Nights.TELLS[r.tally.last_tell].en), 23, Look.AMBER, "strong"), 680))
	elif r.failed == "tiktik":
		v.add_child(para(Look.label(Lang.t("Remember: %s") % Lang.t("Faint ticking is close. Look up when it goes quiet."), 23, Look.AMBER, "strong"), 680))
	gap(v, 8)
	v.add_child(Look.label("%d" % run.score(), 78, Look.AMBER, "title"))
	var note := Lang.t("Previous best %d") % filed.previous
	if filed.new_best:
		note = Lang.t("New personal best!") + (Lang.t("  Beat %d by %d.") % [filed.previous, run.score() - int(filed.previous)] if filed.previous > 0 else "")
	elif filed.previous > 0:
		note = Lang.t("%d short of your best, %d") % [int(filed.previous) - run.score(), filed.previous]
	v.add_child(Look.label(note, 25, Look.GREEN if filed.new_best else Look.DIM, "strong"))
	if run.practice:
		v.add_child(Look.label("Practice run. Not filed as a record.", 21, Look.DIM))
	elif run.mode == "daily":
		v.add_child(Look.label("Official attempt for today." if filed.official else Lang.t("Extra attempt. Today's official score: %s") % (str(Profile.daily_official(run.run_seed, run.mods)) if Profile.daily_official(run.run_seed, run.mods) >= 0 else Lang.t("abandoned")), 21, Look.DIM))
	v.add_child(Look.label(Lang.t("Longest streak %d    Night %d    %d:%02d on shift") % [run.acc.best_streak, run.night + 1, int(run.clock) / 60, int(run.clock) % 60], 22, Look.DIM))
	gap(v, 8)
	button(v, "Again", "again")
	button(v, "Title", "title")
	focus_first()

func _announce(id: String) -> void:
	var p := Sheet.new(Sheet.Kind.CARD, Vector2(22, 12))
	var v := VBoxContainer.new()
	p.add_child(v)
	v.add_child(Look.label(Profile.ACHIEVEMENTS[id][0], 24, Look.AMBER, "strong"))
	v.add_child(Look.label(Profile.ACHIEVEMENTS[id][1], 19, Look.DIM))
	_root.add_child(p)
	p.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	p.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	p.grow_vertical = Control.GROW_DIRECTION_BEGIN
	p.offset_right = -36
	p.offset_bottom = -36
	Sfx.play("bell", -10.0)
	var tw := p.create_tween()
	tw.tween_interval(4.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.6)
	tw.tween_callback(p.queue_free)
