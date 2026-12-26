extends SceneTree
## Barangay rules without a scene: map, senses, every creature and its answer, economy, determinism.
var checks := 0
var failed := 0
var sim: TownSim
var k: Keeper
var got := {}
func ok(v: bool, what: String) -> void:
	checks += 1
	if not v: failed += 1; printerr("FAILED: ", what)
func _initialize() -> void:
	for f: Callable in [geometry, commands, doors_and_hides, store, fairness, kapre, white, tiktik, tikbalang, manananggal, stalking, aswang, neighbours, mercy, omens, economy, story, versus, partners, determinism]: f.call()
	print("%s unit_town: %d checks, %d failed" % ["PASS" if failed == 0 else "FAIL", checks, failed]); quit(1 if failed else 0)
func fresh(beings := {}, night := 0, extra := {}, players := [1]) -> void:
	var r := TownRun.begin("town", 5); r.night = night; var c := TownNights.for_run(r);
	c.omen = "off";
	for how: String in ["sold", "waited", "kapre", "white", "aswang", "found", "tikbalang", "manananggal"]: r.flags["taught_" + how] = true   # The first warnings are behind us.
	c.beings = beings; c.deliveries = 0; c.notes = []; c.merge(extra, true)
	sim = TownSim.new(r, players, c); sim.auto_guests_off = true; k = sim.keepers[1]; got = {}
	for f in sim.folk: f.plans.clear()
func play(seconds: float, c: Cmd = null, until := "") -> bool:
	for i in int(seconds / TownSim.TICK):
		sim.step({1: c.pack()} if c else {})
		for e in sim.events: got[e.k] = int(got.get(e.k, 0)) + 1
		sim.events.clear()
		if until != "" and got.has(until): return true
		if c: c.buttons &= ~Cmd.EDGES
	return until == ""
func press(bits: int, target := Cmd.NONE, slot := 0) -> void:
	var c := Cmd.new(); c.yaw = k.yaw; c.pitch = k.pitch; c.buttons = bits; c.target = target; c.slot = slot; play(TownSim.TICK, c)
func aim(p: Vector3) -> void:
	var d := (p - k.eye()).normalized(); k.yaw = fposmod(atan2(-d.x, -d.z), TAU); k.pitch = asin(d.y)
func use(key: String, slot := 0) -> void:
	var g: Dictionary = sim.map.targets[sim.map.by_key[key]]; aim(g.at); press(Cmd.USE, g.id, slot)
func hold(bits: int, move := Vector2.ZERO) -> Cmd:
	var c := Cmd.new(); c.yaw = k.yaw; c.pitch = k.pitch; c.buttons = bits; c.move = move; return c

func geometry() -> void:
	var m := TownMap.shared()
	ok(m.targets.size() < TownSim.FOLK_ID, "target ids fit")
	var goals := {}
	for g in m.targets: goals[g.kind + g.key] = Vector2(g.at.x, g.at.z)
	for p: String in TownMap.PLACES: goals[p] = TownMap.PLACES[p]
	for i in TownMap.LOOKALIKES.size(): goals["look%d" % i] = TownMap.LOOKALIKES[i]; ok(m.walkable(TownMap.LOOKALIKES[i]) and TownMap.confusing(TownMap.LOOKALIKES[i]), "lookalike %d stands on open confusing ground" % i)
	for i in TownMap.HIDES.size(): ok(m.slide(TownMap.HIDES[i].out, Vector2.ZERO, 0.22).distance_to(TownMap.HIDES[i].out) < 0.15, "hide %d exit is free" % i)
	for g: String in goals:
		var p := m.path(TownMap.WAKE, goals[g]); ok(not p.is_empty() and p[-1].distance_to(goals[g]) < 2.0, "reach %s from the store" % g)
	ok(not m.sight(Vector2(0, 2), Vector2(-6, 2)) and m.sight(Vector2(0, 2), Vector2(0, -5)) and not m.sight(Vector2(0, 2), Vector2(0, -5), [TownMap.SHUT_WINDOW]), "walls and shutter block sight, the open window does not")
	var p := Vector2(0, 2); var rng := RandomNumberGenerator.new(); rng.seed = 3; var clean := true
	for i in 6000: 
		p = m.slide(p, Vector2.from_angle(rng.randf() * TAU) * 0.145 + Vector2(sin(i * 0.004), cos(i * 0.003)) * 0.1, 0.24)
		for w in m.walls: clean = clean and not w.has_point(p)
	ok(clean and TownMap.BOUNDS.has_point(p), "random walking never enters a wall")
