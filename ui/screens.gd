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
var town := TownPages.new(self)
var lan := LanPages.new(self)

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
	Profile.unlocked.connect(_announce)
	clear()

func clear() -> void:
	if _page:
		_page.queue_free()
		_page = null
	_shade.visible = false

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
		Sfx.play("ui", -4.0)
		chosen.emit(action, data))
	to.add_child(b)
	return b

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
	var all := page(0.18, 400, true, false)
	all.add_theme_constant_override("separation", 0)
	var name := lettering("BROWNOUT", 112)
	all.add_child(name)
	all.add_child(Look.label("The Third Hand", 34, Look.AMBER, "hand"))
	gap(all, 12)
	var list := Sheet.new(Sheet.Kind.LEDGER, Vector2(24, 16)).aged(3.1).ruled(27.0, 12.0)
	all.add_child(list)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 3)
	list.add_child(v)
	if Profile.data.run != null:
		button(v, "Ituloy   ·   Night %d%s" % [int(Profile.data.run.night) + (2 if Profile.data.run.get("shop", false) else 1), "   (practice)" if Profile.data.run.get("practice", false) else ""], "continue")
	if Profile.town.run != null:
		button(v, town.saved_line(), "town_continue")
	button(v, "Ang Baryo   ·   six nights in the barangay", "town_setup", "town")
	button(v, "Limang Gabi   ·   five nights at the window", "setup", "story")
	button(v, "Mga Hamon   ·   challenges", "challenges")
	button(v, "Dalawang Manlalaro   ·   local network", "lan")
	button(v, "Mga Rekord at Gantimpala", "records")
	button(v, "Settings", "settings", "title")
	button(v, "Quit", "quit")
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
		best.text = "Personal best: %d" % Profile.best_score(mode, m)
		if mode == "daily":
			var first := Profile.daily_official(RunState.daily_seed(), m)
			best.text += "    Today: %s" % (str(first) if first >= 0 else "not played")
		factor.text = "Score x%.2f" % Modifiers.factor(_mods)
	for id: String in Modifiers.ALL:
		if Modifiers.ALL[id].get("town", false):
			_mods.erase(id)
			continue
		var c := CheckButton.new()
		c.text = "%s   x%.2f   %s" % [Modifiers.ALL[id].name, Modifiers.ALL[id].factor, Modifiers.ALL[id].en]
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
	var start := button(v, "Buksan ang tindahan   ·   Start", "start", mode)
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
	if live:
		v.add_child(Look.label("SANDALI LANG", 72, Look.PAPER, "title"))
		v.add_child(Look.label("The night goes on without you. It is shared.", 23, Look.RED))
		gap(v, 10)
		button(v, "Resume", "resume")
		button(v, "Settings", "settings", "pause")
		button(v, "Leave the night", "title_confirm")
		focus_first()
		return
	v.add_child(Look.label("SANDALI LANG", 72, Look.PAPER, "title"))
	v.add_child(Look.label("Paused", 23, Look.DIM))
	gap(v, 10)
	button(v, "Resume", "resume")
	button(v, "Restart this night", "restart")
	v.add_child(Look.label("Replaying or leaving a night midway turns the run into practice: no records.", 18, Look.DIM))
	button(v, "Settings", "settings", "pause")
	button(v, "Quit to title", "title_confirm")
	focus_first()

func settings(back: String) -> void:
	_back = back
	var v := page(HIDDEN if back == "pause" else 0.80, 660)
	v.add_child(Look.label("SETTINGS", 54, Look.PAPER, "title"))
	var grid := GridContainer.new()
	grid.columns = 2
	grid.add_theme_constant_override("h_separation", 28)
	grid.add_theme_constant_override("v_separation", 3)
	v.add_child(grid)
	for row: Array in [["Mouse sensitivity", "sensitivity", 0.05], ["Field of view", "fov", 1.0], ["Brightness", "brightness", 0.05], ["Master volume", "master", 0.05], ["Music volume", "music", 0.05], ["Effects volume", "sfx", 0.05]]:
		grid.add_child(Look.label(row[0], 22))
		var s := HSlider.new()
		s.min_value = Settings.RANGES[row[1]][0]
		s.max_value = Settings.RANGES[row[1]][1]
		s.step = row[2]
		s.value = Settings.values[row[1]]
		s.custom_minimum_size = Vector2(330, 30)
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.value_changed.connect(func(x: float) -> void: Settings.put(row[1], x))
		grid.add_child(s)
	grid.add_child(Look.label("Graphics", 22))
	var o := OptionButton.new()
	for q: String in ["Low", "Medium", "High"]:
		o.add_item(q)
	o.selected = Settings.values.quality
	o.item_selected.connect(func(i: int) -> void: Settings.put("quality", i))
	grid.add_child(o)
	var flags := GridContainer.new()
	flags.columns = 2
	v.add_child(flags)
	for row: Array in [["Fullscreen", "fullscreen"], ["V-Sync", "vsync"], ["Invert mouse Y", "invert_y"], ["Head bob", "bob"], ["Camera shake", "shake"], ["English subtitles", "english"], ["Show ticking on screen", "cues"]]:
		var c := CheckButton.new()
		c.text = row[0]
		c.button_pressed = Settings.values[row[1]]
		c.custom_minimum_size.x = 326
		c.add_theme_font_size_override("font_size", 21)
		c.toggled.connect(func(on: bool) -> void: Settings.put(row[1], on))
		flags.add_child(c)
	var h := HBoxContainer.new()
	v.add_child(h)
	button(h, "Done", "settings_back", back).grab_focus.call_deferred()
	button(h, "Reset to defaults", "settings_reset", back)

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
		for m in bits.slice(1):
			label += "  +" + String(Modifiers.ALL[m].name if Modifiers.ALL.has(m) else m)
		a.add_child(Look.label("%d    %s" % [r.score, label], 22, Look.PAPER, "strong"))
		a.add_child(Look.label("streak %d,  night %d,  %d:%02d survived" % [r.streak, int(r.night) + 1, int(r.seconds) / 60, int(r.seconds) % 60], 18, Look.DIM))
	gap(a, 8)
	a.add_child(Look.label("Endings seen  %d / %d" % [Profile.data.endings.size(), ENDINGS.size()], 22, Look.AMBER, "strong"))
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 6)
	h.add_child(b)
	b.add_child(Look.label("Achievements  %d / %d" % [Profile.data.achievements.size(), Profile.ACHIEVEMENTS.size()], 25, Look.AMBER, "strong"))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 0)
	for id: String in Profile.ACHIEVEMENTS:
		var got: bool = id in Profile.data.achievements
		var line: Array = Profile.ACHIEVEMENTS[id]
		list.add_child(Look.label("%s   %s" % [line[0], line[1]], 20, Look.PAPER if got else Color(Look.DIM, 0.55)))
	b.add_child(scroller(list, Vector2(600, 400)))
	gap(v, 4)
	var row := HBoxContainer.new()
	v.add_child(row)
	button(row, "Ang Baryo: boards and replays", "town_boards")
	button(row, "Mga Papel", "town_journal", "records")
	button(row, "Ayos ng tindahan", "town_looks")
	button(row, "Back", "title")
	focus_first()

