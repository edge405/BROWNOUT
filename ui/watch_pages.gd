class_name WatchPages
extends RefCounted
## Menus of the watch: choosing a night, the workbench, the charms, and the account in the morning.

var ui: Screens
var _account: Array = []           ## What the last account was made from, to come back to it.

func _init(screens: Screens) -> void:
	ui = screens

static func clock(seconds: float) -> String:
	return "%d:%02d" % [int(seconds) / 60, int(seconds) % 60]

## The name of a night as part of a line rather than as a heading.
static func night_name(which: int) -> String:
	var s := Lang.say("NIGHT_%d" % (which + 1))
	return s.left(1) + s.substr(1).to_lower()

func play(book: WatchBook) -> void:
	var v := ui.page(0.42, 700, true)
	v.add_child(Look.label(Lang.say("WATCH_TITLE"), 62, Look.PAPER, "title"))
	if book.won.is_empty():
		v.add_child(ui.para(Look.label(Lang.say("WATCH_PITCH"), 22, Look.DIM), 680))
		ui.gap(v, 2)
	v.add_child(Look.label(Lang.say("WATCH_NIGHT"), 23, Look.AMBER, "strong"))
	var nights := HBoxContainer.new()
	nights.add_theme_constant_override("separation", 10)
	v.add_child(nights)
	for i in WatchNights.NIGHTS.size():
		var b := ui.button(nights, night_name(i), "watch_night", i, book.is_open(i))
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if i == book.night:
			b.add_theme_stylebox_override("normal", ui.chosen_box())
	v.add_child(ui.para(Look.label(Lang.say("NIGHTSUB_%d" % (book.night + 1)) + ("" if book.is_open(WatchNights.NIGHTS.size() - 1) else ".  " + Lang.say("NIGHT_LOCKED")), 21, Look.PAPER), 680))
	v.add_child(Look.label(Lang.say("WATCH_LEVEL"), 23, Look.AMBER, "strong"))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	v.add_child(row)
	for id: String in WatchNights.LEVEL_ORDER:
		var b := ui.button(row, Lang.say("LEVEL_" + id.to_upper()), "watch_level", id)
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if id == book.level:
			b.add_theme_stylebox_override("normal", ui.chosen_box())
	v.add_child(ui.para(Look.label(Lang.say("LEVELSUB_" + book.level.to_upper()), 21, Look.PAPER), 680))
	if not book.won.is_empty():
		v.add_child(Look.label(Lang.say("WATCH_CALLING"), 23, Look.AMBER, "strong"))
		var who := HBoxContainer.new()
		who.add_theme_constant_override("separation", 10)
		v.add_child(who)
		for id: String in [""] + Armory.CALLINGS.keys():
			var b := ui.button(who, Lang.say("CALLING_NONE" if id == "" else "SCHOOL_" + id.to_upper()), "watch_calling", id)
			b.alignment = HORIZONTAL_ALIGNMENT_CENTER
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			if id == book.calling:
				b.add_theme_stylebox_override("normal", ui.chosen_box())
		v.add_child(ui.para(Look.label(Lang.say("CALLINGSUB_" + ("NONE" if book.calling == "" else book.calling.to_upper())), 21, Look.PAPER), 680))
	var top := book.top(book.night, book.level)
	v.add_child(Look.label(Lang.say("BEST_NONE") if top.is_empty() else Lang.say("BEST_LINE", {score = top.score, rank = top.rank, time = clock(top.t)}), 21, Look.AMBER, "strong"))
	ui.gap(v, 4)
	var start := ui.button(v, Lang.say("WATCH_START"), "watch_start", book.night)
	for pair: Array in [[["WATCH_ENDLESS", "watch_endless", null], ["WATCH_LAN", "lan", "watch"]], [["HOW_TITLE", "watch_how", "watch"], ["BACK", "title", null]]]:
		var two := HBoxContainer.new()
		two.add_theme_constant_override("separation", 10)
		v.add_child(two)
		for o: Array in pair:
			ui.button(two, Lang.say(o[0]), o[1], o[2]).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	start.grab_focus.call_deferred()

