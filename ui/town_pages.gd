class_name TownPages
extends RefCounted
## Menus for the barangay: setup, challenges, the evening shop, morning review, papers, boards and endings.
## Uses the shared page helpers in Screens and emits its choices through them.

const SKILLS := {"Mata": "eyes: right calls at the window", "Bilis": "speed", "Tapang": "courage outside", "Ingat": "care: nobody hurt"}
const PRESETS := [["Banayad", "Gentle", {aswang = 1, tiktik = 1, manananggal = 0, tikbalang = 0, white = 1, kapre = 1, pace = 1}],
	["Karaniwan", "Usual", {aswang = 3, tiktik = 2, manananggal = 2, tikbalang = 2, white = 2, kapre = 2, pace = 2}],
	["Bangungot", "Nightmare", {aswang = 5, tiktik = 5, manananggal = 5, tikbalang = 5, white = 5, kapre = 5, pace = 5}]]

var ui: Screens
var custom := {aswang = 2, tiktik = 2, manananggal = 2, tikbalang = 2, white = 2, kapre = 2, pace = 2}
var _verdict: Label

func _init(owner: Screens) -> void:
	ui = owner

func _tag(text: String, px := 20, color := Look.DIM, kind := "body") -> Label:
	return Look.label(text, px, color, kind)

func _column(to: Container, width: float, space := 3) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.custom_minimum_size.x = width
	v.add_theme_constant_override("separation", space)
	to.add_child(v)
	return v

func _row(to: Container, space := 10) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", space)
	to.add_child(h)
	return h

## A lower button for dense pages.
func _small(b: Button, px := 20) -> Button:
	b.add_theme_font_size_override("font_size", px)
	for state: String in ["normal", "disabled", "hover", "pressed", "hover_pressed", "focus"]:
		var box: StyleBoxFlat = b.get_theme_stylebox(state, "Button").duplicate() if b.is_inside_tree() else null
		if box:
			box.content_margin_top = 3
			box.content_margin_bottom = 3
			b.add_theme_stylebox_override(state, box)
	return b

func saved_line() -> String:
	var r: Dictionary = Profile.town.run
	return "Ituloy ang Baryo   ·   Night %d%s" % [int(r.state.get("night", 0)) + 1, "   (practice)" if r.state.get("practice", false) else ""]

# --- before a run

func setup(mode: String) -> void:
	var v := ui.page(0.60, 700, true)
	var words: Array = {"town": ["ANG BARYO", "Lola is not coming home tonight. Keep the store, walk the lane, and find out what happened to Rosa. Six nights, bills every morning, and everything out there learns."],
		"seeded": ["HAMON NG BARYO", "One night, the same for everyone this week. Four presences chosen by the calendar. Try as often as you like; only your best counts."],
		"nightmare": ["SARILING BANGUNGOT", "Choose what walks tonight. More danger, more points."]}[mode]
	v.add_child(_tag(words[0], 42 if mode == "nightmare" else 60, Look.PAPER, "title"))
	v.add_child(ui.para(_tag(words[1], 22), 680))
	ui.gap(v, 4)
	var best := _tag("", 22, Look.AMBER, "strong")
	var factor := _tag("", 22, Look.PAPER, "strong")
	var refresh := func() -> void:
		var r := {mode = mode, seed = TownBook.week_seed(), mods = ui.mods()}
		best.text = "Best: %d" % Profile.town.best(TownBook.key_of(r))
		factor.text = "Score x%.2f" % (Modifiers.factor(ui.mods()) * (TownNights.custom_factor(custom) if mode == "nightmare" else 1.0))
		if mode == "nightmare":
			factor.text += "      Threat %d / 30" % TownNights.threat(custom)
	if mode == "seeded":
		var names: Array = []
		for k: String in TownNights.seeded(TownBook.week_seed()).beings:
			names.append(TownNights.BEINGS[k].name)
		v.add_child(_tag("This week:  " + ",  ".join(PackedStringArray(names)), 24, Look.RED, "strong"))
	if mode == "nightmare":
		var presets := _row(v)
		for p: Array in PRESETS:
			_small(ui.button(presets, "%s · %s" % [p[0], p[1]], "town_preset", p[2]))
		var grid := GridContainer.new()
		grid.columns = 3
		grid.add_theme_constant_override("h_separation", 16)
		grid.add_theme_constant_override("v_separation", 0)
		v.add_child(grid)
		for id: String in ["aswang", "tiktik", "manananggal", "tikbalang", "white", "kapre", "pace"]:
			grid.add_child(_tag("Dagsa · crowd" if id == "pace" else TownNights.BEINGS[id].name, 22, Look.PAPER, "strong"))
			var n := _tag(str(custom[id]), 22, Look.AMBER, "strong")
			var s := HSlider.new()
			s.max_value = 5
			s.step = 1
			s.value = custom[id]
			s.custom_minimum_size = Vector2(300, 27)
			s.value_changed.connect(func(x: float) -> void:
				custom[id] = int(x)
				n.text = str(int(x))
				refresh.call())
			grid.add_child(s)
			grid.add_child(n)
	for id: String in Modifiers.ALL:
		var c := CheckButton.new()
		c.text = "%s   x%.2f   %s" % [Modifiers.ALL[id].name, Modifiers.ALL[id].factor, Modifiers.ALL[id].en]
		c.button_pressed = id in ui.mods()
		c.toggled.connect(func(on: bool) -> void:
			Sfx.play("ui", -4.0)
			ui.set_mod(id, on)
			refresh.call())
		v.add_child(c)
		_small(c, 20)
	refresh.call()
	var line := _row(v, 40)
	line.add_child(best)
	line.add_child(factor)
	if mode == "town" and Profile.town.run != null:
		v.add_child(_tag("Starting again replaces the run you left unfinished.", 19, Look.RED))
	ui.gap(v, 4)
	var foot := _row(v)
	var start := ui.button(foot, "Buksan ang tindahan   ·   Start", "town_start", mode)
	ui.button(foot, "Back", "title" if mode == "town" else "challenges")
	start.grab_focus.call_deferred()

