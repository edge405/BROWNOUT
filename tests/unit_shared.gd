extends SceneTree
## Sharing a night of the watch, without a network: two battles fed the same requests stay the same, a drifted one is
## brought back, one side can leave and return, and nonsense from outside does nothing.
var checks := 0; var failed := 0
func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes: failed += 1; printerr("FAILED: ", what)

func battle(seed_: int, crew := [1, 2]) -> Battle:
	var b := Battle.new(0, "tanod", seed_, crew); b.field = Field.new(); return b

func pair(seed_: int, loss := 0.0) -> Array:
	var out: Array = []; var dice := RandomNumberGenerator.new(); dice.seed = seed_
	for id in [1, 2]:
		var p := WatchPeer.new(battle(seed_), id); var bot := WatchBot.new(id, "average", id); out.append([p, func(b: Battle, _f: Fighter) -> Intent: return bot.think(b), []])
	for i in 2:
		var to: Array = out[1 - i][2]
		out[i][0].send = func(kind: int, d: Variant) -> void:
			if kind == Wire.EVENTS or dice.randf() >= loss: to.append([kind, bytes_to_var(var_to_bytes(d))])
	return out

func run(two: Array, ticks: int) -> void:
	var end: int = two[0][0].tick + ticks; var tries := 0
	while mini(two[0][0].tick, two[1][0].tick) < end and tries < ticks * 6:
		tries += 1
		for s: Array in two:
			for m: Array in s[2].duplicate(): ok_quiet(s[0].hear(m[0], m[1]))
			s[2].clear()
			if s[0].tick < end: s[0].step(s[1])
			s[0].battle.events.clear()
func ok_quiet(v: bool) -> void:
	if not v: ok(false, "a message was not understood")
func done(two: Array) -> void:
	for s: Array in two: s[0].battle.close(); s[0].send = Callable(); s[0].close()

