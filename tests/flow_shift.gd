extends "res://tests/bot.gd"
## Plays full nights with movement and action keys only, reading clues from what is on screen,
## with human reaction delays. Proves the clock, distances and patience fit together.
const REACT := 0.55
var log := []
func looks_human() -> bool:
	var v := night.window.visitor
	return v.visible_hands() <= 2 and v.is_wet and not night.window.visit.person in night.window.served and not night.window.visit.person in night.run.lost and not night.window._money.showing_leaves()
func roof() -> bool:
	var b := night.roof.brain
	if b.state == TiktikBrain.State.CORNER:
		await wait(REACT); var g := Store.GAPS[b.gap]; await walk(Vector3(clampf(g.x * 0.5, -1.2, 1.2), 0, clampf(g.z, 1.6, 3.2)), 0.5, 3.0); await face(g)
		if not night.power.model.light_on: await tap("light")
		await until(func() -> bool: return b.state != TiktikBrain.State.CORNER, 3.0); if night.power.model.light_on: await tap("light")
		return true
	if b.state == TiktikBrain.State.INSIDE:
		hold("crouch"); await walk(Vector3(0, 0, 0.45), 0.15, 5.0); await until(func() -> bool: return b.state != TiktikBrain.State.INSIDE, 14.0); await walk(Vector3(0, 0, 1.3)); release("crouch"); await wait(0.3); return true
	return false
func shift(n: int, s: int) -> void:
	if night: night.free()
	var r := RunState.begin("story", s); r.night = n; night = Night.new(r); add_child(night); await frames(3)
	var w := night.window; var done := [false]; night.finished.connect(func(_r: Dictionary) -> void: done[0] = true)
	var guard := 0
	while not night.ending and guard < 4000:
		guard += 1
		if await roof(): continue
		if night.power.model.battery < 0.25 and night.store.stock.left.baterya > 0 and w.phase == WindowService.Phase.QUIET: await fetch("baterya"); await tap("spend"); continue
		if w.phase == WindowService.Phase.SHUT:
			if w.timer <= 0.0: await to_window(); await wait(0.2); await tap("use")
			else: await frames(6)
			continue
		if w.phase != WindowService.Phase.WAITING: await frames(6); continue
		var id := w.visit.index; await to_window(); await wait(REACT)
		if w.visit.hides_hands and w.visitor.visible_hands() == 0: await tap("use"); await wait(REACT)
		if night.config.tells.has("leaf"): await tap("light"); await face(WindowService.MONEY_AT); await wait(0.7)
		var good := looks_human(); if night.power.model.light_on: await tap("light")
		if good:
			for item: String in w.remaining.duplicate():
				if w.phase == WindowService.Phase.WAITING and not item in night.player.held: await fetch(item); await roof()
			await to_window(); await wait(REACT); good = looks_human()
			if w.phase != WindowService.Phase.WAITING or w.visit.index != id: continue
			for k in 2:
				if good and w.phase == WindowService.Phase.WAITING: await tap("use")
		if not good and w.phase == WindowService.Phase.WAITING:
			await face(WindowService.FACE); await refuse()
			for item: String in night.player.held.duplicate(): await fetch(item)
	await until(func() -> bool: return done[0], 10.0)
	var res := night.result(); ok(res.failed == "", "night %d is winnable by keys" % (n + 1)); ok(night.pesos_tonight >= night.config.quota, "night %d quota reachable: P%d of P%d" % [n + 1, night.pesos_tonight, night.config.quota])
	info("night %d seed %d: rank %s, %d pts, served %d, caught %d, warded %d, mistakes %d, candles %d, battery %.0f%%" % [n + 1, s, res.rank, res.points, res.tally.served, res.tally.caught, res.tally.warded, res.tally.mistakes, night.run.candles, night.power.model.battery * 100])
func run() -> void:
	var only := -1
	for a in OS.get_cmdline_user_args(): if a.begins_with("--night="): only = int(a.trim_prefix("--night="))
	for n in ([0, 2, 3] if only < 0 else [only]): await shift(n, 21 + n)