func commands() -> void:
	var c := Cmd.new(); c.move = Vector2(1, -1); c.yaw = 4.2; c.pitch = -0.7; c.buttons = Cmd.RUN | Cmd.USE; c.slot = 3; c.target = 77; var d := Cmd.unpack(c.pack())
	ok(d.move.is_equal_approx(Vector2(1, -1).normalized()) and absf(d.yaw - 4.2) < 0.001 and absf(d.pitch + 0.7) < 0.001 and d.slot == 3 and d.target == 77 and d.has(Cmd.USE), "command survives packing")
	ok(Cmd.unpack(PackedByteArray([1, 2])) == null and Cmd.unpack(Cmd.repeat(c.pack())).buttons == Cmd.RUN, "garbage rejected, repeats drop presses")
	var rng := RandomNumberGenerator.new(); fresh({"kapre": 2, "aswang": 3})
	for i in 1500:
		var b := PackedByteArray(); for j in (8 if i % 7 else rng.randi_range(0, 12)): b.append(rng.randi_range(0, 255))
		sim.step({1: b, 9: b})
	ok(k.pos.is_finite() and k.pitch >= -1.5 and k.pitch <= 1.5 and k.bag.size() <= k.slots, "random bytes from a peer cannot break the night")
func omens() -> void:
	# The dead walk past. Watching in the dark is rewarded once, light is punished, and neither costs a candle.
	fresh({aswang = 3}, 3, {omen = "prusisyon"}); ok(sim.omen.state == "coming", "a procession is due"); sim.t = sim.omen.at; k.pos = Vector2(0, 1.2); aim(Vector3(0, 1.3, -4.6)); play(1.0); ok(sim.omen.passing() and got.has("prusisyon") and sim.quiet > 0.0, "it comes, and everything else hides")
	var before: float = sim.run.acc.score; var candles: int = sim.run.candles
	ok(play(90.0, hold(0), "note"), "watching from the window is rewarded"); ok("o_prusisyon" in sim.run.notes and sim.packs.size() == 1 and sim.run.acc.score > before and sim.run.candles == candles, "a paper, a gift, points"); play(20.0); ok(sim.omen.state == "done" and got.note == 1, "only once")
	fresh({}, 3, {omen = "prusisyon"}); sim.t = sim.omen.at; sim.grid = true; k.pos = Vector2(0, 1.2); aim(Vector3(0, 1.3, -4.6)); k.light = true; play(60.0, hold(0), "inagaw"); ok(got.has("napansin") and got.has("inagaw") and k.battery == 0.0 and not sim.grid, "a light on them is warned about, then taken"); play(60.0, hold(0)); ok(not got.has("note") and sim.run.candles == 3, "and earns nothing, but costs no candle")
	fresh({}, 3, {omen = "prusisyon"}); sim.t = sim.omen.at; k.pos = Vector2(0, -4.6); play(40.0, null, "inagaw"); ok(got.has("inagaw"), "standing in the road is rude too")
	fresh({}, 3, {omen = "prusisyon"}); sim.t = sim.omen.at; k.pos = Vector2(0, 3.0); aim(Vector3(0, 1.3, 6)); play(80.0); ok(sim.omen.state == "done" and not got.has("inagaw") and not got.has("note"), "ignoring it is safe")
	# The blue fire leads the patient.
	fresh({}, 3, {omen = "santelmo"}); sim.t = sim.omen.at; play(0.2); ok(sim.omen.state == "here", "a blue fire"); var cash := sim.earned; var far := 0.0
	for i in 1500:
		if sim.omen.state != "here": break
		k.pos = sim.omen.pos + Vector2(0, 3.0); aim(Vector3(k.pos.x, 1.5, k.pos.y + 5.0)); var p := sim.omen.pos; play(0.1); far += p.distance_to(sim.omen.pos)
	ok(got.has("note") and "o_santelmo" in sim.run.notes and sim.earned == cash + 40 and far > 10.0, "followed to the end (%.0f m)" % far); ok(sim.packs.size() == 1 and sim.map.walkable(sim.packs[0].pos), "it leaves something you can reach")
	fresh({}, 3, {omen = "santelmo"}); sim.t = sim.omen.at; sim.grid = true; play(0.2); k.pos = sim.omen.pos + Vector2(0, 4.0); if not sim.sight(k.pos, sim.omen.pos): k.pos = sim.omen.pos + Vector2(2.0, 0)
	aim(Vector3(sim.omen.pos.x, 1.1, sim.omen.pos.y)); k.light = true; play(0.5, hold(0)); ok(got.has("santelmo_flees") and not sim.grid and not got.has("note"), "a lamp frightens it, and the lane goes dark")
	fresh({}, 3, {omen = "santelmo"}); sim.t = sim.omen.at; play(90.0); ok(got.has("santelmo_out"), "nobody comes, it goes out")
	fresh({}, 0, {omen = ""}); ok(sim.omen.state == "none", "never on the first night")
	var n := {}; for s in 200:
		var r := TownRun.begin("town", s); r.night = 3; var q := TownSim.new(r, [1]); n[q.omen.kind] = int(n.get(q.omen.kind, 0)) + 1
		if q.omen.kind == "santelmo" and (sim.map.path(q.omen.pos, q.omen.goal).is_empty() or q.omen.pos.distance_to(q.omen.goal) < 10.0): ok(false, "seed %d: the fire has nowhere to go" % s)
	ok(n.get("", 0) > 40 and n.get("prusisyon", 0) > 30 and n.get("santelmo", 0) > 30, "some nights have one, some do not (%s)" % n)