func challenges() -> void:
	var v := ui.page(0.60, 700, true)
	v.add_child(_tag("MGA HAMON", 66, Look.PAPER, "title"))
	for c: Array in [["Hamon ng Baryo", "One barangay night a week, the same for everyone.", "town_setup", "seeded"], ["Sariling Bangungot", "Build your own night, up to threat 30.", "town_setup", "nightmare"],
			["Hamon ng Araw", "One long shift at the window, the same for everyone today.", "setup", "daily"], ["Walang Umaga", "Endless waves at the window.", "setup", "endless"]]:
		ui.button(v, "%s\n%s" % [c[0], c[1]], c[2], c[3])
	ui.gap(v, 6)
	ui.button(v, "Back", "title")
	ui.focus_first()

# --- between nights

func evening(run: TownRun, focus := "") -> void:
	var v := ui.page(0.78, 1110)
	var next: Dictionary = TownNights.STORY[run.night]
	var top := _row(v, 30)
	top.add_child(_tag("BAGO MAGDILIM", 48, Look.PAPER, "title"))
	var facts := _column(top, 600, 0)
	facts.alignment = BoxContainer.ALIGNMENT_CENTER
	facts.add_child(_tag("P%d in the tin%s" % [run.pesos, "      Debt P%d of P%d" % [run.debt, TownRun.DEBT_LIMIT] if run.debt > 0 else ""], 28, Look.RED if run.debt > 0 else Look.AMBER, "strong"))
	var bill: int = TownNights.BILLS[run.night]
	facts.add_child(_tag("Night %d: %s.   Quota P%d.   %s" % [run.night + 1, next.title, next.quota, "Bill in the morning P%d." % bill if bill > 0 else "Lola comes home after this one."], 21))
	var h := _row(v, 26)
	var a := _column(h, 340)
	a.add_child(_tag("Paninda · stock", 24, Look.AMBER, "strong"))
	var missing := 0
	for id: String in Items.ALL:
		var full: int = Items.ALL[id].stock
		var cost := run.price(id)
		missing += cost
		_small(ui.button(a, "%s   %d/%d%s" % [Gear.describe(id).capitalize(), run.stock[id], full, "      P%d" % cost if cost > 0 else ""], "town_buy", id, cost > 0 and run.pesos >= cost), 19)
	var b := _column(h, 340)
	b.add_child(_tag("Gamit · tools", 24, Look.AMBER, "strong"))
	for id: String in Gear.TOOLS:
		var t: Dictionary = Gear.TOOLS[id]
		var n: int = run.gear.get(id, 0)
		_small(ui.button(b, "%s (%s)   have %d      P%d" % [String(t.name).capitalize(), t.en, n, run.price(id)], "town_buy", id, run.pesos >= run.price(id)), 20)
		b.add_child(ui.para(_tag(t.tip, 17), 330))
	_small(ui.button(b, "Dasal at kandila (light a candle)   %d/%d      P%d" % [run.candles, run.max_candles(), run.price("dasal")], "town_buy", "dasal", run.candles < run.max_candles() and run.pesos >= run.price("dasal")), 20)
	ui.gap(b, 4)
	b.add_child(_tag("Mga kapitbahay · neighbours", 24, Look.AMBER, "strong"))
	b.add_child(ui.para(_tag(_people(run), 18), 330))
	var c := _column(h, 390, 2)
	c.add_child(_tag("Pagbabago · improvements", 24, Look.AMBER, "strong"))
	for id: String in Gear.UPGRADES:
		var u: Dictionary = Gear.UPGRADES[id]
		var own := run.has(id)
		var x := ui.button(c, "%s      %s\n%s" % [u.name, "installed" if own else "P%d" % u.cost, u.en], "town_buy", id, not own and run.pesos >= int(u.cost))
		_small(x, 17)
		x.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var foot := _row(v)
	var go := ui.button(foot, "Buksan ang tindahan   ·   Open the store", "town_night")
	ui.button(foot, "Restock everything   P%d" % missing, "town_restock", null, missing > 0 and run.pesos >= missing)
	ui.button(foot, "Mga Papel", "town_journal", "evening")
	ui.button(foot, "Save and leave", "title")
	for x: Button in ui._page.find_children("*", "Button", true, false):
		if focus != "" and x.get_meta("data", null) == focus and not x.disabled:
			go = x
	go.grab_focus.call_deferred()