## The whole game on one page, with the player's own keys.
func how(back: String) -> void:
	var v := ui.page(0.80 if back != "pause" else Screens.HIDDEN, 980)
	v.add_child(Look.label(Lang.say("HOW_TITLE"), 50, Look.PAPER, "title"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 40)
	v.add_child(h)
	var a := VBoxContainer.new()
	a.add_theme_constant_override("separation", 4)
	h.add_child(a)
	for i in 5:
		a.add_child(Look.label(Lang.say("HOW_%d" % (i + 1)), 24, Look.AMBER, "strong"))
		a.add_child(ui.para(Look.label(Lang.say("HOWSUB_%d" % (i + 1)), 20), 500))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 3)
	h.add_child(g)
	for id: String in ["hit", "guard", "dodge", "run", "act", "torch", "salt", "fire", "heal", "build"]:
		var c := WatchHud.cap(Controls.cap(id), 18)
		c.size_flags_horizontal = Control.SIZE_SHRINK_END
		g.add_child(c)
		g.add_child(ui.para(Look.label(Lang.say("KEYSUB_" + id.to_upper()), 20), 340))
	ui.button(v, Lang.say("BACK"), "watch_how_back", back)
	ui.focus_first()

func charms(offer: Array) -> void:
	var v := ui.page(0.55, 960)
	_center(v, Look.label(Lang.say("CHARMS_TITLE"), 52, Look.PAPER, "title"))
	_center(v, Look.label(Lang.say("CHARMS_SUB"), 23, Look.DIM))
	ui.gap(v, 6)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 16)
	v.add_child(h)
	var n := 0
	for id: String in offer:
		n += 1
		ui.card(h, 300, "%d   %s" % [n, Lang.say("SCHOOL_" + String(Armory.CHARMS[id].school).to_upper())], Lang.say("CHARM_" + id.to_upper()), Lang.say("CHARMSUB_" + id.to_upper()), "watch_charm", id)
	ui.focus_first()

func bench(f: Fighter, b: Battle, focus := "") -> void:
	var v := ui.page(0.55, 860)
	v.add_child(Look.label(Lang.say("BENCH_TITLE"), 48, Look.PAPER, "title"))
	v.add_child(Look.label(Lang.say("BENCH_SUB"), 21, Look.DIM))
	var have: Array = []
	for k: String in Armory.STUFF:
		have.append("%d %s" % [f.stuff[k], Lang.say("STUFF_" + k.to_upper())])
	v.add_child(Look.label(Lang.say("BENCH_HAVE", {what = "    ".join(PackedStringArray(have))}), 23, Look.AMBER, "strong"))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	var first: Button = null
	for id: String in Armory.BENCH_ORDER:
		var state := b.bench_state(f, id)
		var top := WatchHud.things(Armory.BENCH[id].cost)
		if state == "have": top = Lang.say("BENCH_DONE")
		elif state == "locked": top = Lang.say("BENCH_LOCKED", {what = Lang.say("BENCH_" + String(Armory.BENCH[id].need).to_upper())})
		var c := ui.card(g, 418, top, Lang.say("BENCH_" + id.to_upper()), Lang.say("BENCHSUB_" + id.to_upper()), "watch_forge", id, state == "ok", 104)
		if state == "ok" and (first == null or id == focus):
			first = c
	var close := ui.button(v, Lang.say("BENCH_CLOSE"), "watch_close")
	(first if first else close).grab_focus.call_deferred()

func pause(live: bool) -> void:
	var v := ui.page(0.62, 420)
	v.add_child(Look.label(Lang.say("PAUSED"), 62, Look.PAPER, "title"))
	if live:
		v.add_child(ui.para(Look.label(Lang.say("PAUSED_LIVE"), 21, Look.RED), 400))
	ui.gap(v, 6)
	ui.button(v, Lang.say("RESUME"), "resume")
	if not live:
		ui.button(v, Lang.say("RESTART_NIGHT"), "restart")
	ui.button(v, Lang.say("HOW_TITLE"), "watch_how", "pause")
	ui.button(v, Lang.say("SETTINGS"), "settings", "pause")
	ui.button(v, Lang.say("LEAVE_NIGHT"), "title_confirm")
	ui.point_first()