func doors_and_hides() -> void:
	fresh(); k.pos = Vector2(1.9, 4.2); use("door:0"); ok(sim.open[0], "back door opens"); use("door:0"); ok(not sim.open[0], "and shuts"); k.give("tabla"); press(Cmd.APPLY); ok(sim.bars[0] == 3 and k.bag.is_empty(), "plank bars it")
	aim(Vector3(1.9, 1.5, 9)); play(1.5, hold(0, Vector2(0, -1))); ok(k.pos.y < 5.0, "a shut door stops you"); use("door:0"); ok(sim.bars[0] == 0 and k.count("tabla") == 1, "take the plank back"); use("door:0"); aim(Vector3(1.9, 1.5, 9)); play(1.0, hold(0, Vector2(0, -1))); ok(k.pos.y > 5.2, "open door lets you through")
	k.pos = Vector2(0, 1.2); use("hide:0"); ok(k.hide == 0 and not k.exposed(), "hide under the counter"); play(1.0, hold(0, Vector2(0, -1))); ok(k.hide == 0, "stays put"); press(Cmd.USE); ok(k.hide < 0 and k.pos.distance_to(TownMap.HIDES[0].out) < 0.1, "comes out")
	k.pos = Vector2(-6.4, 3.4); aim(Vector3(20, 1, 3)); var id: int = sim.map.by_key["fuse:"]; press(Cmd.USE, id); ok(not sim.grid, "cannot use what is far away"); k.pos = Vector2(4.3, 7.5); aim(Vector3(2.55, 0.5, 7.5)); press(Cmd.USE, sim.map.by_key["gen:"]); ok(sim.gen.pull < 0.0, "nor reach through a fence")
func order(person := "berto", tell := "", items := ["kape"], extra := {}) -> void:
	var v := Visit.new(); v.person = person; v.tell = tell; v.order.assign(items); v.index = sim.counter.index; sim.counter.index += 1
	for q: String in extra: v.set(q, extra[q])
	sim.counter.seat(v); sim.counter.guest.pos = Vector2(1.0, -3.0); sim.counter.guest.reroute(); got = {}; play(4.0, null, "speak")
func at_window() -> void: k.pos = Vector2(0, 1.2); aim(Vector3(0, 1.4, -0.3))
func shut() -> void: at_window(); play(0.6, hold(Cmd.REFUSE))
func store() -> void:
	fresh(); order(); ok(sim.counter.phase == TownCounter.Phase.WAITING, "customer arrives"); k.pos = Vector2(-1.9, 2.3); use("shelf:toyo" if false else "shelf:kape"); ok(k.held() == "kape" and sim.run.stock.kape == 3, "take from the shelf"); use("shelf:kape"); ok(k.bag.is_empty() and sim.run.stock.kape == 4, "put it back"); use("shelf:kape")
	at_window(); use("window:"); ok(got.has("coins") and sim.earned == Items.price(["kape"]) and sim.run.trust.berto == 1 and sim.run.acc.streak == 1, "sold, paid, trusted")
	order("nena", "", ["toyo"]); k.give("kape"); at_window(); use("window:"); ok(sim.run.log[-1].k == "wrong_item" and k.count("kape") == 1, "wrong item is refused, not lost"); shut(); ok(sim.run.trust.nena == -3 and sim.counter.want_shut, "turning a neighbour away costs trust"); play(2.5); at_window(); use("window:"); ok(not sim.counter.want_shut, "shutter back up")
	for t: String in ["hands", "dry", "leaf", "again"]:
		order("joy", t); ok(sim.counter.guest.fake and sim.folk_named("joy") != null, "the real Joy is still somewhere"); shut(); ok(sim.run.log[-1].k == "caught_out" and sim.run.candles == 3, "refused %s" % t); play(2.5); at_window(); use("window:")
	order("tess", "hands", ["kape"], {latent = true}); aim(Vector3(0, 1.4, 5)); play(1.2); ok(sim.counter.guest.third, "a latent hand grows when nobody looks")
	k.bag = [["kape", 1]]; at_window(); use("window:"); play(3.2); ok(sim.run.candles == 2 and k.bag.is_empty() and sim.tally.sold == 1, "selling to it costs a candle")
	fresh(); order("kap", "dry", ["kape"], {patience = 3.0}); play(6.5); ok(sim.run.candles == 2, "waiting too long on one does too"); fresh(); order("kap", "", ["kape"], {patience = 3.0}); play(4.0); ok(sim.run.candles == 3 and sim.run.log[-1].k == "walked_off", "a neighbour just leaves")
	fresh(); sim.run.gear.piyus = 1; k.pos = Vector2(2.0, 4.3); use("gear:piyus"); k.pos = TownMap.FUSE + Vector2(1.4, 0); use("fuse:"); ok(sim.grid and sim.powered() and sim.is_lit(TownMap.LAMPS[1]), "fuse brings the lane back"); play(125.0); ok(not sim.grid, "for a while")
	fresh(); sim.run.upgrades = ["cctv"]; k.pos = Vector2(-2.0, 1.2); use("cctv:"); ok(k.watching < 0, "no power, no picture"); sim.grid = true; sim.grid_left = 50.0; use("cctv:"); ok(k.watching == 0, "monitor works"); press(Cmd.USE); ok(k.watching == 1, "next camera"); play(0.1, hold(0, Vector2(1, 0))); ok(k.watching < 0, "walking away leaves it")