func _people(run: TownRun) -> String:
	var friends: Array = []
	var cold: Array = []
	var gone: Array = []
	for id in People.NEIGHBOURS:
		var name: String = People.get_person(id).name
		if id in run.lost:
			gone.append(name)
		elif int(run.trust[id]) >= 2:
			friends.append(name)
		elif int(run.trust[id]) < 0:
			cold.append(name)
	var out := "Help and deliveries earn trust. Friends bring gifts."
	if not friends.is_empty():
		out = "Friends: " + ", ".join(PackedStringArray(friends)) + "."
	if not cold.is_empty():
		out += "\nWary of you: " + ", ".join(PackedStringArray(cold)) + "."
	if not gone.is_empty():
		out += "\nLost: %s. The barangay empties at %d." % [", ".join(PackedStringArray(gone)), TownRun.MAX_LOST]
	return out

# --- after a night

## `over` is the ending id, or "" when another night follows.
func morning(r: Dictionary, run: TownRun, over: String) -> void:
	var v := ui.page(0.80, 1120)
	var h := _row(v, 34)
	var left := _column(h, 500, 6)
	var map := TownMapCard.new()
	map.custom_minimum_size = Vector2(500, 454)
	map.trails = r.trails
	map.length = maxf(1.0, r.length)
	var began: float = r.opening.get("clock", 0.0)
	for e: Dictionary in run.log:
		if int(e.night) == int(r.opening.get("night", 0)):
			var m := e.duplicate()
			m.t = float(e.t) - began
			map.marks.append(m)
	left.add_child(map)
	var s := HSlider.new()
	s.max_value = 1.0
	s.step = 0.002
	s.custom_minimum_size.y = 26
	s.value_changed.connect(func(x: float) -> void:
		map.reveal = x
		map.queue_redraw())
	left.add_child(s)
	var tw := s.create_tween()
	tw.tween_property(s, "value", 1.0, 9.0).from(0.0)
	s.drag_started.connect(tw.kill)
	left.add_child(_tag("Blue is you. Drag to see where everything was. Green marks went well, red ones did not.", 17))
	var right := _column(h, 560, 5)
	right.add_child(_tag("UMAGA NA" if r.ending == "dawn" else "HINDI INABOT NG UMAGA", 58, Look.PAPER if r.ending == "dawn" else Look.RED, "title"))
	right.add_child(_tag("Night %d   ·   %s" % [int(r.opening.get("night", 0)) + 1, r.title] if run.mode == "town" else r.title, 22))
	var row := _row(right, 26)
	var gained: int = run.score() - int(r.before)
	var rank: String = Scoring.rank(gained / run.factor(), {par = r.par}) if r.ending == "dawn" else "D"
	row.add_child(_tag(rank, 112, {"S": Look.AMBER, "A": Look.GREEN}.get(rank, Look.PAPER), "title"))
	var n := _column(row, 380, 0)
	n.alignment = BoxContainer.ALIGNMENT_CENTER
	n.add_child(_tag("Tonight  %d        Run  %d" % [gained, run.score()], 25, Look.PAPER, "strong"))
	n.add_child(_tag("Sales P%d of P%d%s" % [r.earned, r.quota, "" if r.earned >= r.quota else "   short, and it cost a candle"], 22, Look.GREEN if r.earned >= r.quota else Look.RED, "strong"))
	if run.last_bill > 0:
		n.add_child(_tag("Bills P%d   Tin P%d%s" % [run.last_bill, run.pesos, "   Debt P%d" % run.debt if run.debt > 0 else ""], 22, Look.PAPER if run.debt == 0 else Look.RED, "strong"))
	n.add_child(_tag("Candles %d      Best streak %d" % [run.candles, run.acc.best_streak], 22, Look.PAPER, "strong"))
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 14)
	right.add_child(grid)
	for k: String in SKILLS:
		grid.add_child(_tag(k, 23, Look.PAPER, "strong"))
		var bar := ProgressBar.new()
		bar.show_percentage = false
		bar.custom_minimum_size = Vector2(190, 12)
		bar.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		bar.add_theme_stylebox_override("background", Look.panel(Color(0.2, 0.19, 0.18), 0))
		bar.add_theme_stylebox_override("fill", Look.panel(Look.AMBER, 0))
		bar.value = float(r.skills[k]) * 100.0
		grid.add_child(bar)
		grid.add_child(_tag(SKILLS[k], 18))
	for line in advice(r, run):
		right.add_child(ui.para(_tag(line, 20, Look.PAPER), 550))
	ui.gap(right, 4)
	var foot := _row(right)
	ui.button(foot, "Continue", "town_evening" if over == "" else "town_over")
	ui.button(foot, "Panoorin   ·   Watch it again", "town_watch")
	ui.focus_first()

