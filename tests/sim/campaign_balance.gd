extends SceneTree
## Whole six-night runs with shopping between nights. -- <skill> <first seed> <runs>
func _initialize() -> void:
	var a := OS.get_cmdline_user_args(); var skill := a[0]; var ends := {}; var reach := [0, 0, 0, 0, 0, 0, 0]; var purse := [0, 0, 0, 0, 0, 0]; var debt := 0; var lost := 0; var pts: Array = []; var ups := 0; var harms := {}
	for i in int(a[2]):
		var run := TownRun.begin("town", (int(a[1]) + i) * 31 + 7, [a[3]] if a.size() > 3 else []); var over := ""
		while over == "":
			if run.night > 0:
				for id: String in ["dasal", "asin", "baterya", "kandila", "piyus", "tabla", "trangka", "pagi", "lente", "bangko", "cctv", "tsinelas", "bayong", "muffler", "poste"]:
					if id != "dasal" or run.candles < 3: run.buy(id)
				for id: String in Items.ALL: run.buy(id)
			run = run.settled(); reach[run.night] += 1; purse[run.night] += run.pesos; var sim := TownSim.new(run, [1]); var bot := TownBot.new(1, skill, i)
			while sim.ending == "": sim.step({1: bot.think(sim)}); sim.events.clear()
			over = run.morning(sim.ending)
		ends[over] = int(ends.get(over, 0)) + 1; debt += run.debt; lost += run.lost.size(); pts.append(run.score()); ups += run.upgrades.size(); reach[6] += int(TownStory.is_good(TownStory.ending_id(over)) or over == "mag_isa")
		for e in run.log: if e.k == "harm": harms[e.how] = int(harms.get(e.how, 0)) + 1
	print("%s seeds %s+: reached %s (last = finished), purse after shopping %s, lost %.1f, upgrades %.1f, points %s, ends %s, harms %s" % [skill, a[1], reach, purse.map(func(x: int) -> int: return x / maxi(1, reach[purse.find(x)])), float(lost) / int(a[2]), float(ups) / int(a[2]), pts, ends, harms]); TownMap.release(); quit()