func fairness() -> void:
	# Nothing may hurt a player without a cue at least 0.7 s earlier.
	var cues := {"kapre": ["kapre_stirs"], "white": ["weep"], "aswang": ["howl"], "found": ["howl", "sniff"], "manananggal": ["shriek"], "tikbalang": ["ligaw", "stomp", "wrong_turn"], "sold": ["speak"], "waited": ["speak"]}
	var seen := {}; var early := true
	for s in 14:
		var r := TownRun.begin("town", s * 3 + 2); r.night = 5; var g := TownSim.new(r); var b := TownBot.new(1, "novice", s); var last := {}
		while g.ending == "" and g.ticks < 13000:
			g.step({1: b.think(g)})
			for e in g.events:
				if e.k == "caught":
					var best := -99.0
					for c: String in cues[e.d.how]: best = maxf(best, last.get(c, -99.0))
					seen[e.d.how] = int(seen.get(e.d.how, 0)) + 1
					if g.t - best < 0.7 or best < 0.0: early = false; printerr("no warning before ", e.d, " at ", g.t, " cue ", best)
				elif not last.has(e.k) or e.k != "speak": last[e.k] = g.t
			g.events.clear()
	ok(early, "every catch was announced"); print("INFO catches seen: %s" % seen)
func being() -> Being: return sim.beings[0]
func kapre() -> void:
	fresh({"kapre": 3}); var b := being() as KapreBeing; k.pos = b.pos + Vector2(4.5, 0); ok(play(3.0, null, "kapre_stirs"), "he stirs"); press(Cmd.CALM); ok(k.polite > 0.0, "tabi-tabi po"); play(8.0); ok(sim.run.candles == 3 and b.anger == 0.0, "and lets you pass")
	k.polite = 0.0; play(11.0); ok(sim.run.candles == 2, "trespass costs"); k.pos = b.pos + Vector2(0, TownMap.TREE_R[b.tree] + 1.2); k.safe = 0.0; k.give("tabako"); use("tree:%d" % b.tree); ok(b.friend and k.bag.is_empty(), "tobacco makes a friend"); k.polite = 0.0; play(8.0); ok(sim.run.candles == 2, "friends may stay")
func white() -> void:
	fresh({"white": 3}); var b := being() as WhiteLadyBeing; k.pos = Vector2(0, -5); b.timer = 0.0; play(0.1); ok(b.state == "drift" and got.has("weep"), "she comes weeping"); b.pos = k.pos + Vector2(0, -6); aim(Vector3(b.pos.x, 1.3, b.pos.y)); play(0.4); ok(b.state == "held", "a look in the dark holds her"); ok(b.view(sim, k)[7] == 1, "and she can be seen"); press(Cmd.LIGHT); ok(b.view(sim, k)[7] == 0, "light hides her"); play(1.0); ok(b.state == "drift", "and frees her")
	press(Cmd.LIGHT); play(3.0); ok(b.state == "rest" and sim.run.candles == 3, "looked at long enough, she leaves"); b.timer = 0.0; play(0.1); b.pos = k.pos + Vector2(0, 2.2); aim(Vector3(0, 1, -20)); play(6.0); ok(sim.run.candles == 2, "ignored, she arrives")
	b.set_state("rest", 0.0); sim.calm = 0.0; k.pos = Vector2(0, -5); k.safe = 0.0; play(0.1); k.safe = 0.0; k.give("kandila"); b.pos = k.pos + Vector2(0, 3); aim(Vector3(b.pos.x, 1, b.pos.y)); press(Cmd.APPLY); play(0.3); ok(b.state == "rest" and sim.run.flags.get("rosa_candles", 0) == 1, "a candle sends her off in peace")