## At most three plain lines: what cost the most, and what would have earned the most.
static func advice(r: Dictionary, run: TownRun) -> Array[String]:
	var out: Array[String] = []
	var n := {}
	var harms := {}
	for e: Dictionary in run.log:
		if int(e.night) == int(r.opening.get("night", 0)):
			n[e.k] = int(n.get(e.k, 0)) + 1
			if e.k == "harm":
				harms[e.how] = int(harms.get(e.how, 0)) + 1
	for how: String in harms:
		if TownWords.HARM.has(how) and out.size() < 2:
			out.append(TownWords.HARM[how][1])
	if n.get("turned_away", 0) > 0:
		out.append("You shut out %d real neighbour%s. Count hands, then look for rain on the coat." % [n.turned_away, "" if n.turned_away == 1 else "s"])
	if n.get("walked_off", 0) > 1 and out.size() < 3:
		out.append("%d customers gave up waiting. A repaired transformer brings them faster but keeps them safer." % n.walked_off)
	if out.is_empty() and r.ending == "dawn":
		out.append("Malinis. Nothing was lost tonight." if r.mistakes == 0 else "Steady work. Deliveries and papers outside are worth the most.")
	return out.slice(0, 3)

func finale(id: String, run: TownRun, practice: bool) -> void:
	var good := TownStory.is_good(id)
	var v := ui.page(0.90, 760)
	var e: Array = TownStory.ENDINGS[id]
	v.add_child(_tag(e[0], 70, Look.PAPER if good else Look.RED, "title"))
	v.add_child(ui.para(_tag(e[1], 26, Look.PAPER), 740))
	if run.mode == "town" and good:
		var left: Array = []
		for act: Array in [["pahinga", "Rosa has not been laid to rest. Her altar is in the chapel."], ["katotohanan", "The truth was never told. The captain's radio is in the hall."], ["putol", "The bargain still stands. The well is behind the old house."]]:
			if not run.flags.get(act[0], false):
				left.append(act[1])
		if not left.is_empty():
			v.add_child(ui.para(_tag("\n".join(PackedStringArray(left)), 21, Look.AMBER), 740))
	ui.gap(v, 6)
	v.add_child(_tag(str(run.score()), 78, Look.AMBER, "title"))
	_verdict = _tag("Practice run. Not filed as a record." if practice else "Checking the tape...", 24, Look.DIM, "strong")
	v.add_child(_verdict)
	v.add_child(_tag("Nights %d    Longest streak %d    Neighbours lost %d    Papers %d    %d:%02d on shift" % [run.night + 1, run.acc.best_streak, run.lost.size(), run.notes.size(), int(run.clock) / 60, int(run.clock) % 60], 21))
	ui.gap(v, 8)
	ui.button(v, "Isa pa   ·   Again", "town_again")
	if run.mode == "town" and not good:
		ui.button(v, "Ulitin ang gabing ito   ·   Try this night again, as practice", "town_retry")
		if not "may_gabay" in run.mods:
			ui.button(v, "May Gabay   ·   Start again, guided: more warnings, more patience, score x0.6", "town_guided")
	ui.button(v, "Review the night", "town_review")
	ui.button(v, "Title", "title")
	ui.focus_first()

