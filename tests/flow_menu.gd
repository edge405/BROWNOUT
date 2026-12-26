extends "res://tests/autobot.gd"
## The barangay through its menus: start, morning, shop, save and resume, restart, records, replay, exchange and looks.
func press(action: String, data: Variant = null) -> bool:
	for b in main.screens._page.find_children("*", "Button", true, false):
		if b.get_meta("action", "") == action and (data == null or b.get_meta("data") == data) and not b.disabled:
			b.pressed.emit(); await frames(2); return true
	return false
func words() -> String:
	var out := ""
	for l in main.screens._page.find_children("*", "Label", true, false): out += l.text + "\n"
	return out
## The bot plays at once on the session; the view then draws the end.
func quick(skill := "expert", upto := 1.0e9) -> void:
	var n: TownNight = main.town.night; var s: LocalSession = n.session; var bot := TownBot.new(1, skill, 4)
	n.eye.auto = func(_x: Dictionary) -> Cmd: return Cmd.unpack(bot.think(s.sim))
	n._warm = 0; n._process(0.03)
	while s.sim.ending == "" and s.sim.t < upto:
		s.advance(TownSim.TICK, n.eye.sample)
		if s.sim.ending == "": s.events.clear()
	if s.sim.ending != "":
		Engine.time_scale = 8.0; await until(func() -> bool: return main.screens.open(), 20.0); Engine.time_scale = 1.0
## Caught on the last candle, with every warning already spent.
func lose() -> void:
	var sim: TownSim = (main.town.night.session as LocalSession).sim; sim.run.candles = 1; sim.tally.harms = 1; sim.run.flags["taught_aswang"] = true
	sim.keepers[1].safe = 0.0; sim.hurt(sim.keepers[1], "aswang"); Engine.time_scale = 8.0; await until(func() -> bool: return main.screens.open(), 30.0); Engine.time_scale = 1.0
func run() -> void:
	for f: String in ["user://%stown.json" % Settings.profile]: DirAccess.remove_absolute(f)
	await boot()
	await press("legacy"); ok(await press("town_setup", "town"), "the barangay is among the earlier editions"); ok(await press("town_start"), "it starts"); ok(main.town.night != null and main.current() == main.town.night and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED or DisplayServer.get_name() == "headless", "night one opens")
	await tap("pause"); ok(get_tree().paused and main.screens.open(), "Esc pauses"); await press("resume"); ok(not get_tree().paused, "and resumes")
	main.town.run.log.clear(); await quick()
	ok("UMAGA NA" in words() and "Bills" in words(), "morning accounts"); ok(main.town.run.night == 1 and main.town.run.last_bill == 70, "the bill came")
	ok(not main.town.run.practice and Profile.town.run != null and Profile.town.run.shop, "saved between nights"); ok("baryo_1" in Profile.data.achievements, "achievement")
	ok(await press("town_evening"), "on to the evening"); var cash: int = main.town.run.pesos; main.town.run.pesos = 500; var planks: int = main.town.run.price("tabla"); ok(await press("town_buy", "tabla"), "buys a plank"); ok(main.town.run.pesos == 500 - planks and main.town.run.gear.tabla == 3, "paid for"); main.town.run.pesos = cash
	ok(await press("town_journal"), "papers open"); ok(await press("town_evening"), "and close"); await press("title")
	main.town.run = null; await press("legacy"); ok(await press("town_continue"), "continue is offered"); ok(main.town.run.gear.tabla == 3 and main.town.run.night == 1, "with what was bought")
	await press("town_night"); ok(main.town.night != null and main.town.run.night == 1, "night two"); await quick("expert", 20.0); main.town.restart(); await frames(2); ok(main.town.run.practice, "restarting late is practice"); ok(main.town.night.session.now.t < 0.2, "from the beginning")
	main.to_title(); await frames(2); ok(main.town.night == null and main.screens.open() and not get_tree().paused, "back at the title"); ok(Profile.town.run.state.practice, "a run left midway resumes as practice")
	# A nightmare, filed, watched, exported, brought in.
	await press("legacy"); await press("challenges"); ok(await press("town_setup", "nightmare"), "nightmare"); await press("town_preset"); ok(main.screens.town.custom.aswang == 1, "preset"); await press("town_start"); await quick("average"); ok(await press("town_over"), "the run ends")
	ok(await until(func() -> bool: return "Verified" in words(), 30.0), "the tape is checked: " + words()); var key: String = Profile.town.boards.keys()[0]; ok(key == "nightmare" and Profile.town.boards[key].size() == 1, "and filed")
	await press("town_review"); ok(await press("town_watch"), "watch it again"); var w: TownNight = main.town.night; var t0: float = w.session.now.t; await wait(1.0); ok(main.town.watching and w.session.now.t > t0 + 0.5, "the replay runs"); await tap("use"); ok(Engine.time_scale == 2.0, "faster"); await tap("pause"); await frames(3); ok(main.town.night == null and Engine.time_scale == 1.0 and main.screens.open(), "Esc leaves it")
	await press("town_over"); await press("title"); await press("watch_boards"); await press("records"); ok(await press("town_boards"), "boards"); ok(await press("town_export"), "export"); var files := Profile.town.waiting(); ok(files.size() >= 1, "a file is written")
	Profile.town.boards.clear(); await press("town_import"); ok(await until(func() -> bool: return not Profile.town.boards.is_empty(), 30.0), "a friend's file is brought in"); await frames(3)
	ok(await press("town_replay"), "replay from the board"); ok(await until(func() -> bool: return main.town.night != null, 30.0), "winds and plays"); main.town.stop_watching(); await frames(2)
	for f in files: DirAccess.remove_absolute(TownBook.EXCHANGE.path_join(f[0]))
	await press("records"); await press("town_looks"); ok(not await press("town_wear", ["paint", "itim"]) and await press("town_wear", ["paint", "asul"]), "only earned paint can be worn"); ok(Profile.town.looks.paint == "asul", "worn")
	await press("records"); await press("town_journal"); ok("MGA PAPEL" in words(), "papers from every run"); await press("records"); await press("title")
	await press("legacy"); await press("challenges"); await press("town_setup", "seeded"); ok("This week" in words(), "weekly names what walks"); await press("town_start"); ok(main.town.run.run_seed == TownBook.week_seed(), "weekly seed"); await quick("average"); ok(main.screens.open(), "weekly ends"); main.to_title(); await frames(3)
	# Losing the campaign offers the guided way back, once.
	main.town.begin("town", [], {}, 12); await frames(3); await lose()
	await press("town_over"); ok("HINDI ASO" in words(), "a loss is told"); ok(await press("town_guided"), "May Gabay is offered"); ok(main.town.run.mods == ["may_gabay"] and main.town.run.night == 0 and not main.town.run.practice and is_equal_approx(main.town.run.factor(), 0.6), "a fresh guided run")
	await frames(3); await lose(); await press("town_over"); ok("HINDI ASO" in words() and not await press("town_guided"), "but not to someone already using it"); main.to_title(); await frames(3)
	shutdown()
