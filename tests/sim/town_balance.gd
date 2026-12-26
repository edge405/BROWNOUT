extends SceneTree
## Bots play whole barangay nights on the real simulation. -- <skill> <runs> [first night] [last night]
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var skill := a[0]; var runs := int(a[1]); var n0 := int(a[2]) if a.size() > 2 else 0; var n1 := int(a[3]) if a.size() > 3 else 5
	var t0 := Time.get_ticks_usec(); var ticks := 0
	for n in range(n0, n1 + 1):
		var won := 0; var ends := {}; var harms := {}; var pts: Array = []; var money: Array = []; var kinds := {}; var candles := 0.0
		for i in runs:
			var r := TownRun.begin("town", i * 7 + 1); r.night = n; r.gear.pagi = 1 if n >= 2 else 0
			if n > 2: r.upgrades = ["lente", "trangka"]
			var sim := TownSim.new(r); var bot := TownBot.new(1, skill, i)
			while sim.ending == "" and sim.ticks < 20000: sim.step({1: bot.think(sim)})
			ticks += sim.ticks; ends[sim.ending] = int(ends.get(sim.ending, 0)) + 1; won += int(sim.ending == "dawn"); pts.append(r.score()); money.append(sim.earned); candles += r.candles
			for e in r.log: kinds[e.k] = int(kinds.get(e.k, 0)) + 1; if e.k == "harm": harms[e.how] = int(harms.get(e.how, 0)) + 1
		pts.sort(); money.sort()
		for k in kinds: kinds[k] = snappedf(float(kinds[k]) / runs, 0.1)
		print("%-9s N%d dawn %3d%% candles %.1f pts %d/%d P%d/%d harms %s ends %s\n      per night %s" % [skill, n + 1, won * 100 / runs, candles / runs, pts[runs / 2], TownNights.STORY[n].par, money[runs / 2], TownNights.STORY[n].quota, harms, ends, kinds])
	print("INFO %.0f us per tick" % (float(Time.get_ticks_usec() - t0) / ticks)); TownMap.release(); quit()
