extends Node
## One language at a time: every page and every line of a night, in each language, looked through for words of another.

const ENGLISH := ["the", "of", "you", "your", "is", "are", "with", "have", "not", "for", "when", "and", "night", "this", "will", "her", "they", "them", "nothing", "press", "hold"]
const FILIPINO := ["ang", "ng", "mga", "sa", "hindi", "mo", "ka", "na", "ay", "gabi", "kung", "wala", "walang", "kamay", "bintana", "umaga", "tindahan", "baryo", "isang", "niya", "mo", "nito"]
var checks := 0
var bad := 0
var told := {}
var code := ""
var _filipino := {}

func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes and not told.has(code + what):
		bad += 1
		told[code + what] = true
		print("FAILED: ", what)

func look(where: String, text: String) -> void:
	var split := RegEx.create_from_string("[\\p{L}']+")
	var strangers: Array = []
	# A short label has no small words to give it away, but the table knows both its names.
	if (code == "en" and _filipino.has(text)) or (code != "en" and Lang._pairs.has(text)):
		strangers.append(text)
	for m in split.search_all(text.to_lower()):
		if m.get_string() in (FILIPINO if code == "en" else ENGLISH):
			strangers.append(m.get_string())
	ok(strangers.is_empty(), "%s in %s shows %s: %s" % [where, code, strangers, text.replace("\n", " / ").left(150)])

static func _and(a: Dictionary, more: Dictionary) -> Dictionary:
	var out := a.duplicate(); out.merge(more, true); return out

func scan(where: String, root: Node, all := false) -> void:
	for c: Control in root.find_children("*", "Control", true, false):
		if (c is Label or c is Button) and (all or c.is_visible_in_tree()) and not c.has_meta("language"):
			look(where, c.atr(c.text))
		if c is LineEdit:
			look(where, c.atr(c.placeholder_text))
		if c.tooltip_text != "":
			look(where, c.atr(c.tooltip_text))

## Every sheet and button stays on the smallest supported screen, whatever language makes it wider.
func fits(where: String, page: Control) -> void:
	var room := get_viewport().get_visible_rect()
	for c: Control in page.find_children("*", "Control", true, false):
		if not (c is Sheet or c is Button) or not c.is_visible_in_tree(): continue
		var over := c.get_parent()
		while over and not over is ScrollContainer: over = over.get_parent()
		if not over: ok(room.encloses(c.get_global_rect()), "%s in %s: %s stays on screen %s" % [where, code, c.get("text") if c is Button else "page", c.get_global_rect()])

