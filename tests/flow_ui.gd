extends Node
## Every page fits the smallest supported window, ink is legible on its paper, and HUD lines keep apart.

var bad := 0
var checks := 0

func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)

func light(c: Color) -> float:
	var l := c.srgb_to_linear()
	return 0.2126 * l.r + 0.7152 * l.g + 0.0722 * l.b

func contrast(a: Color, b: Color) -> float:
	var x := light(a)
	var y := light(b)
	return (maxf(x, y) + 0.05) / (minf(x, y) + 0.05)

func _ready() -> void:
	# The dim side of a page under candlelight, as the shader draws it.
	var dim: Color = Sheet.TINTS[Sheet.Kind.LEDGER]
	dim = Color(dim.r * 0.80, dim.g * 0.81, dim.b * 0.84)
	for tone: Color in Look.INKS:
		ok(contrast(Look.INKS[tone], dim) >= 4.5, "ink %s reads on paper (%.1f)" % [Look.INKS[tone].to_html(false), contrast(Look.INKS[tone], dim)])
	for kind in [Sheet.Kind.TAPE, Sheet.Kind.CARD]:
		for tone: Color in [Look.PAPER, Look.DIM] if kind == Sheet.Kind.CARD else [Look.PAPER]:
			ok(contrast(Look.INKS[tone], Sheet.TINTS[kind]) >= 2.9 if tone == Look.DIM else contrast(Look.INKS[tone], Sheet.TINTS[kind]) >= 4.5, "ink reads on kind %d" % kind)
	ok(contrast(Look.LCD, Sheet.TINTS[Sheet.Kind.PHONE]) >= 4.5, "the phone reads")

	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	var u: Screens = main.screens
	var t := u.town
	var run := TownRun.begin("town", 9)
	run.night = 3
	run.debt = 180
	run.pesos = 999
	run.lost = ["totoy", "tess"]
	run.trust.nena = 3
	run.trust.kap = -2
	run.notes = TownStory.NOTES.keys()
	Profile.town.run = {state = run.to_dict(), nights = [], buys = [], shop = true}
	var pages := {title = u.title, story = u.setup.bind("story"), daily = u.setup.bind("daily"), settings = u.settings.bind("title"), records = u.records, pause = u.pause, live = u.pause.bind(true),
		town = t.setup.bind("town"), seeded = t.setup.bind("seeded"), nightmare = t.setup.bind("nightmare"), challenges = t.challenges, evening = t.evening.bind(run), good = t.finale.bind("pahinga", run, false), lost = t.finale.bind("manananggal", run, true),
		journal = t.journal.bind(run, "evening"), boards = t.boards, looks = t.looks, lan = u.lan.menu.bind({}), lobby = u.lan.lobby.bind("versus", true, "Apo", "", false, ["192.168.100.200"], 0)}
	for n: String in pages:
		(pages[n] as Callable).call()
		for i in 3:
			await get_tree().process_frame
		var room := get_viewport().get_visible_rect()
		for c: Control in u._page.find_children("*", "Control", true, false):
			if (c is Sheet or c is Button) and c.is_visible_in_tree() and not c.find_parent("*Scroll*"):
				var inside := c.get_parent()
				while inside and not inside is ScrollContainer:
					inside = inside.get_parent()
				if not inside and not room.encloses(c.get_global_rect()):
					ok(false, "%s: %s stays on screen (%s)" % [n, c.get("text") if c is Button else "page", c.get_global_rect()])
		ok(get_viewport().gui_get_focus_owner() is Button, "%s starts with a choice focused" % n)
	main.free()

	var r := RunState.begin("story", 3)
	var night := Night.new(r)
	add_child(night)
	await get_tree().process_frame
	var h := night.hud
	h._show_prompt("Ibigay|Hand it over", true)
	h.speak("Aling Nena", "Pabili ng kape, 'nak. Ang lakas ng ulan!", "Coffee, please.", 9.0)
	h.hint("Tumapat sa butas ng bubong.", "Stand below a hole in the roof.")
	h.lesson("Umuulan. Ang tao, basa.", "It was dry. Nobody walks here dry tonight.")
	h.text_message("Lola Lina", "Isang beses lang sila bumibili sa isang gabi. Nasa listahan ang mga tapos na.", "They only come once a night. The listahan shows who is done.")
	h._ask.visible = true
	for i in 3:
		await get_tree().process_frame
	h._ask.visible = true
	var boxes := {prompt = h._ask, name = h._name, line = h._line, english = h._line_en, hint = h._hint_box, lesson = h._lesson, text = h._toast}
	var names := boxes.keys()
	for i in names.size():
		for j in range(i + 1, names.size()):
			var a: Rect2 = (boxes[names[i]] as Control).get_global_rect()
			var b: Rect2 = (boxes[names[j]] as Control).get_global_rect()
			# Tall glyph boxes of neighbouring subtitle lines may touch; words may not.
			ok(a.intersection(b).size.y < 9.0, "%s and %s keep apart (%s, %s)" % [names[i], names[j], a, b])
	night.free()
	print("%s flow_ui: %d checks, %d failed" % ["PASS" if bad == 0 else "FAIL", checks, bad])
	get_tree().quit(1 if bad else 0)