func tiktik() -> void:
	fresh({"tiktik": 3, "aswang": 2}); var b := being() as TiktikBeing; sim.beings[1].timer = 999.0; k.pos = Vector2(-9.0, -5.0); b.timer = 0.0; play(0.1); ok(b.state == "seek", "it seeks the roofless"); play(11.5); ok(b.state == "over" and sim.run.candles == 3, "and never strikes"); aim(Vector3(b.pos.x, b.h, b.pos.y)); k.light = true
	var c := hold(0); for i in 60: aim(Vector3(b.pos.x, b.h, b.pos.y)); c = hold(0); play(TownSim.TICK, c)
	ok(b.state == "rest", "light burns it off"); k.light = false; b.timer = 0.0; play(0.1); play(22.0, null, "tiktik_calls"); ok(got.has("tiktik_calls") and sim.beings[1].state in ["prowl", "howl", "chase"], "left alone it calls the aswang")
	b.timer = 0.0; k.pos = TownMap.WAKE; play(3.0); ok(b.state == "rest", "a roof keeps it away")
func tikbalang() -> void:
	fresh({"tikbalang": 3}); var b := being() as TikbalangBeing; k.pos = Vector2(-19, -12); b.timer = 0.0; play(0.2); ok(b.state == "lead", "it takes the alley"); aim(Vector3(-19, 1.5, 0)); var was := k.jump; for i in 9: play(1.0, hold(0, Vector2(0, -1))); if k.jump > was: break
	ok(k.jump > was and sim.map.walkable(k.pos), "a wrong turn lands on open ground"); play(2.6, hold(Cmd.CALM)); ok(k.shirt > 0.0 and b.state == "rest", "shirt inside out breaks it")
	k.shirt = 0.0; k.pos = Vector2(-19, -12); b.timer = 0.0; play(0.2); k.lost_from = k.pos + Vector2(4, 0); play(0.2, hold(Cmd.RUN, Vector2(0, -1))); ok(b.state == "stomp", "running starts the race"); play(5.0); ok(sim.run.candles == 3 and b.state == "rest", "standing still ends it")
	k.pos = Vector2(-30, -4 + 0.5); k.pos = Vector2(-26, 8.6); b.timer = 0.0; play(0.2); k.lost_from = k.pos + Vector2(4, 0); aim(Vector3(30, 1.5, 8.6)); play(7.0, hold(Cmd.RUN, Vector2(0, -1))); play(3.0); ok(sim.run.candles == 2, "running from it does not")
func manananggal() -> void:
	fresh({"manananggal": 3}); var b := being() as ManananggalBeing; b.timer = 0.0; play(0.1); ok(b.legs >= 0 and got.has("sever"), "she splits"); k.pos = Vector2(-9, -5); b.timer = 0.0; play(0.1); ok(b.state == "circle", "she circles the roofless"); ok(play(9.0, null, "shriek"), "and warns"); play(1.0); k.pos = Vector2(-9, 9.5); k.vel = Vector2.ZERO; play(2.0); ok(sim.run.candles == 3 and b.state == "low", "moving off the mark saves you")
	k.pos = b.pos + Vector2(0, 1.8); k.give("pagi", 3); aim(Vector3(b.pos.x, 0.9, b.pos.y)); press(Cmd.APPLY); ok(b.state == "rest" and k.bag[0][1] == 2, "the whip reaches her when low, and wears"); k.pos = Vector2(-9, -5); b.timer = 0.0; play(16.0); ok(sim.run.candles == 2, "standing on the mark does not")
	k.bag = [["asin", 1]]; k.safe = 0.0; k.pos = TownMap.LEGS[b.legs] + Vector2(0, 1.2); k.pos = sim.map.slide(k.pos, Vector2.ZERO, 0.24); use("legs:%d" % b.legs); ok(b.gone and got.has("legs_salted"), "salt on the lower half ends her night")
	fresh({"manananggal": 4}); b = being(); b.timer = 0.0; play(0.1); k.pos = TownMap.WAKE; b.timer = 0.0; play(60.0, null, "folk_taken"); ok(got.has("roof_scratch") and got.has("folk_taken") and sim.run.lost.size() == 1, "sheltered, she takes a neighbour instead")
func stalking() -> void:
	# It gains ground only behind your back, and a lamp turned on it ends the ambush.
	fresh({"aswang": 3}, 2, {folk_prey = false}); var b := being() as AswangBeing; k.pos = Vector2(-9, -5); b.pos = Vector2(2, -5); b.set_state("stalk", 30.0); b.prey = k.id; b.hunting = true
	aim(Vector3(2, 0.9, -5)); play(1.0); var d := b.pos.distance_to(k.pos); ok(d > 10.8 and b.state == "stalk", "a stalker watched stands still (%.1f)" % d)
	aim(Vector3(-20, 0.9, -5)); play(1.2); ok(b.pos.distance_to(k.pos) < d - 2.0, "and comes on when you turn away")
	k.light = true; k.battery = 1.0; aim(Vector3(b.pos.x, 0.9, b.pos.y)); ok(play(2.0, null, "stalk_broken") and b.state == "flee", "light sends it off")
	b.set_state("stalk", 30.0); b.prey = k.id; b.hunting = true; b.pos = Vector2(-2, -5); k.light = false; aim(Vector3(-20, 0.9, -5)); ok(play(4.0, null, "howl") and b.state == "howl", "ignored, it howls before it runs")
