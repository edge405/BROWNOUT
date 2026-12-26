extends SceneTree
## Records are proven by playing them again. A bot plays a campaign with shopping; honest records pass, edited ones do not.
var checks := 0; var failed := 0
func ok(v: bool, what: String) -> void:
	checks += 1
	if not v: failed += 1; printerr("FAILED: ", what)
func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	var run: TownRun; var nights: Array = []; var over := ""
	for s in [3, 8, 21]:
		run = TownRun.begin("town", s, ["nagmamadali"]); nights = []; over = ""; var buys: Array = []
		while over == "":
			if run.night > 0:
				for id: String in ["asin", "kape", "trangka", "lente", "pagi", "baterya", "noodles", "dasal", "cctv", "piyus"]:
					if run.buy(id): buys.append(id)
				# A save and load between nights must not change anything.
				run = TownRun.from_dict(JSON.parse_string(JSON.stringify(run.to_dict(), "", true, true)))
			run = run.settled()
			var sim := TownSim.new(run, [1]); var bot := TownBot.new(1, "expert", s); var tape := PackedByteArray()
			while sim.ending == "":
				var c := bot.think(sim); tape.append_array(c); sim.step({1: c}); sim.events.clear()
			nights.append({buys = buys, tape = TownTape.squeeze(tape)}); buys = []
			over = run.morning(sim.ending)
		print("INFO campaign %d: %d nights, %s, %d points, P%d debt %d, lost %d, upgrades %s, %d KB" % [s, nights.size(), over, run.score(), run.pesos, run.debt, run.lost.size(), run.upgrades, JSON.stringify(nights).length() / 1024])
		if nights.size() >= 3: break
	ok(nights.size() >= 2, "the campaign lasts more than a night")
	var r := TownTape.record(run, nights, TownStory.ending_id(over), "Test")
	ok(TownTape.malformed(r) == "", "record is well formed: " + TownTape.malformed(r))
	var t1 := Time.get_ticks_msec(); var why := TownTape.Check.new(r).finish()
	ok(why == "", "an honest record passes: " + why); print("INFO checking took %d ms" % (Time.get_ticks_msec() - t1))
	var c0 := TownTape.Check.new(r, nights.size() - 1); c0.finish(); ok(c0.reason == "" and c0.run.night == nights.size() - 1, "stops at the opening of the last night")
	# A single short night for the edits.
	run = TownRun.begin("nightmare", 5, [], {aswang = 5, white = 5, pace = 5}).settled(); var sim := TownSim.new(run, [1]); var tape := PackedByteArray(); var bot := TownBot.new(1, "average", 2)
	while sim.ending == "": var c := bot.think(sim); tape.append_array(c); sim.step({1: c})
	var good := TownTape.record(run, [{buys = [], tape = TownTape.squeeze(tape)}], TownStory.ending_id(run.morning(sim.ending)), "Test")
	ok(TownTape.Check.new(good).finish() == "", "nightmare record passes")
	var edits := {
		"score": func(x: Dictionary) -> void: x.score = int(x.score) + 10,
		"ending": func(x: Dictionary) -> void: x.result = "dawn" if x.result != "dawn" else "aswang",
		"seed": func(x: Dictionary) -> void: x.seed = 6,
		"easier nightmare": func(x: Dictionary) -> void: x.custom.aswang = 0,
		"added modifier": func(x: Dictionary) -> void: x.mods = ["isang_kandila"],
		"cut tape": func(x: Dictionary) -> void: x.nights[0].tape = TownTape.squeeze(tape.slice(0, tape.size() / 2)),
		"longer tape": func(x: Dictionary) -> void: var e := tape.duplicate(); e.append_array(tape.slice(0, 80)); x.nights[0].tape = TownTape.squeeze(e),
		"purchase": func(x: Dictionary) -> void: x.nights[0].buys = ["dasal"],
		"two nights": func(x: Dictionary) -> void: x.nights.append(x.nights[0]),
		"garbage tape": func(x: Dictionary) -> void: x.nights[0].tape = "!!!!",
		"empty tape": func(x: Dictionary) -> void: x.nights[0].tape = "",
		"wrong types": func(x: Dictionary) -> void: x.mods = "none",
		"unknown modifier": func(x: Dictionary) -> void: x.mods = ["dayami"],
		"mode": func(x: Dictionary) -> void: x.mode = "coop",
		"text in nightmare": func(x: Dictionary) -> void: x.custom.aswang = "5",
		"no nights": func(x: Dictionary) -> void: x.nights = [],
	}
	for k: String in edits:
		var x := good.duplicate(true); edits[k].call(x); ok(TownTape.Check.new(x).finish() != "", "edited record is refused: " + k)
	for junk: Variant in [null, 5, "x", [], {}]: ok(TownTape.malformed(junk) != "", "junk is refused")
	# Boards.
	var file := "user://test_tape_book.json"; DirAccess.remove_absolute(file); var book := TownBook.new(file)
	ok(book.file(good) == 1 and book.best(TownBook.key_of(good)) == int(good.score), "a proven record is filed"); ok(book.file(good) == 0, "and only once")
	for i in 14: var x := good.duplicate(true); x.score = 100 + i; book.file(x)
	ok(book.boards[TownBook.key_of(good)].size() == TownBook.TOP, "boards keep ten")
	book.who = "Ana"; book.looks = {paint = "asul"}; book.save(); var again := TownBook.new(file); ok(again.boards.size() == 1 and again.who == "Ana" and again.looks.paint == "asul", "the book survives a restart")
	ok(TownLooks.clean({paint = "asul", charm = "x"}, []) == TownLooks.DEFAULTS and TownLooks.clean({paint = "asul"}, ["baryo_1"]).paint == "asul", "looks must be earned")
	var f := FileAccess.open(file, FileAccess.WRITE); f.store_string("{broken"); f.close(); ok(TownBook.new(file).boards.is_empty() and FileAccess.file_exists(file + ".bad"), "a broken file is kept aside")
	DirAccess.remove_absolute(file); DirAccess.remove_absolute(file + ".bad")
	ok(TownBook.clean_name("  \n\tJuan de la Cruz the Third ").length() <= 14 and TownBook.clean_name("") == "Apo", "names are cleaned")
	TownMap.release(); print("INFO took %d ms" % (Time.get_ticks_msec() - t0)); print("%s unit_tape: %d checks, %d failed" % ["PASS" if failed == 0 else "FAIL", checks, failed]); quit(1 if failed else 0)