func verdict(text: String, good: bool) -> void:
	if is_instance_valid(_verdict):
		_verdict.text = text
		_verdict.add_theme_color_override("font_color", Look.GREEN if good else Look.DIM)

# --- what has been learned

func journal(run: TownRun, back: String) -> void:
	var v := ui.page(0.88, 1060)
	v.add_child(_tag("MGA PAPEL", 54, Look.PAPER, "title"))
	var have: Array = run.notes if run else Profile.town.papers
	v.add_child(_tag("Found on this run" if run else "Found on every run so far. A new run must find them again.", 20))
	var h := _row(v, 34)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 7)
	for id: String in TownStory.NOTES:
		var n: Dictionary = TownStory.NOTES[id]
		if id in have:
			list.add_child(_tag(n.title, 23, {"relic": Color("d9c7e8"), "proof": Look.RED, "pact": Look.AMBER}.get(n.kind, Look.GREEN), "strong"))
			list.add_child(ui.para(_tag(n.text, 19, Look.PAPER, "hand"), 640))
			list.add_child(ui.para(_tag(n.en, 19), 640))
	if list.get_child_count() == 0:
		list.add_child(_tag("Nothing yet. Look for small glints where people used to live.", 22))
	h.add_child(ui.scroller(list, Vector2(670, 430)))
	var side := _column(h, 350, 7)
	var relics := _count(have, TownStory.RELICS)
	var proofs := _count(have, TownStory.PROOFS)
	for part: Array in [["Mga gamit ni Rosa", Color("d9c7e8"), "%d of 3 found. Bring all three, and a candle, to the empty frame in the chapel." % relics, "pahinga"],
			["Ebidensya", Look.RED, "%d of 5 found. Four are enough for the radio in the barangay hall, on the last night." % proofs, "katotohanan"],
			["Ang kasunduan", Look.AMBER, "You know how to end it: salt, in the well, on the last night." if "kasunduan" in have else "Lola promised something to someone. She wrote it down.", "putol"]]:
		side.add_child(_tag(part[0], 25, part[1], "strong"))
		side.add_child(ui.para(_tag("Done." if run and run.flags.get(part[3], false) else part[2], 20), 340))
	side.add_child(_tag("Mga wakas · endings  %d / %d" % [Profile.town.endings.size(), TownStory.ENDINGS.size()], 23, Look.PAPER, "strong"))
	var seen: Array = []
	for id: String in Profile.town.endings:
		if TownStory.ENDINGS.has(id):
			seen.append(String(TownStory.ENDINGS[id][0]).capitalize())
	side.add_child(ui.para(_tag(", ".join(PackedStringArray(seen)), 18), 340))
	ui.gap(v, 4)
	ui.button(v, "Back", "town_evening" if back == "evening" else "records")
	ui.focus_first()

static func _count(have: Array, ids: Array) -> int:
	return ids.filter(func(id: String) -> bool: return id in have).size()

func looks() -> void:
	var v := ui.page(0.35, 480, true)
	v.add_child(_tag("AYOS NG TINDAHAN", 54, Look.PAPER, "title"))
	v.add_child(ui.para(_tag("Earned by playing. None of it changes the odds.", 21), 470))
	var worn := TownLooks.clean(Profile.town.looks, Profile.data.achievements)
	for slot: String in TownLooks.SLOTS:
		v.add_child(_tag({"paint": "Pintura · paint", "charm": "Sabit sa bintana · window charm", "coat": "Kapote · your coat in shared games"}[slot], 23, Look.AMBER, "strong"))
		var grid := HFlowContainer.new()
		grid.custom_minimum_size.x = 480
		v.add_child(grid)
		for id: String in TownLooks.SLOTS[slot]:
			var t: Dictionary = TownLooks.SLOTS[slot][id]
			var mine := TownLooks.owned(slot, id, Profile.data.achievements)
			var b := _small(ui.button(grid, ("● " if worn[slot] == id else "") + String(t.name), "town_wear", [slot, id], mine), 19)
			b.tooltip_text = t.en if mine else "Locked: " + String(Profile.ACHIEVEMENTS[t.needs][1])
	var next: Array = []
	for slot: String in TownLooks.SLOTS:
		for id: String in TownLooks.SLOTS[slot]:
			var t: Dictionary = TownLooks.SLOTS[slot][id]
			if not TownLooks.owned(slot, id, Profile.data.achievements) and next.size() < 3:
				next.append("%s: %s" % [t.en, Profile.ACHIEVEMENTS[t.needs][1]])
	if not next.is_empty():
		v.add_child(ui.para(_tag("To earn next\n" + "\n".join(PackedStringArray(next)), 18), 470))
	ui.button(v, "Back", "records")
	ui.focus_first()

