extends "res://tests/bot.gd"
## The barangay by keyboard alone: real key events, the aim picker and the prompts. Other town tests send commands directly.
var main: Node
var tn: TownNight
var sim: TownSim
var k: Keeper

func open(gear := {}) -> void:
	if tn: tn.free()
	var r := TownRun.begin("town", 5)
	r.gear = gear
	r.upgrades = ["cctv"]
	var s := LocalSession.new(r)
	var c := TownNights.for_run(r)
	c.beings = {}; c.deliveries = 0; c.notes = []
	s.sim = TownSim.new(r, [1], c)
	s.sim.auto_guests_off = true
	for f in s.sim.folk: f.plans.clear()
	s.now = Snapshot.make(s.sim, 1); s.before = s.now
	sim = s.sim; k = sim.keepers[1]
	tn = TownNight.new(s, r, c)
	add_child(tn)
	await frames(8)
func at(p: Vector2, look: Vector3) -> void:
	k.pos = p; k.vel = Vector2.ZERO; k.jump += 1
	await frames(4); tn.eye.look_toward(look); await frames(3)
func thing(key: String) -> Vector3: return sim.map.targets[sim.map.by_key[key]].at
func says(bit: String, what: String) -> void: ok(bit in tn.prompt(), "%s (prompt was '%s')" % [what, tn.prompt()])
func press_use() -> void: await tap("use"); await frames(4)
func stroll(to: Vector2, limit := 8.0) -> bool:
	hold("forward")
	var good := await until(func() -> bool:
		var d := to - k.pos
		tn.eye._yaw = atan2(-d.x, -d.y)
		return d.length() < 0.2, limit)
	release("forward"); await frames(12)
	return good
func order(items: Array) -> void:
	var v := Visit.new(); v.person = "berto"; v.order.assign(items); v.index = sim.counter.index; sim.counter.index += 1
	sim.counter.seat(v); sim.counter.guest.pos = Vector2(1, -3); sim.counter.guest.reroute()
	await until(func() -> bool: return sim.counter.phase == TownCounter.Phase.WAITING, 8.0); await frames(4)

func run() -> void:
	await open({"tabla": 2, "piyus": 1})
	await counter()
	await bag()
	await doors()
	await power()
	await outside()
	tn.free(); tn = null
	await pausing()

func counter() -> void:
	await order(["kape"])
	ok(await stroll(Vector2(-1.75, 2.3)), "W walks to the shelf")
	tn.eye.look_toward(thing("shelf:gatas")); await frames(3); says("Kunin ang", "shelf offers the item"); await press_use()
	ok(k.held() == "gatas", "E takes the one looked at (%s)" % k.held())
	ok(await stroll(Vector2(0, 1.2)), "and back to the counter"); tn.eye.look_toward(thing("window:")); await frames(3); await press_use()
	ok(sim.earned == 0 and k.held() == "gatas", "the wrong item is not sold or lost")
	await stroll(Vector2(-1.75, 2.3)); tn.eye.look_toward(thing("shelf:gatas")); await frames(3); says("Ibalik", "shelf offers to take it back"); await press_use(); ok(k.bag.is_empty(), "returned")
	await at(Vector2(-1.75, 2.3), thing("shelf:kape")); await press_use(); ok(k.held() == "kape", "coffee in hand")
	await at(Vector2(0, 1.2), Vector3(0, 1.4, 6)); await press_use(); ok(sim.earned == 0, "facing away sells nothing")
	await at(Vector2(0, 1.2), thing("window:")); says("Iabot", "window offers the sale"); await press_use(); ok(sim.earned == Items.price(["kape"]), "sold once"); await press_use(); await press_use(); ok(sim.earned == Items.price(["kape"]), "extra presses pay nothing")
	await until(func() -> bool: return sim.counter.phase == TownCounter.Phase.QUIET, 9.0); await order(["kape"])
	hold("refuse"); await wait(0.15); release("refuse"); await frames(4); ok(not sim.counter.want_shut, "a brush of Q does not refuse")
	await refuse(); ok(sim.counter.want_shut, "holding Q shuts the window"); await wait(3.0); says("Buksan ang bintana", "shutter can be raised"); await press_use(); ok(not sim.counter.want_shut, "raised")

