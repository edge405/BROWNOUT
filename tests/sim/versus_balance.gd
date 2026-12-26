extends SceneTree
## Bots play whole duels on the real simulation. -- <keeper skill> <matches>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var skill := a[0]; var n := int(a[1]); var wins := 0; var ends := {}; var harms := {}; var left := 0.0; var earned: Array = []; var salted := 0
	for i in n:
		var r := TownRun.begin("versus", i * 13 + 1).settled(); var s := LocalSession.new(r, [1], 2, 1); var sim := s.sim; var bot := TownBot.new(1, skill, i); var hunter := NetBot.new(); var snap := Snapshot.make(sim, 2)
		while sim.ending == "":
			if sim.ticks % 3 == 0: snap = Snapshot.make(sim, 2)
			sim.step({1: bot.think(sim), 2: hunter.think(snap, sim.hunter.pos).pack()}); sim.events.clear()
		var won := sim.ending == "dawn" and sim.earned >= int(sim.config.quota); wins += int(won); ends[sim.ending] = int(ends.get(sim.ending, 0)) + 1; left += r.candles; earned.append(sim.earned)
		for e in r.log:
			if e.k == "harm": harms[e.how] = int(harms.get(e.how, 0)) + 1
			if e.k in ["warded", "banished"]: salted += 1
	earned.sort(); print("%s keeper wins %d of %d, candles left %.1f, P%d median of 130, repelled %d, ends %s harms %s" % [skill, wins, n, left / n, earned[n / 2], salted, ends, harms]); TownMap.release(); quit()