func _ready() -> void:
	for en: String in Lang._pairs: _filipino[Lang._pairs[en]] = true
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	var u: Screens = main.screens
	var t := u.town
	var run := TownRun.begin("town", 9)
	run.night = 3; run.debt = 180; run.pesos = 999; run.lost = ["totoy", "tess"]; run.trust.nena = 3; run.trust.kap = -2; run.notes = TownStory.NOTES.keys(); run.last_bill = 80
	for e: String in ["harm", "turned_away", "walked_off", "walked_off", "delivered"]:
		run.log.append({night = 3, k = e, how = "kapre", t = 5.0, x = 1.0, z = 1.0})
	Profile.town.run = {state = run.to_dict(), nights = [], buys = [], shop = true}
	Profile.town.endings = TownStory.ENDINGS.keys()
	Profile.town.papers = TownStory.NOTES.keys()
	Profile.data.best = {"story+tahimik": {score = 10, streak = 2, night = 1, seconds = 60.0}, "daily": {score = 9, streak = 2, night = 0, seconds = 60.0}, "endless": {score = 8, streak = 2, night = 0, seconds = 60.0}}
	for i in 3:
		Profile.town.boards[["town", "seeded/%d" % (TownBook.week_seed() - 3), "nightmare+isang_kandila"][i]] = [{score = 100, who = "Apo", result = ["pahinga", "tatlo", "white"][i], mode = "town", seed = 1, mods = [], rules = TownScore.VERSION - i % 2}]
	var story := RunState.begin("story", 3)
	var r := {title = "Huling Gabi", rank = "A", points = 100, pesos = 60, quota = 80, failed = "", tally = {served = 3, caught = 2, mistakes = 0, turned_away = 1, last_tell = "dry"}}
	var lost := r.duplicate(); lost.failed = "taken"
	var tr := {trails = [], length = 300.0, opening = {night = 3, clock = 0.0}, ending = "dawn", title = "Baligtad", before = 0, par = 9000, earned = 90, quota = 185, mistakes = 1, skills = {"Mata": 0.5, "Bilis": 0.5, "Tapang": 0.5, "Ingat": 0.5}}
	var dark := tr.duplicate(); dark.ending = "aswang"
	var filed := {previous = 200, new_best = false, official = true}
	var pages := {legacy = u.legacy, story = u.setup.bind("story"), daily = u.setup.bind("daily"), endless = u.setup.bind("endless"), records = u.records, results = u.results.bind(r, story, false), boons = u.boons.bind(story),
		town = t.setup.bind("town"), seeded = t.setup.bind("seeded"), nightmare = t.setup.bind("nightmare"), challenges = t.challenges, evening = t.evening.bind(run), morning = t.morning.bind(tr, run, ""), night_lost = t.morning.bind(dark, run, "aswang"),
		journal = t.journal.bind(run, "evening"), papers = t.journal.bind(null, "records"), boards = t.boards, looks = t.looks, lan = u.lan.menu.bind({"10.0.0.2": {name = "Ana", mode = "versus", proto = -1, port = 1}}, "No answer from 10.0.0.2."), dialing = u.lan.dialing.bind("10.0.0.2"),
		duel = u.lan.lobby.bind("versus", true, "Apo", "", false, ["192.168.100.200", "10.0.0.2"], 0), pair = u.lan.lobby.bind("coop", false, "Apo", "Ana", false, [], 1),
		duel_over = u.lan.result.bind({ending = "dawn", earned = 1, quota = 130}, "versus", false, true, false), pair_over = u.lan.result.bind({ending = "aswang"}, "coop", false, false, false), cut_off = u.lan.result.bind({}, "coop", false, false, false),
		title = u.title, pause = u.pause, live = u.pause.bind(true), how = u.watch.how.bind("title")}
	var book := WatchBook.new("user://no_such_book.json"); book.best["una/tanod"] = {score = 7891, rank = "A", t = 522.0, lamp = 65}; book.endless = {"tanod": range(10).map(func(i: int) -> Dictionary: return {score = 19135.0 - i, waves = 20.0, t = 1470.0})}
	var night := {won = false, how = "dark", score = 18120, factor = 1.0, rank = "-", lines = [["nests", 11, 5500], ["bosses", 2, 3000], ["skill", 21, 420], ["falls", 4, -800]], t = 801.0, lamp = 0.0, level = "bangungot", night = 0, nests = 11, lesson = "LESSON_TIKBALANG"}
	var dawn := night.duplicate(); dawn.merge({won = true, rank = "S", lines = [["nests", 3, 2700], ["boss", 1, 2500], ["lamp", 65, 1170], ["time", 522, 1032], ["clean", 188, 448], ["skill", 14, 391], ["falls", 1, -350]]}, true)
	var ever := night.duplicate(); ever.endless = true
	var fight := Battle.new(0, "tanod", 3)
	var second := WatchBook.new("user://no_such_book.json"); second.won = ["una"]; var hands := {}
	for id: String in Armory.CALLINGS: var w := WatchBook.new("user://no_such_book.json"); w.won = ["una"]; w.calling = id; hands["watch_play " + id] = u.watch.play.bind(w)
	var third := WatchBook.new("user://no_such_book.json"); third.won = ["una", "dalawa", "huli"]; third.night = 2; third.calling = "mangangaso"
	for i in 3: third.best[WatchBook.key(i, "bangungot")] = {score = 18120, rank = "S", t = 1322.0, lamp = 65}
	pages.merge({watch_play_last = u.watch.play.bind(third), watch_ending = u.watch.ending.bind(third), watch_ending_bare = u.watch.ending.bind(book), watch_boards_full = u.watch.boards.bind(third),
		watch_won_last = u.watch.account.bind(_and(dawn, {last = true, night = 2, lesson = "", calling = "mangangaso", lines = [["nests", 3, 2700], ["boss_bakunawa", 1, 2500], ["lamp", 65, 1170], ["time", 522, 1032], ["clean", 188, 448], ["skill", 14, 391], ["falls", 1, -350]]}), {best = true, before = 0}, false, true),
		watch_lost_last = u.watch.account.bind(_and(night, {night = 2, lesson = "LESSON_BAKUNAWA"}), {best = false, before = 0}, true, false), watch_pair_last = u.watch.account.bind(_and(dawn, {last = true, night = 2, shared = true, host = true}), {best = false, before = 0}, false, false)})
	pages.merge(hands); pages.merge({watch_play = u.watch.play.bind(book), watch_play_won = u.watch.play.bind(second), watch_boards = u.watch.boards.bind(book), watch_lost = u.watch.account.bind(night, {best = false, before = 0}, true, false), watch_won = u.watch.account.bind(dawn, {best = true, before = 0}, false, true), watch_ever = u.watch.account.bind(ever, {best = true, before = 0, place = 1}, false, true),
		watch_bench = u.watch.bench.bind(fight.fighters[1], fight), watch_pause = u.watch.pause.bind(true), watch_charms1 = u.watch.charms.bind(["ganti", "bitag", "ningas"]), watch_lan = u.watch_lan.menu.bind({"10.0.0.2": {name = "Ana", mode = "race", proto = -1, port = 1}}, "No answer from 10.0.0.2."), watch_dial = u.watch_lan.dialing.bind("10.0.0.2"), watch_host = u.watch_lan.lobby.bind("watch", true, "Apo", "", "bangungot", 1, ["192.168.100.200", "192.168.100.201", "10.0.0.2"], true), watch_guest = u.watch_lan.lobby.bind("race", false, "Ana", "Apo", "tanod", 1, []),
		watch_race = u.watch.account.bind(_and(dawn, {shared = true, host = true, race = {won = true, who = "Ana", nests = 2, lamp = 41}}), {best = false, before = 0}, false, false), watch_raced = u.watch.account.bind(_and(night, {shared = true, host = false, race = {won = false, who = "Ana", nests = 3, lamp = 88}}), {best = false, before = 0}, false, false), watch_pair = u.watch.account.bind(_and(night, {shared = true, host = false}), {best = false, before = 0}, false, false),
		watch_charms2 = u.watch.charms.bind(["tibay", "gaan", "santelmo"])})
	for tab: String in Screens.TABS: pages["settings " + tab] = u.settings.bind("title", tab)
	for e: String in Screens.ENDINGS: pages["ending " + e] = u.game_over.bind(e, lost if e == "taken" else r, story, filed)
	for e: String in TownStory.ENDINGS: pages["finale " + e] = t.finale.bind(e, run, e == "putol")
	var only := ""
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--night="): only = a.trim_prefix("--night=")
	for c: String in Lang.ORDER if only == "" else [only]:
		code = c
		Settings.put("language", code)
		for n: String in pages:
			(pages[n] as Callable).call()
			for i in 3: await get_tree().process_frame
			scan(n, u._page, true)
			fits(n, u._page)
		for id: String in Profile.ACHIEVEMENTS:
			for half in 2: look("achievement", Lang.t(Profile.ACHIEVEMENTS[id][half]))
		for why: String in ["not a record", "made by another version", "damaged night", "too large"]: look("reason", Lang.t(why))
		_night()
		_town("town"); _town("versus")
		await get_tree().process_frame
	Settings.put("language", "en")
	fight.close()
	main.free()
	print("%s flow_language: %d checks, %d failed" % ["PASS" if bad == 0 else "FAIL", checks, bad])
	get_tree().quit(1 if bad else 0)