func account(r: Dictionary, filed: Dictionary, can_retry_boss: bool, ranked: bool) -> void:
	_account = [r, filed, can_retry_boss, ranked]
	var endless: bool = r.get("endless", false)
	var race: Dictionary = r.get("race", {})
	var good: bool = race.won if not race.is_empty() else r.won
	var v := ui.page(0.74, 820)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 34)
	v.add_child(h)
	var a := VBoxContainer.new()
	a.custom_minimum_size.x = 330
	h.add_child(a)
	a.add_child(Look.label(Lang.say(("WON" if good else "LOST") if race.is_empty() else ("RACE_WON" if good else "RACE_LOST")), 50, Look.PAPER if good else Look.RED, "title"))
	a.add_child(Look.label("%s   ·   %s" % [Lang.say("MODE_ENDLESS") if endless else Lang.say("NIGHT_%d" % (r.night + 1)), Lang.say("LEVEL_" + String(r.level).to_upper()) + ("" if r.get("calling", "") == "" else "   ·   " + Lang.say("SCHOOL_" + String(r.calling).to_upper()))], 21, Look.DIM))
	if not race.is_empty():
		a.add_child(ui.para(Look.label(Lang.say("RIVAL_LINE", {who = race.who, n = race.nests, lamp = race.lamp}), 23), 330))
	if r.won:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 22)
		a.add_child(line)
		line.add_child(Look.label(r.rank, 124, {"S": Look.AMBER, "A": Look.GREEN}.get(r.rank, Look.PAPER), "title"))
		var s := VBoxContainer.new()
		s.alignment = BoxContainer.ALIGNMENT_CENTER
		line.add_child(s)
		s.add_child(Look.label(str(r.score), 46, Look.PAPER, "title"))
		if not r.get("shared", false):
			s.add_child(Look.label(Lang.say("BEST_NEW") if filed.best else Lang.say("BEST_WAS", {score = filed.before}), 21, Look.GREEN if filed.best else Look.DIM, "strong"))
	elif not good:
		a.add_child(Look.label(Lang.say("LOST_HOW", {time = clock(r.t), n = r.nests}), 21, Look.DIM))
		if endless:
			a.add_child(Look.label(Lang.say("BEST_NEW") if filed.best else Lang.say("BEST_WAS", {score = filed.before}), 25, Look.GREEN if filed.best else Look.DIM, "strong"))
			if filed.get("place", 0) > 0:
				a.add_child(Look.label(Lang.say("ENDLESS_PLACE", {n = filed.place}), 21, Look.PAPER))
		ui.gap(a, 4)
		a.add_child(Look.label(Lang.say("LESSON_TITLE"), 23, Look.AMBER, "strong"))
		a.add_child(ui.para(Look.label(Lang.say(r.lesson), 23), 330))
	if not ranked:
		a.add_child(ui.para(Look.label(Lang.say("LAN_NO_RECORD" if r.get("shared", false) else "UNRANKED"), 19, Look.DIM), 330))
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 1)
	h.add_child(g)
	for l: Array in r.lines:
		var n: Variant = clock(l[1]) if l[0] == "time" else l[1]
		var name := Look.label(Lang.say("LINE_" + String(l[0]).to_upper(), {n = n}), 22)
		name.custom_minimum_size.x = 330
		g.add_child(name)
		_right(g, "%+d" % l[2], Look.RED if l[2] < 0 else Look.PAPER)
	g.add_child(Look.label(Lang.say("LINE_LEVEL"), 22, Look.DIM))
	_right(g, "x%.1f" % r.factor, Look.DIM)
	g.add_child(Look.label(Lang.say("LINE_TOTAL"), 26, Look.AMBER, "strong"))
	_right(g, str(r.score), Look.AMBER, 26)
	ui.gap(v, 6)
	var over: bool = r.won and r.get("last", false)
	if over:
		ui.button(v, Lang.say("ENDING_SEE"), "watch_ending")
	if r.get("shared", false):
		if r.host:
			ui.button(v, Lang.say("AGAIN"), "lan_again")
		else:
			v.add_child(Look.label(Lang.say("LAN_HOST_NEXT"), 22, Look.DIM))
		ui.button(v, Lang.say("LAN_LEAVE"), "title")
		return ui.focus_first()
	var again := ui.button(v, Lang.say("AGAIN"), "watch_again")
	if endless:
		ui.button(v, Lang.say("BOARDS_TITLE"), "watch_boards")
	if can_retry_boss:
		ui.button(v, Lang.say("AGAIN_BOSS"), "watch_boss")
	ui.button(v, Lang.say("TO_TITLE"), "title")
	if over:
		return ui.focus_first()
	again.grab_focus.call_deferred()

