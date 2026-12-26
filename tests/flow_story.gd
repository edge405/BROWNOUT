extends "res://tests/autobot.gd"
## The whole game through the menus: pause, restart mid-transition, five nights, ending, record.
func run() -> void:
	await boot()
	ok(main.screens.open() and main.night == null, "title shows"); await pick("legacy"); await pick("setup"); await pick("title"); await pick("watch_boards"); await pick("records"); await pick("title"); await pick("settings"); await pick("settings_back")
	await pick("legacy"); await pick("setup"); await pick("start"); var n: Night = main.night; ok(n != null and n.run.mode == "story", "story starts"); await wait(1.0); n.window.timer = 0.0; await wait(1.0); ok(n.window.phase == WindowService.Phase.COMING, "someone is walking up")
	await tap("pause"); var t := n.clock; var x := n.window.visitor.position; await wait(1.5); ok(get_tree().paused and n.clock == t and n.window.visitor.position == x, "pause freezes a transition"); await tap("pause"); await wait(0.3); ok(not get_tree().paused and n.clock > t, "resume")
	n.window.waited = 3.0; n.player.give("kape"); n.power.model.light_on = true; await tap("pause"); await pick("restart"); var n2: Night = main.night; ok(n2 != n and not is_instance_valid(n) and n2.window.visitor == null and n2.player.held.is_empty() and n2.clock < 0.2 and n2.window.phase == 0 and not n2.power.model.light_on and n2.run.log.is_empty(), "restart inherits nothing")
	n2.window.timer = 0.0; await wait(3.5); n2.player.place(Night.SPAWN); await frames(2); n2.window.refuse(); await wait(0.2); ok(n2.run.lost.size() == 1, "lost someone"); await tap("pause"); await pick("restart"); ok(main.run.lost.is_empty() and main.night.window.timer > 2.5, "restart during a shutter transition clears it"); await wait(4.0)
	ok(main.run.practice, "a replayed night is practice"); main.to_title(); await frames(3); await pick("legacy"); await pick("continue"); ok(main.run.practice, "quitting does not launder it"); main.begin("story", []); await wait(0.3); await tap("pause"); await pick("restart"); ok(not main.run.practice, "restarting before anyone arrives is free")
	Engine.time_scale = 6.0
	var base := 0
	for i in 5:
		main.run.pesos += 100; await autoplay(); 
		if i < 4: ok(main.screens.open() and main.run.night == i and main._pending.failed == "", "night %d survived, rank %s, %d points" % [i + 1, main._pending.rank, main._pending.points]); info("night %d perfect-play points %d rank %s sales P%d/%d" % [i + 1, main._pending.points, main._pending.rank, main._pending.pesos, main._pending.quota]); 
		if i == 1: main.to_title(); await frames(3); await pick("legacy"); await pick("continue"); ok(main.night == null and main.screens.open() and not main.run.practice, "resume at the shop between nights")
		if i != 1 and i < 4: await pick("after_results")
		if i < 4: await pick("buy")
		if i < 4: ok(main.night != null and main.run.night == i + 1 and main.run.boons.size() == i + 1, "boon bought, next night"); ok(Profile.data.run != null and int(Profile.data.run.night) == i + 1, "checkpoint saved")
	ok(main.night == null and main._pending.lola in ["home", "caught"], "story ends with Lola: %s" % main._pending.lola); ok(Profile.best_score("story") == main.run.score() and main.run.score() > 0 and Profile.data.run == null, "record filed"); ok("limang_gabi" in Profile.data.achievements, "achievement")
	info("story perfect-play total %d" % main.run.score())
	shutdown()
