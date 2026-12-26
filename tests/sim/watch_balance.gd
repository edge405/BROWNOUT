extends SceneTree
## Bots play whole nights without drawing anything: godot --headless --script tests/sim/watch_balance.gd -- --skill=average --plan=fair --n=6 --level=tanod --night=0 --verbose
func _initialize() -> void:
	var o := {"skill": "average", "plan": "fair", "n": "6", "level": "tanod", "night": "0", "seed": "100", "crew": "1", "calling": ""}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("="); if kv.size() == 2: o[kv[0]] = kv[1]
	var won := 0; var out: Array = []; var t0 := Time.get_ticks_msec(); var sum := 0.0
	for i in int(o.n):
		var crew := range(1, int(o.crew) + 1)
		var b := Battle.new(int(o.night), o.level, int(o.seed) + i * 7, crew) if o.night != "-1" else Battle.new(0, o.level, int(o.seed) + i * 7, crew, WatchNights.ENDLESS); var bots := {}
		for id: int in crew: bots[id] = WatchBot.new(id, o.skill, i * 13 + id, o.plan); b.order(b.fighters[id], ["calling", o.calling])
		var says: Array = []
		while b.over_t < 0.1 and b.t < 2400.0:
			var c := {}
			for id: int in bots: c[id] = bots[id].think(b)
			b.step(c)
			for e in b.take_events():
				if "--verbose" in OS.get_cmdline_user_args() and e.k in ["raid", "nest_dead", "nest_new", "boss_dead", "nest_wakes", "fall", "boss", "tear", "apart", "last", "felled", "learned", "crash", "end", "dark", "charm", "forged", "friend", "sold", "wrecked", "ambush"]: says.append("%5.1f %s %s lamp %d hp %d" % [b.t, e.k, e.d, b.lamp, b.fighters[1].hp])
		var r := b.result(); sum += b.t; won += 1 if r.won else 0
		out.append("%s t%d lamp%d low%d nests%d falls%d taken%d parry%d slip%d kills%d traps%d %s %d half%s" % ["WON " if r.won else b.over, b.t, b.lamp, b.tally.lamp_low, r.nests, r.tally.falls, r.tally.taken, r.tally.parries, r.tally.slips, r.tally.kills, r.tally.traps, r.rank, r.score, r.half])
		for s: String in says: print("    ", s)
		b.close()
	print("INFO %s%s/%s/%s won %d of %d  avg %.0fs  (%.1fs real)" % [o.calling + " " if o.calling != "" else "", o.skill, o.plan, o.level, won, int(o.n), sum / int(o.n), (Time.get_ticks_msec() - t0) / 1000.0])
	for l: String in out: print("   ", l)
	Field.drop(); quit()