func account_again() -> void:
	account(_account[0], _account[1], _account[2], _account[3])

## After the last night: what became of the village, and which nights were kept to get there.
func ending(book: WatchBook) -> void:
	var v := ui.page(0.30, 780)
	v.add_child(Look.label(Lang.say("ENDING_TITLE"), 56, Look.PAPER, "title"))
	for i in 3:
		v.add_child(ui.para(Look.label(Lang.say("ENDING_%d" % (i + 1)), 23), 760))
	ui.gap(v, 6)
	v.add_child(Look.label(Lang.say("ENDING_KEPT"), 23, Look.AMBER, "strong"))
	var g := GridContainer.new()
	g.columns = 4
	g.add_theme_constant_override("h_separation", 30)
	g.add_theme_constant_override("v_separation", 1)
	v.add_child(g)
	for i in WatchNights.NIGHTS.size():
		var top := {}
		var where := ""
		for id: String in WatchNights.LEVEL_ORDER:
			var t := book.top(i, id)
			if not t.is_empty() and (top.is_empty() or t.score > top.score):
				top = t
				where = id
		g.add_child(Look.label(night_name(i), 22))
		g.add_child(Look.label("-" if where == "" else Lang.say("LEVEL_" + where.to_upper()), 22, Look.DIM))
		g.add_child(Look.label("" if where == "" else "%s   %d" % [top.rank, top.score], 22, Look.AMBER, "strong"))
		g.add_child(Look.label("" if where == "" else clock(top.t), 22, Look.DIM))
	ui.gap(v, 6)
	v.add_child(ui.para(Look.label(Lang.say("ENDING_NEXT"), 20, Look.DIM), 760))
	ui.button(v, Lang.say("BACK"), "watch_ending_back")
	ui.focus_first()

## The best of the watch: each night, and the ten longest nights without a morning, at each level.
func boards(book: WatchBook) -> void:
	var v := ui.page(0.74, 900)
	v.add_child(Look.label(Lang.say("BOARDS_TITLE"), 54, Look.PAPER, "title"))
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 34)
	v.add_child(h)
	for id: String in WatchNights.LEVEL_ORDER:
		var a := VBoxContainer.new()
		a.custom_minimum_size.x = 276
		a.add_theme_constant_override("separation", 2)
		h.add_child(a)
		a.add_child(Look.label(Lang.say("LEVEL_" + id.to_upper()), 29, Look.AMBER, "strong"))
		for i in WatchNights.NIGHTS.size():
			a.add_child(Look.label(Lang.say("NIGHT_%d" % (i + 1)), 21, Look.DIM, "strong"))
			var top := book.top(i, id)
			a.add_child(Look.label("-" if top.is_empty() else "%d   %s   %s" % [top.score, top.rank, clock(top.t)], 24))
		ui.gap(a, 6)
		a.add_child(Look.label(Lang.say("MODE_ENDLESS"), 21, Look.DIM, "strong"))
		var list: Array = book.endless.get(id, [])
		if list.is_empty():
			a.add_child(Look.label("-", 24))
		for i in list.size():
			a.add_child(Look.label("%d.  %d   ·   %s" % [i + 1, int(list[i].score), Lang.say("BOARDS_ROW", {n = int(list[i].waves), time = clock(list[i].t)})], 21))
	ui.gap(v, 8)
	ui.button(v, Lang.say("RECORDS_EARLIER"), "records")
	ui.button(v, Lang.say("BACK"), "title")
	ui.focus_first()

func _right(to: Container, text: String, color: Color, px := 22) -> void:
	var l := Look.label(text, px, color, "strong")
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	l.custom_minimum_size.x = 90
	to.add_child(l)

func _center(to: Container, l: Label) -> void:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	to.add_child(l)