func bag() -> void:
	k.bag.clear(); k.give("asin"); k.give("kape"); await frames(4)
	await at(Vector2(0, 2.4), Vector3(0, 0.6, 5))
	await tap("slot2"); await frames(4); ok(k.held() == "kape", "2 picks the second slot")
	await tap("slot1"); await frames(4); ok(k.held() == "asin", "1 picks the first")
	await tap("slot2"); await tap("drop"); await frames(4); ok(k.count("kape") == 0 and sim.packs.size() == 1, "G puts it down")
	tn.eye.look_toward(Vector3(sim.packs[0].pos.x, 0.15, sim.packs[0].pos.y)); await frames(3); says("Kunin ang mga gamit", "dropped things can be seen"); await press_use(); ok(k.count("kape") == 1 and sim.packs.is_empty(), "and picked up")
	await tap("light"); await frames(4); ok(k.light and tn.eye.beam.visible, "F lights the torch"); await tap("light"); await frames(4); ok(not k.light, "and puts it out")
	k.bag.clear(); await tap("slot1")

func doors() -> void:
	await at(Vector2(1.9, 4.0), thing("door:0")); says("Buksan ang", "back door can be opened"); await press_use(); ok(sim.open[0], "opened"); says("Isara ang", "and shut"); await press_use(); ok(not sim.open[0], "shut")
	k.give("tabla"); await frames(4); await tap("spend"); await frames(4); ok(sim.bars[0] > 0, "R bars it"); says("Tanggalin", "plank can come off"); await press_use(); ok(sim.bars[0] == 0, "off"); await press_use()
	ok(sim.open[0], "open again"); ok(await stroll(Vector2(1.9, 6.6)), "through the door on foot"); k.bag.clear()
	await at(TownMap.HIDES[0].out, thing("hide:0")); says("Magtago", "can hide"); await press_use(); ok(k.hide == 0, "hidden"); says("Lumabas", "told how to leave")
	hold("forward"); await wait(0.5); release("forward"); ok(k.hide == 0, "W does not leave"); await press_use(); ok(k.hide < 0, "E leaves")

func power() -> void:
	sim.grid = false; await frames(4)
	await at(Vector2(1.7, 7.2), thing("gen:"))
	if sim.gen.allowed:
		says("generator", "generator can be started")
		await press_use(); says("Hilahin", "then pulled"); await until(func() -> bool: return sim.gen.pull > 0.0 and sim.gen.pull < 0.2, 3.0); await press_use(); ok(not sim.gen.running, "a weak pull does nothing")
		for i in 5:
			if sim.gen.running: break
			await press_use(); await until(func() -> bool: return sim.gen.pull > 0.66 and sim.gen.pull < 0.74, 4.0); await tap("use"); await frames(4)
		ok(sim.gen.running, "it runs")
	await at(TownMap.FUSE + Vector2(0, 1.2), thing("fuse:")); says("piyus", "fuse box asks for a fuse"); await press_use(); ok(not sim.grid, "needs one")
	k.give("piyus"); await frames(4); says("Ikabit", "now it fits"); await press_use(); ok(sim.grid and k.count("piyus") == 0, "power is back")
	await at(Vector2(-1.7, 1.2), thing("cctv:")); says("CCTV", "monitor"); await press_use(); ok(k.watching == 0 and tn._cctv.current, "camera one"); await press_use(); ok(k.watching == 1, "E turns to the next"); hold("back"); await wait(0.2); release("back"); await frames(4); ok(k.watching < 0 and tn.eye.camera.current, "walking stops watching")