func results(r: Dictionary, run: RunState, last: bool) -> void:
	var v := page(0.62, 560)
	v.add_child(Look.label("UMAGA NA", 72, Look.PAPER, "title"))
	v.add_child(Look.label(r.title, 24, Look.DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 34)
	v.add_child(row)
	row.add_child(Look.label(r.rank, 128, {"S": Look.AMBER, "A": Look.GREEN}.get(r.rank, Look.PAPER), "title"))
	var s := VBoxContainer.new()
	s.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_child(s)
	for line: String in ["Night score  %d" % r.points, "Run total  %d" % run.score(), "Served %d,  refused %d impostors" % [r.tally.served, r.tally.caught], "Sales P%d of P%d" % [r.pesos, r.quota], "Candles left  %d" % run.candles]:
		s.add_child(Look.label(line, 24, Look.PAPER, "strong"))
	if r.tally.mistakes == 0:
		v.add_child(Look.label("Malinis. A flawless night relights a candle." if run.mode != "endless" else "Malinis. A flawless wave.", 23, Look.AMBER, "strong"))
	if r.tally.turned_away > 0:
		v.add_child(Look.label("Neighbours lost this run: %d of 3" % run.lost.size(), 23, Look.RED, "strong"))
	gap(v, 8)
	button(v, "Continue", "after_results", last)
	focus_first()

func boons(run: RunState) -> void:
	var v := page(0.70, 640)
	v.add_child(Look.label("PAMANA NI LOLA", 60, Look.PAPER, "title"))
	v.add_child(Look.label("One thing before dark. You have P%d." % run.pesos, 24, Look.DIM))
	gap(v, 6)
	for id in Boons.offer(hash([run.run_seed, run.night]), run.boons, run.candles, run.max_candles()):
		var b: Dictionary = Boons.ALL[id]
		button(v, "%s   P%d\n%s" % [b.name, b.cost, b.en], "buy", id, run.pesos >= int(b.cost))
	button(v, "Save the money", "buy", "")
	focus_first()

func game_over(ending: String, r: Dictionary, run: RunState, filed: Dictionary) -> void:
	var good := ending in ["home", "caught"]
	var v := page(0.88, 700, false, good)
	var e: Array = ENDINGS.get(ending, ["UMAGA NA", "The night is over. The street is wet and ordinary."])
	v.add_child(Look.label(e[0], 68, Look.PAPER if good or r.failed == "" else Look.RED, "title"))
	v.add_child(para(Look.label(e[1], 25, Look.PAPER), 680))
	if r.failed != "" and r.tally.has("last_tell"):
		v.add_child(para(Look.label("Remember: " + Nights.TELLS[r.tally.last_tell].en, 23, Look.AMBER, "strong"), 680))
	elif r.failed == "tiktik":
		v.add_child(para(Look.label("Remember: faint ticking is close. Look up when it goes quiet.", 23, Look.AMBER, "strong"), 680))
	gap(v, 8)
	v.add_child(Look.label("%d" % run.score(), 78, Look.AMBER, "title"))
	var note := "Previous best %d" % filed.previous
	if filed.new_best:
		note = "New personal best!" + ("  Beat %d by %d." % [filed.previous, run.score() - int(filed.previous)] if filed.previous > 0 else "")
	elif filed.previous > 0:
		note = "%d short of your best, %d" % [int(filed.previous) - run.score(), filed.previous]
	v.add_child(Look.label(note, 25, Look.GREEN if filed.new_best else Look.DIM, "strong"))
	if run.practice:
		v.add_child(Look.label("Practice run. Not filed as a record.", 21, Look.DIM))
	elif run.mode == "daily":
		v.add_child(Look.label("Official attempt for today." if filed.official else ("Extra attempt. Today's official score: " + (str(Profile.daily_official(run.run_seed, run.mods)) if Profile.daily_official(run.run_seed, run.mods) >= 0 else "abandoned")), 21, Look.DIM))
	v.add_child(Look.label("Longest streak %d    Night %d    %d:%02d on shift" % [run.acc.best_streak, run.night + 1, int(run.clock) / 60, int(run.clock) % 60], 22, Look.DIM))
	gap(v, 8)
	button(v, "Isa pa   ·   Again", "again")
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