func aswang() -> void:
	fresh({"aswang": 3}, 2, {folk_prey = false}); var b := being() as AswangBeing; k.pos = Vector2(-9, -5); b.pos = Vector2(-2, -5); b.set_state("prowl", 30.0); b.yaw = PI * 0.5; b.last_seen = k.pos; ok(play(4.0, null, "howl"), "it howls first"); play(6.0); ok(sim.run.candles == 2, "and catches who stands there")
	k.safe = 0.0; k.pos = Vector2(-9, -5); sim.calm = 0.0; b.pos = Vector2(-5, -5); b._howl(sim, k, 0.1); play(0.3); ok(b.state == "chase", "chase"); k.give("asin"); aim(Vector3(b.pos.x, 0.8, b.pos.y)); press(Cmd.APPLY); ok(b.stun > 0.0 and k.bag.is_empty(), "salt drops it"); play(3.6); ok(b.state == "flee", "and it runs")
	b.pos = Vector2(-7.5, -5); b._howl(sim, k, 0.1); play(0.2); k.give("pagi", 3); aim(Vector3(b.pos.x, 0.8, b.pos.y)); press(Cmd.APPLY); ok(b.state == "flee" and sim.run.log[-1].k == "banished", "the whip banishes it"); k.bag.clear()
	k.pos = TownMap.WAKE; sim.open[0] = false; sim.bars[0] = 3; sim.counter.want_shut = true; sim.counter.bar = 3; sim.refresh_doors(); b.pos = Vector2(5, 7); b._howl(sim, k, 0.1); play(9.0); ok(sim.run.candles == 2 and (got.has("pound")), "a barred store holds"); ok(b.pos.distance_to(k.pos) > 2.0, "it is still outside")
	k.pos = Vector2(-6.4, 3.4); sim.calm = 0.0; b.pos = Vector2(-6.4, -7.5); b._howl(sim, k, 0.1); play(0.3); k.hide = 2; k.pos = TownMap.HIDES[2].at; play(7.0, null, "caught"); ok(got.has("caught"), "it saw you climb in"); play(3.0)
	var w := {"plain": 0, "worn": 0}
	for mode: String in w:
		for s in 40:
			fresh({"aswang": 3}, 2, {folk_prey = false}); sim.rng.seed = s; b = being(); if mode == "worn": sim.run.habits.hides["1"] = 6.0
			b.last_seen = Vector2(1.4, 7.0); k.pos = TownMap.WAKE; sim.open[0] = true; sim.refresh_doors(); b._to_search(sim)
			if 1 in b.checks: w[mode] += 1
	ok(w.worn > w.plain, "it checks the places you overuse: %s" % w)
	fresh({"aswang": 4}, 2); b = being(); k.pos = Vector2(0, -5); ok(b._lure(sim), "it can wear a neighbour in the lane"); var v := b.view(sim, k); ok(v[-1] in ["dry", "hands"], "with a flaw to notice"); k.pos = b.pos + Vector2(0, 1.5); play(0.2); ok(b.state == "howl", "too close springs it")
func neighbours() -> void:
	fresh({}, 0); var f := sim.folk_named("kap"); f.plans = [[0.0, "lane_w", 3.0]]; play(12.0); ok(f.pos.distance_to(TownMap.PLACES.lane_w) < 3.0 or f.state in ["staying", "back", "going"], "neighbours keep their routines"); play(75.0); ok(f.at_home(), "and go home")
	sim.delivery = {who = "ising", home = 3, item = "kandila", left = 50.0}; k.give("kandila"); k.pos = Vector2(21, -1.0); var money := sim.earned; use("home:3"); ok(sim.earned > money and sim.run.trust.ising == 2 and sim.delivery.is_empty(), "delivery pays and is remembered"); ok(k.count("kandila") == 1, "a trusted friend gives something back")
	for id: String in ["berto", "nena", "joy", "kap", "tess"]: sim.take_folk(id, "test")
	ok(sim.ending == "alone" and sim.run.lost.size() == 5, "five lost ends it")