func _initialize() -> void:
	var t0 := Time.get_ticks_msec()
	# A copy goes on exactly like the original.
	var a := battle(31); var bots := [WatchBot.new(1, "average", 1), WatchBot.new(2, "average", 2)]
	for i in 60 * 100: a.step({1: bots[0].think(a), 2: bots[1].think(a)}); a.events.clear()
	var bytes := BattleState.capture(a); var c := battle(99); ok(BattleState.restore(c, bytes), "a battle can be put back"); ok(BattleState.mark(a) == BattleState.mark(c), "and looks the same"); ok(BattleState.capture(c) == bytes, "down to the last number (%d bytes, %d packed)" % [bytes.size(), bytes.compress(FileAccess.COMPRESSION_DEFLATE).size()])
	var same := true
	for i in 60 * 30:
		var asks := {1: bots[0].think(a), 2: bots[1].think(a)}; a.step(asks); c.step(asks); a.events.clear(); c.events.clear()
		if i % 60 == 0 and BattleState.mark(a) != BattleState.mark(c): same = false; print("INFO apart after %d ticks" % i); break
	ok(same, "and goes on the same for half a minute"); ok(not BattleState.restore(c, var_to_bytes([1, 2])) and not BattleState.restore(c, var_to_bytes([{}, {}, {}, [["nobody", {}]], 1, 1, {}, {}])) and BattleState.mark(c) == BattleState.mark(a), "nonsense is refused and changes nothing"); a.close(); c.close()
	# On every night, at many moments: a creature may have died in the middle of a blow.
	for night in 3:
		var one := Battle.new(night, "tanod", 31 + night, [1, 2]); one.field = Field.new(); var two_bots := [WatchBot.new(1, "average", 1), WatchBot.new(2, "average", 2)]; var alike := 0
		for i in 60 * 110:
			one.step({1: two_bots[0].think(one), 2: two_bots[1].think(one)}); one.events.clear()
			if i % 600 == 599: var copy := battle(99); var was := BattleState.capture(one); alike += int(BattleState.restore(copy, was) and BattleState.capture(copy) == was); copy.close()
		ok(alike == 11, "night %d copies exactly at every moment (%d of 11)" % [night + 1, alike]); one.close()
	# Lockstep, on a clean line and a bad one.
	for loss: float in [0.0, 0.25]:
		var two := pair(7 + int(loss * 100), loss); run(two, 60 * 60); ok(two[0][0].tick >= 3600 and two[1][0].tick >= 3600, "a minute is played at %d%% loss" % int(loss * 100)); ok(BattleState.mark(two[0][0].battle) == BattleState.mark(two[1][0].battle) and two[0][0].resyncs == 0, "both see the same night, without help"); done(two)
	# Drift is noticed and mended.
	var two := pair(12); run(two, 1200); (two[1][0].battle.fighters[1] as Fighter).pos += Vector2(0.4, 0); two[1][0].battle.lamp -= 5.0; two[1][0].battle.rng.randf(); ok(BattleState.mark(two[0][0].battle) != BattleState.mark(two[1][0].battle), "the guest drifts"); run(two, 200); ok(two[0][0].resyncs >= 1 and BattleState.mark(two[0][0].battle) == BattleState.mark(two[1][0].battle), "and is brought back (%d)" % two[0][0].resyncs)
	# Gone and back.
	two[0][0].guest_gone(); two[0][2].clear(); two[1][2].clear(); ok(two[0][0].battle.fighters.size() == 1, "the one who dropped out stands aside")
	for i in 300: two[0][0].step(two[0][1]); two[0][0].battle.events.clear()
	ok(two[0][0].alone and two[1][0].tick < two[0][0].tick - 200, "the host plays on"); var brief: Dictionary = bytes_to_var(var_to_bytes(two[0][0].guest_back())); two[1][2].clear(); two[1][0].back(brief); run(two, 600); ok(two[0][0].battle.fighters.size() == 2 and BattleState.mark(two[0][0].battle) == BattleState.mark(two[1][0].battle), "and the guest returns to the same night"); done(two)
	# Whatever arrives, only legal requests come out.
	var peer := WatchPeer.new(battle(3), 1)
	for junk: Variant in [null, 4, [], [1, 2, 3], [0, 0, "x"], [0, 0, range(400)], ["mark", 1], ["state", 5, 5], ["state", 5, PackedByteArray([1, 2])]]: ok(not peer.hear(Wire.CMDS, junk), "nonsense is refused: %s" % str(junk).left(20))
	for junk: Variant in [null, [], [1, NAN, 0.0, 0.0, 0.0, "", []], [1 << 40, 0.0, 9.0, 1e9, 0.0, "x", [["build", "x", 0.0, 0.0, 0.0], ["steal", 1], 7, ["bench", "talas1"]]]]:
		var i := WatchPeer.unpack(junk); ok(i.bits < 512 and i.move.length() <= 1.0 and absf(i.pitch) <= 1.5 and i.orders.size() <= 1, "made legal")
	peer.battle.close(); peer.close()
	# The race.
	var races: Array = []
	for i in 2: var racer := WatchBot.new(1, "average", i); races.append([WatchRace.new(battle(5, [1])), func(b: Battle, _f: Fighter) -> Intent: return racer.think(b), []])
	for i in 2:
		var to: Array = races[1 - i][2]; races[i][0].send = func(kind: int, d: Variant) -> void: to.append([kind, bytes_to_var(var_to_bytes(d))])
	var turn := func(n: int) -> void:
		for k in n:
			for s: Array in races:
				for m: Array in s[2]: ok_quiet(s[0].hear(m[0], m[1]))
				s[2].clear(); s[0].step(s[1]); s[0].battle.events.clear()
	turn.call(120); ok(races[0][0].rival.lamp == 100.0, "news arrives"); var x: Battle = races[0][0].battle; x.fall_dark(); (races[1][0].battle as Battle).fall_dark(); x.nests[0].broods = 2; var raids: int = races[1][0].battle.director.raids; x.gnaw(x.nests[0], 9000.0, x.fighters[1], "apoy"); x.fighters[1].offer = []
	turn.call(150); ok(races[1][0].battle.director.raids > raids and races[1][0].rival.nests == 1, "a broken nest sends a pack to the rival")
	races[1][0].battle.lamp = 0.001; turn.call(4); ok(races[1][0].battle.over == "dark" and x.over == "ahead" and races[0][0].won() and not races[1][0].won(), "a lost lamp loses the race")
	for s: Array in races: s[0].battle.close(); s[0].send = Callable(); s[0].close()
	Field.drop(); print("INFO %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	print("%s unit_shared: %d checks, %d failed" % ["PASS" if failed == 0 else "FAIL", checks, failed]); quit(1 if failed else 0)