func outside() -> void:
	await at(Vector2(0, -5), Vector3(20, 1.6, -5)); var a := k.pos; hold("forward"); await wait(1.0); var walked := k.pos.distance_to(a)
	a = k.pos; hold("run"); await wait(1.0); ok(k.pos.distance_to(a) > walked * 1.25, "Shift runs"); release("run")
	a = k.pos; hold("crouch"); await wait(1.0); ok(k.pos.distance_to(a) < walked * 0.75 and tn.eye.crouching, "C creeps"); release("crouch"); release("forward")
	await frames(6); await tap("calm"); await frames(4); ok(k.polite > 0.0, "X says tabi-tabi po"); hold("calm"); await wait(3.5); release("calm"); ok(k.shirt > 0.0, "holding X turns the shirt")
	# Every fixed thing must be reachable by eye from somewhere a player can stand.
	sim.grid = false; k.bag.clear(); k.give("tabako")
	for i in TownMap.CAMS.size(): sim.cams_ok[i] = false
	for i in TownMap.SITES.size(): sim.sites[i] = TownStory.NOTES.keys()[0]
	await frames(4)
	var blind := []
	for g: Dictionary in sim.map.targets:
		if g.kind in ["legs", "tree", "gen", "fuel", "gear", "window"]: continue
		if not await seen(g): blind.append("%s:%s" % [g.kind, g.key])
	ok(blind.is_empty(), "everything can be aimed at (%s)" % ", ".join(PackedStringArray(blind)))

func seen(g: Dictionary) -> bool:
	var p: Vector3 = g.at
	for r: float in [0.95, 1.4, 1.8]:
		for i in 12:
			var q := Vector2(p.x, p.z) + Vector2.from_angle(i * TAU / 12.0) * r
			if q.distance_to(sim.map.slide(q, Vector2(0.001, 0), Keeper.RADIUS, sim.shut)) > 0.01: continue
			var eye := Vector3(q.x, 1.58, q.y)
			var best := Aim.pick(tn.session.now, eye, eye.direction_to(p), Snapshot.shut_rects(tn.session.now), func(x: Dictionary) -> String: return "?")
			if best.get("id", -1) == g.id: return true
	return false

## Pause and restart through the real menu flow.
func pausing() -> void:
	main = load("res://game/main.tscn").instantiate() if ResourceLoader.exists("res://game/main.tscn") else load("res://game/main.gd").new()
	add_child(main); await frames(2); main.town.begin("town", [], {}, 9); await frames(10)
	var s: LocalSession = main.town.night.session
	hold("forward"); await wait(0.4); await tap("pause"); await frames(2); var t := s.sim.t; var p: Vector2 = s.sim.keepers[1].pos
	await wait(1.0); ok(get_tree().paused and s.sim.t == t and s.sim.keepers[1].pos == p, "Esc mid-stride stops everything"); release("forward")
	await tap("pause"); await wait(0.5); ok(not get_tree().paused and s.sim.t > t, "Esc again resumes"); p = s.sim.keepers[1].pos; await wait(0.5); ok(p.distance_to(s.sim.keepers[1].pos) < 0.15, "and no key is stuck")
	s.sim.keepers[1].give("kape"); s.sim.earned = 50
	for i in 6: main.town.restart(); await frames(8 + i)
	s = main.town.night.session; ok(s.sim.earned == 0 and s.sim.keepers[1].bag.is_empty() and s.sim.t < 1.0, "a restart inherits nothing")
	await frames(3); var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)); var orphans := int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)); var mem := OS.get_static_memory_usage()
	for i in 12: main.town.restart(); await frames(8)
	await frames(3); var grew := (OS.get_static_memory_usage() - mem) / 1048576.0
	ok(absi(int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)) - nodes) < 12 and int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT)) <= orphans, "12 restarts leave no nodes behind (%d to %d, orphans %d to %d)" % [nodes, int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT)), orphans, int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))])
	ok(grew < 8.0, "nor memory"); info("12 restarts: %d nodes, %+.1f MB" % [nodes, grew])

	main.free()