## In the campaign a new danger teaches once before it costs.
func mercy() -> void:
	fresh(); sim.run.flags.clear(); sim.hurt(k, "white"); play(3.2); ok(sim.run.candles == 3 and sim.run.log[-1].get("mercy", false), "the first catch only warns"); k.safe = 0.0; sim.hurt(k, "white"); play(3.2); ok(sim.run.candles == 2, "the second costs a candle"); k.safe = 0.0; sim.hurt(k, "kapre"); play(3.2); ok(sim.run.candles == 2, "each danger warns once")
	var kept := TownRun.from_dict(JSON.parse_string(JSON.stringify(sim.run.to_dict()))); ok(kept.flags.has("taught_white"), "and the lesson is saved")
	fresh(); sim.run.flags.clear(); sim.run.mods = ["isang_kandila"]; sim.run.candles = 1; sim.hurt(k, "white"); play(3.2); ok(sim.ending == "white", "one candle means one candle")
	fresh(); sim.run.mods = ["may_gabay"]; for i in 4: k.safe = 0.0; sim.hurt(k, "aswang"); play(3.2)
	ok(sim.run.candles == 1, "with a guide every other catch only warns: %d" % sim.run.candles)
	fresh(); sim.run.candles = 1; sim.earned = 999; sim.t = sim.config.length; sim.mistakes = 1; play(0.1); ok(sim.ending == "dawn" and sim.run.candles == 2, "dawn relights one"); fresh(); sim.run.candles = 1; sim.earned = 999; sim.t = sim.config.length; play(0.1); ok(sim.run.candles == 3, "a clean night relights two")
func economy() -> void:
	var r := TownRun.begin("town", 1); r.pesos = 200; r.stock.kape = 0; var p := r.price("kape"); ok(p > 0 and r.buy("kape") and r.stock.kape == 5 and r.pesos == 200 - p, "restock"); ok(r.buy("lente") and not r.buy("lente"), "an upgrade is bought once"); ok(not r.buy("cctv"), "no credit"); r.pesos = 50; r.pay(80); ok(r.pesos == 0 and r.debt == 30, "what is short becomes debt"); r.pesos = 100; r.pay(0); ok(r.debt == 0 and r.pesos == 70, "and is paid first")
	r.night = 3; r.lost = ["kap"]; r.notes = ["belo"]; r.flags = {pahinga = true}; var q := TownRun.from_dict(JSON.parse_string(JSON.stringify(r.to_dict()))); ok(q.night == 3 and q.pesos == 70 and q.lost == ["kap"] and q.has("lente") and q.stock.kape == 5 and q.flags.pahinga, "save round trip"); ok(TownRun.from_dict({"mode": "town", "night": 1}).candles == 3 and TownRun.from_dict({"mode": "town", "future": 1, "upgrades": ["nope"]}).upgrades.is_empty(), "old and unknown fields are tolerated")
func story() -> void:
	var r := TownRun.begin("town", 9); var want := 0
	for n in 6:
		r.night = n; var notes := TownStory.notes_for(r); want += notes.size(); ok(notes.size() >= 2 and notes.size() <= 5, "night %d has finds" % n); r.notes.append_array(notes)
	ok(TownStory.count(r, TownStory.RELICS) == 3 and TownStory.count(r, TownStory.PROOFS) == 5, "everything can be found"); r = TownRun.begin("town", 9); r.night = 2; ok("larawan" in TownStory.notes_for(r), "missed things turn up again")
	fresh({"white": 2}, 5); sim.config.finale = true; sim.run.notes = TownStory.NOTES.keys(); k.pos = TownMap.ALTAR + Vector2(0, 1.7); use("altar:"); ok(not sim.run.flags.has("pahinga"), "needs a candle"); k.give("kandila"); use("altar:"); ok(sim.run.flags.get("pahinga", false), "Rosa rests")
	k.pos = TownMap.DESK + Vector2(0, 1.6); use("desk:"); ok(sim.run.flags.get("katotohanan", false), "the truth is told"); k.pos = TownMap.WELL + Vector2(-1.5, 0); k.give("asin"); use("well:"); ok(sim.run.flags.get("putol", false) and TownStory.ending(sim.run) == "liwayway", "all three acts give the true dawn")
	var ends := {}
	for m in 8: r = TownRun.begin("town", 1); r.flags = {pahinga = bool(m & 1), katotohanan = bool(m & 2), putol = bool(m & 4)}; ends[TownStory.ending(r)] = 1
	ok(ends.size() == 6 and ends.keys().all(func(e: String) -> bool: return TownStory.ENDINGS.has(e)), "distinct endings: %s" % str(ends.keys()))