## Everything said through the interface of a night, one line after another.
func _say_all(h: HudBase, lines: Array) -> void:
	for l: Array in lines:
		h.speak("", l[0], l[1]); look("speech", h._line.text)
		h.hint(l[0], l[1]); h.lesson(l[0], l[1])

func _night() -> void:
	var run := RunState.begin("story", 3)
	run.night = 3
	var n := Night.new(run)
	add_child(n)
	n.set_process(false)
	scan("story night", n.hud._root, true)
	for list: Array in Messages.STORY:
		for m: Array in list:
			n.hud.text_message(m[1], m[2], m[3]); look("text", n.hud._toast_a.text)
	_say_all(n.hud, Messages.COACH.values())
	for id: String in People.ALL:
		for kind: String in ["order_line", "thanks", "refused"]:
			_say_all(n.hud, [People.says(id, kind, ["asin", "kape"])])
	for t: String in Nights.TELLS:
		_say_all(n.hud, [[Nights.TELLS[t].rule, Nights.TELLS[t].en], [Nights.TELLS[t].rule, Nights.TELLS[t].lesson]])
	for p: String in [n._shelf_prompt("asin"), "Buksan ang bintana|Raise the shutter"]:
		n.hud._show_prompt(p); look("prompt", n.hud._prompt.text)
	n.hud.dawn(n.config.title); look("dawn", n.hud._card.text + " " + n.hud._card_en.text)
	n.free()

func _town(mode: String) -> void:
	var run := TownRun.begin(mode, 7)
	run.night = 5 if mode == "town" else 0
	var s := LocalSession.new(run)
	if mode == "versus": s.now.me.merge({form = "anino", hunter = true, wind = -1.0, stun = 0.0, lakas = 50.0, pounce = 0.0})
	var n := TownNight.new(s, run, TownNights.for_run(run), mode == "versus")
	add_child(n)
	n.set_process(false)
	scan(mode + " night", n.hud._root, true)
	if mode == "versus":
		n.free()
		return
	for list: Array in [TownWords.HINTS.values(), TownWords.HARM.values(), TownWords.NEED.values(), TownWords.CHAT.values(), TownStory.SAY.values(), [TownWords.HOME, TownWords.EMPTY_HOME]]:
		_say_all(n.hud, list)
	for list: Array in TownStory.TEXTS:
		for m: Array in list:
			n.hud.text_message(m[1], m[2], m[3]); look("text", n.hud._toast_a.text)
	for id: String in TownStory.NOTES:
		n.hud.text_message(TownStory.NOTES[id].title, TownStory.NOTES[id].text, TownStory.NOTES[id].en); look("paper", n.hud._toast_a.text + " " + n.hud._toast_from.atr(n.hud._toast_from.text))
	for k: String in TownWords.POINTS:
		look("points", Lang.t(TownWords.POINTS[k]))
	for w: Dictionary in TownNights.WEATHER.values():
		look("weather", Lang.t(w.en))
	for i in TownMap.CAMS.size():
		look("camera", Lang.t(TownMap.CAMS[i].name))
	for d: Dictionary in TownMap.DOORS:
		look("door", Lang.pair("Buksan ang " + d.name, "Open the " + d.en))
	n.free()