# --- boards

func _board_name(key: String) -> String:
	var bits := key.split("+")
	var name := bits[0]
	if name.begins_with("seeded/"):
		var n := int(name.get_slice("/", 1)) - 700000
		name = "Hamon ng Baryo, " + ("this week" if n == TownBook.week() else "%d week%s ago" % [TownBook.week() - n, "" if TownBook.week() - n == 1 else "s"])
	else:
		name = {"town": "Ang Baryo", "nightmare": "Sariling Bangungot"}.get(name, name)
	for m in bits.slice(1):
		name += "  +" + String(Modifiers.ALL[m].name)
	return name

func boards(open := "", note := "") -> void:
	var v := ui.page(0.86, 1060)
	v.add_child(_tag("MGA TALA NG BARYO", 54, Look.PAPER, "title"))
	v.add_child(_tag("Every score here was played again from its key presses before it was accepted.", 20))
	var h := _row(v, 34)
	var a := _column(h, 360)
	var keys: Array = Profile.town.boards.keys()
	# Plain boards first, then this week and the ones before it.
	keys.sort_custom(func(x: String, y: String) -> bool:
		var p := TownBook.week_of(x)
		var q := TownBook.week_of(y)
		return x < y if p == q else p < 0 or q >= 0 and p > q)
	if keys.is_empty():
		a.add_child(ui.para(_tag("No finished runs yet.", 22), 350))
	elif open == "" or not open in keys:
		open = keys[0]
	var names := VBoxContainer.new()
	names.custom_minimum_size.x = 345
	a.add_child(ui.scroller(names, Vector2(360, 400)))
	for k: String in keys:
		_small(ui.button(names, ("● " if k == open else "") + _board_name(k), "town_boards", k), 20)
	var b := _column(h, 640, 4)
	var list: Array = Profile.town.boards.get(open, [])
	for i in list.size():
		var r: Dictionary = list[i]
		var line := _row(b, 8)
		var l := _tag("%d.   %d   %s" % [i + 1, int(r.score), r.who], 24, Look.AMBER if i == 0 else Look.PAPER, "strong")
		l.custom_minimum_size.x = 300
		line.add_child(l)
		var end: String = TownStory.ENDINGS[r.result][0] if TownStory.ENDINGS.has(r.result) else r.result
		var d := _tag(end.capitalize(), 18)
		d.custom_minimum_size.x = 170
		d.clip_text = true
		line.add_child(d)
		if int(r.rules) == TownScore.VERSION:
			_small(ui.button(line, "Watch", "town_replay", [open, i]), 18)
		else:
			line.add_child(_tag("Set in an earlier version", 18))
		if int(r.rules) == TownScore.VERSION:
			_small(ui.button(line, "Export", "town_export", [open, i]), 18)
	if note != "":
		v.add_child(ui.para(_tag(note, 20, Look.AMBER), 1040))
	var foot := _row(v)
	ui.button(foot, "Bring in friends' records", "town_import")
	ui.button(foot, "Open the folder", "town_folder")
	var name := LineEdit.new()
	name.text = Profile.town.who
	name.max_length = 14
	name.custom_minimum_size.x = 180
	name.placeholder_text = "Your name"
	name.tooltip_text = "Your name on boards and in shared games"
	name.text_changed.connect(func(t: String) -> void: Profile.town.who = TownBook.clean_name(t))
	name.focus_exited.connect(func() -> void: Profile.town.save())
	foot.add_child(_tag("Name", 21))
	foot.add_child(name)
	ui.button(foot, "Back", "records")
	ui.focus_first()

func working(text: String) -> Label:
	var v := ui.page(0.80, 520)
	var l := _tag(text, 26, Look.PAPER, "strong")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(l)
	ui.button(v, "Cancel", "town_boards", "")
	return l