func versus() -> void:
	var r := TownRun.begin("versus", 3); sim = TownSim.new(r, [1]); sim.auto_guests_off = true; k = sim.keepers[1]; var h := AswangPlayer.new(); sim.hunter = h; h.pos = Vector2(4, -5); var c := Cmd.new(); c.buttons = Cmd.FORM; c.slot = 1; sim.step({2: c.pack()}); ok(h.form == "tao" and h.body and h.tell != "" and h.lakas < 60.0, "a disguise costs strength and carries a flaw")
	h.pos = Vector2(0, -1.3); c = Cmd.new(); c.buttons = Cmd.USE; c.target = 1; sim.step({2: c.pack()}); ok(sim.counter.phase == TownCounter.Phase.WAITING and sim.counter.guest == h.body, "it orders at the window"); at_window(); for i in 20: sim.step({1: hold(Cmd.REFUSE).pack()})
	ok(h.stun > 0.0 and h.form == "anino" and sim.run.candles == 3, "refused, it is hurt"); h.stun = 0.0; h.lakas = 5.0; c = Cmd.new(); c.buttons = Cmd.FORM; c.slot = 2; sim.step({2: c.pack()}); ok(h.form == "anino", "no strength, no shape"); h.lakas = 100.0; sim.step({2: c.pack()}); ok(h.form == "aso", "dog")
	k.pos = Vector2(8, -5); h.pos = Vector2(6, -5); h.yaw = -PI * 0.5; c = Cmd.new(); c.yaw = -PI * 0.5; c.buttons = Cmd.USE; sim.step({2: c.pack()}); ok(h.wind > 0.0, "a pounce winds up"); c.buttons = 0; k.pos = Vector2(8, -2.5); for i in 40: sim.step({2: c.pack()})
	ok(k.down <= 0.0, "and can be sidestepped"); h.cool.pounce = 0.0; h.lakas = 90.0; k.pos = h.pos + Vector2(1.6, 0); c.buttons = Cmd.USE; sim.step({2: c.pack()}); c.buttons = 0; for i in 40: sim.step({2: c.pack()})
	ok(k.down > 0.0, "standing still cannot"); for i in 100: sim.step({})
	ok(sim.run.candles == 2 and h.form == "anino", "one candle, and it starts again far away"); h.cool.pounce = 0.0; h.lakas = 10.0; h.form = "aso"; h.pos = k.pos + Vector2(1.2, 0); k.safe = 0.0; c.buttons = Cmd.USE; sim.step({2: c.pack()}); ok(h.wind < 0.0, "exhausted, it cannot attack")
	# A missed pounce must not look like one still winding up, or the guest's own screen freezes.
	r = TownRun.begin("versus", 4); sim = TownSim.new(r, [1]); sim.auto_guests_off = true; h = AswangPlayer.new(); sim.hunter = h; h.form = "aso"; h.pos = Vector2(-20, -5); h.wind = 0.02; sim.step({}); ok(h.wind == -1.0 and Snapshot.make(sim, 2).me.wind < 0.0, "a landed pounce is over")
	h.kills = 2; h.lakas = 90.0; h.fed(sim); ok(h.lakas <= 25.0, "a fed aswang is slow")

func partners() -> void:
	fresh({}, 0, {}, [1, 2]); var m: Keeper = sim.keepers[2]; sim.hurt(m, "aswang"); ok(m.down > 5.0 and sim.run.candles == 3, "a partner has time"); k.pos = m.pos + Vector2(1.0, 0); aim(Vector3(m.pos.x, 0.6, m.pos.y)); press(Cmd.USE, TownSim.MATE_ID + 2); ok(m.down == 0.0 and sim.run.candles == 3, "and can pull them up"); m.safe = 0.0; sim.hurt(m, "aswang"); play(11.5); ok(sim.run.candles == 2 and m.active(), "or not"); k.safe = 0.0; m.safe = 0.0; sim.hurt(k, "white"); sim.hurt(m, "white"); play(3.2); ok(sim.run.candles == 0 and sim.ending != "", "both down is quick")
	fresh({}, 0, {}, [1, 2]); m = sim.keepers[2]; m.bag = [["asin", 1]]; sim.hurt(m, "aswang"); play(12.0); ok(sim.packs.size() == 1, "what you carried stays there"); k.pos = sim.packs[0].pos + Vector2(0.6, 0); aim(Vector3(sim.packs[0].pos.x, 0.15, sim.packs[0].pos.y)); press(Cmd.USE, TownSim.PACK_ID); ok(k.count("asin") == 1 and sim.packs.is_empty(), "and can be recovered")
func determinism() -> void:
	var tape: Array = []; var ends: Array = []
	for pass_n in 2:
		var g := TownSim.new(_state()); var b := TownBot.new(1, "average", 4); var i := 0
		while g.ending == "" and g.ticks < 9000:
			var c: PackedByteArray = b.think(g) if pass_n == 0 else tape[i]
			if pass_n == 0: tape.append(c)
			g.step({1: c}); i += 1; g.events.clear()
		ends.append([g.digest(), g.run.score(), g.ending, g.ticks])
	ok(ends[0] == ends[1], "the same input replays to the same night: %s" % str(ends))
	var other := TownSim.new(_state()); 
	for i in tape.size(): other.step({1: tape[i] if i < 200 or i > 700 else PackedByteArray([1, 0, 0, 0, 0, 0, 3, 255])}); if i == 720: break
	var mid := TownSim.new(_state()); for i in 721: mid.step({1: tape[i]})
	ok(other.digest() != mid.digest(), "changed commands show")
func _state() -> TownRun: var r := TownRun.begin("town", 77); r.night = 5; return r
