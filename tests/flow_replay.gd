extends "res://tests/autobot.gd"
## Losing, playing again, daily determinism, endless, and leaks over repeated restarts.
func run() -> void:
	await boot(); var base := 0; Engine.time_scale = 6.0; main.begin("story", []); main.night.config.quota = 0; await autoplay(400.0, true); ok(main._pending.failed == "taken" and main.screens.open(), "serving everyone loses"); 
	await pick("title"); await frames(5); base = Performance.get_monitor(Performance.OBJECT_NODE_COUNT); var mem := Performance.get_monitor(Performance.MEMORY_STATIC); var orphans := Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)
	for i in 6: main.begin("daily", [], 20261226); await wait(2.0 + i); main.night.window.timer = 0.0; await wait(3.0); main.to_title(); await wait(4.0)
	ok(Performance.get_monitor(Performance.OBJECT_NODE_COUNT) <= base + 6, "no nodes accumulate: %d -> %d" % [base, Performance.get_monitor(Performance.OBJECT_NODE_COUNT)]); ok(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT) <= orphans, "no orphans"); info("memory after 6 restarts %+.1f MB" % ((Performance.get_monitor(Performance.MEMORY_STATIC) - mem) / 1048576.0))
	main.begin("daily", []); await frames(3); var s := []; for i in 6: s.append(main.night.window.plan.visit(i, [], []).person)
	main.begin("daily", []); await frames(3); var s2 := []; for i in 6: s2.append(main.night.window.plan.visit(i, [], []).person)
	ok(s == s2, "daily is identical"); Profile.data.started.clear(); main.begin("daily", []); ok(main._official, "first start is official"); main.begin("daily", []); ok(not main._official, "a second start is not"); Profile.data.started.clear(); main.begin("daily", []); await autoplay(); ok(main.screens.open() and Profile.daily_official(RunState.daily_seed()) == main.run.score() and Scoring.reject_reason(Profile.data.daily.values()[0]) == "", "daily filed and valid: %s" % Scoring.reject_reason(main.run.record("x")))
	main.begin("endless", ["tahimik"], 99); await autoplay(); ok(main.screens.open() and main._pending.failed == "" and main.run.night == 0, "endless wave survived"); await pick("after_results"); await pick("buy"); ok(main.run.night == 1 and main.night.config.title == "Oras 2", "next wave")
	shutdown()
