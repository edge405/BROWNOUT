extends SceneTree
## The rules of the watch without a scene: every blow can be answered, no answer beats everything, the lamp decides, and a night replays exactly.
var checks := 0
var failed := 0
var b: Battle
var f: Fighter
var said := {}

func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes:
		failed += 1
		printerr("FAILED: ", what)

func _initialize() -> void:
	for part: Callable in [warnings, dodging, guarding, hopping, weakness, breath, lamp, passive, building, forge, score, checkpoint, endless, second, fire, book, callings, slings, stalker, third, replay]:
		part.call()
		if b: b.close(); b = null
	Field.drop()
	print("%s unit_watch: %d checks, %d failed" % ["PASS" if failed == 0 else "FAIL", checks, failed])
	quit(1 if failed else 0)

## An empty street at night, with the store and one fighter.
func fresh(level := "tanod", seed_ := 7) -> void:
	if b: b.close()
	b = Battle.new(0, level, seed_)
	for x: Beast in b.beasts.duplicate(): b.remove(x)
	b.fall_dark()
	b.director.next = 1.0e9
	b.config = b.config.duplicate(true)
	b.config.boss_at = 1.0e9
	for n in b.nests: n.wards = []; n.keeper = ""
	f = b.fighters[1]
	f.pos = b.field.near(Vector2(0.0, -4.7))
	b.take_events()

func play(seconds: float, bits := 0, move := Vector2.ZERO, orders := []) -> void:
	for i in ceili(seconds / Battle.TICK):
		var c := Intent.new()
		c.yaw = f.yaw; c.pitch = f.pitch; c.bits = bits; c.move = move
		if i == 0: c.orders = orders
		b.step({1: c})
		for e in b.take_events(): said[e.k] = int(said.get(e.k, 0)) + 1

## A beast in front of the fighter, about to strike with this blow, at the range it would choose.
func threaten(kind: String, blow: String) -> Beast:
	fresh()
	var a: Dictionary = Bestiary.ALL[kind].attacks[blow]
	var from: float = minf(a.from, 6.0) * 0.8
	f.yaw = PI / 2.0                                   # along the lane, where there is room
	var x := b.spawn(kind, f.pos + f.facing() * from, "hunt", -1)
	x.prey = f
	x.turn_to(f.pos, 1.0e4)
	x.start(blow)
	return x

func warnings() -> void:
	# People need about a quarter of a second to see and act; a rushed second blow follows one already seen.
	for level: String in WatchNights.LEVELS:
		for kind: String in Bestiary.ALL:
			for n: String in Bestiary.ALL[kind].attacks:
				var a: Dictionary = Bestiary.ALL[kind].attacks[n]
				var warned: float = a.wind * WatchNights.LEVELS[level].wind
				if a.get("throws", "") == "hukay": warned += 0.95        # the circle on the ground, tested in second()
				var chained := false
				for o: Dictionary in Bestiary.ALL[kind].attacks.values():
					chained = chained or o.get("chain", "") == n
				ok(warned >= (0.29 if chained else 0.43), "%s %s warns for %.2f s on %s" % [kind, n, warned, level])
				ok(not a.red or warned >= 0.70, "%s %s is red and warns longer" % [kind, n])
				ok(a.rest >= 0.5 or a.has("chain"), "%s %s leaves an opening" % [kind, n])
	for w: String in Armory.MELEE:
		ok(Armory.MELEE[w].heavy.dmg > Armory.MELEE[w].light[0].dmg * 1.8, "%s: holding is worth it" % w)

func dodging() -> void:
	# One dodge pressed as the blow falls gets out of every one of them, on foot, with no charm.
	for kind: String in ["tiyanak", "aso", "tikbalang", "multo", "kapre", "balo"]:
		for n: String in Bestiary.ALL[kind].attacks:
			if Bestiary.ALL[kind].attacks[n].has("throws"): continue
			var clean := false
			for early: float in [0.02, 0.08, 0.14]:
				for way: Vector2 in [Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1)]:
					if clean: break
					var x := threaten(kind, n)
					var span := x.span
					play(maxf(0.0, span - early))
					play(0.05, Intent.DODGE, way)
					play(0.45, 0, way)
					x.attack = x.attack.duplicate(); x.attack.erase("chain")
					play(0.2, 0, way)
					clean = f.hp == Fighter.HP
			ok(clean, "%s %s can be dodged" % [kind, n])
	# Standing still is not an answer.
	threaten("aso", "kagat"); play(1.0)
	ok(f.hp < Fighter.HP, "a bite hurts whoever stands there")

func guarding() -> void:
	for kind: String in ["tiyanak", "aso", "tikbalang", "multo", "kapre", "balo"]:
		for n: String in Bestiary.ALL[kind].attacks:
			var a: Dictionary = Bestiary.ALL[kind].attacks[n]
			if a.has("throws") or n in ["dila", "sisid", "tili"]: continue
			var turned := false
			for early: float in [0.02, -0.05, -0.12, -0.2]:
				if turned: break
				var x := threaten(kind, n)
				play(x.span - early); play(0.35, Intent.GUARD)
				turned = f.tally.parries > 0
			ok(turned != bool(a.red), "%s %s %s" % [kind, n, "goes through a guard" if a.red else "can be turned aside"])
	threaten("kapre", "hampas"); f.weapon = "itak"
	play(0.3); play(1.2, Intent.GUARD)
	ok(f.tally.blocks == 1 and f.stamina < 75.0 and f.hp > 80.0, "an early guard blocks, and is paid for in breath (%d)" % f.stamina)
	# Flapping the guard is not parrying.
	threaten("aso", "kagat")
	for i in 12: play(0.05, Intent.GUARD); play(0.034)
	ok(f.tally.parries == 0, "a guard raised over and over turns nothing aside")

## Someone who only swings teaches them to step back; one parry makes them forget some of it.
func hopping() -> void:
	fresh(); b.memory.mash = 20.0
	var x := b.spawn("aso", f.pos + f.facing() * 2.0, "hunt", -1); x.prey = f; x.go("circle"); x.rest_left = 9.0
	play(0.05, Intent.HIT); play(0.12); ok(x.state in ["hop", "wind"], "it hops away from a swing it saw coming: " + x.state)
	var was: float = b.memory.mash; x.attack = Bestiary.ALL.aso.attacks.kagat; f.begin("guard"); f.guard_t = 0.0; f.receive(x, x.attack, -f.facing()); ok(b.memory.mash < was, "a parry settles them")

func weakness() -> void:
	for kind: String in Bestiary.ALL:
		if kind in ["larawan", "lunok"]: continue                      # any blow or light undoes it
		var weak: Dictionary = Bestiary.ALL[kind].weak
		var best := 0.0
		for w: String in weak: best = maxf(best, weak[w])
		ok(best >= 1.25, "%s has something to fear" % kind)
		ok(weak.get("talim", 1.0) <= 1.0, "%s does not fear the starting blade most" % kind)
	var kinds := {}
	for kind: String in ["tiyanak", "aso", "tikbalang", "multo", "kapre"]:
		var top := ""
		for w: String in Bestiary.ALL[kind].weak:
			if top == "" or Bestiary.ALL[kind].weak[w] > Bestiary.ALL[kind].weak[top]: top = w
		kinds[top] = true
	ok(kinds.size() >= 4, "no one weapon answers them all: %s" % [kinds.keys()])

func breath() -> void:
	fresh()
	for i in 60: play(0.05, Intent.HIT); play(0.05)
	ok(f.stamina < 45.0, "swinging without pause runs you out of breath (%d)" % f.stamina)
	play(4.0); ok(f.stamina == Fighter.STAMINA, "and it comes back")
	f.hp = 40.0; var had := f.flasks
	play(0.05, Intent.HEAL); play(0.3); f.receive(threaten_near(), Bestiary.ALL.aso.attacks.kagat, Vector2(1, 0)); play(1.2)
	ok(f.flasks == had and f.hp < 40.0, "a drink can be knocked out of your hand")

func threaten_near() -> Beast:
	var x := b.spawn("aso", f.pos + Vector2(1.2, 0), "hunt", -1); x.attack = Bestiary.ALL.aso.attacks.kagat; return x

func lamp() -> void:
	fresh(); var was := b.lamp
	var x := b.spawn("aso", b.field.near(Field.LAMP + Vector2(0.6, 0.4)), "siege", -1); f.pos = b.field.near(Vector2(0, -20)); x.go("travel")
	play(8.0); ok(b.lamp < was - 5.0, "something at the lamp puts it out bit by bit (%.0f)" % b.lamp)
	fresh(); was = b.lamp; f.hp = 1.0; f.receive(threaten_near(), Bestiary.ALL.aso.attacks.kagat, Vector2(1, 0)); play(0.1)
	ok(not f.alive() and b.lamp < was - Battle.RECALL_COST + 1.0, "falling costs light"); play(b.recall_time + 0.5); ok(f.alive() and f.pos.distance_to(Battle.HOME) < 1.0, "and you wake beside the lamp")
	# Ten at the lamp are no faster than four: there is always time to run home from the far corner.
	fresh()
	for i in 10: b.spawn("tikbalang", b.field.near(Field.LAMP + Vector2.from_angle(i) * 0.8), "siege", -1).go("feed")
	f.pos = b.field.near(Vector2(-29, 20)); var from := b.t
	while b.over == "" and b.t < from + 90.0: b.step({}); b.events.clear()
	ok(b.t - from > 28.0, "a crowd takes %.0f s to put the lamp out" % (b.t - from))
	fresh(); ok(b.recall_cost(f, 0) < b.recall_cost(f, 1) and b.recall_cost(f, 3) == b.recall_cost(f, 9), "each fall costs more, up to a point")
	fresh(); b.lamp = 0.2; play(6.0); ok(b.over == "dark", "no light, no morning")

## Nobody wins by waiting: not by standing still, not behind walls.
func passive() -> void:
	for walls in 2:
		if b: b.close()
		b = Battle.new(0, "madali", 3); f = b.fighters[1]
		if walls:
			f.stuff = {kahoy = 24, bakal = 24, asin = 24, gas = 24}
			for at: Vector2 in [Vector2(0, -2.2), Vector2(-3.8, 2), Vector2(3.8, 2), Vector2(0, 7.6)]:
				f.pos = b.field.near(at + Vector2(0, 0.9)); play(0.6, 0, Vector2.ZERO, [["build", "harang", at.x, at.y, 0.0]])
			f.pos = Battle.HOME
		while b.over == "" and b.t < 1300.0: b.step({}); b.events.clear()
		ok(b.over == "dark", "%s loses, after %d s" % ["hiding behind walls" if walls else "doing nothing", b.t])

func building() -> void:
	fresh(); f.stuff = {kahoy = 24, bakal = 24, asin = 24, gas = 24}
	var at := b.field.near(f.pos + Vector2(2.2, 0)); play(1.0, 0, Vector2.ZERO, [["build", "harang", at.x, at.y, 0.0]])
	ok(b.builds.size() == 1 and int(f.stuff.kahoy) == 24 - int(Armory.BUILDS.harang.cost.kahoy), "a barricade goes up and is paid for")
	ok(b.can_build(f, "harang", at, 0.0) != "", "not twice on one spot")
	f.stuff.kahoy = 0; ok(b.can_build(f, "harang", at + Vector2(3, 0), 0.0) != "", "nor for nothing")
	fresh(); f.stuff = {kahoy = 24, bakal = 24, asin = 24, gas = 24}
	at = b.field.near(f.pos + Vector2(2.0, 0)); play(1.0, 0, Vector2.ZERO, [["build", "suyak", at.x, at.y, 0.0]])
	var x := b.spawn("aso", at, "siege", -1); var was := x.hp; play(1.0)
	ok(x.hp < was or not x in b.beasts, "spikes hurt what walks on them")

func forge() -> void:
	fresh(); f.pos = b.field.near(Field.BENCH); f.stuff = {kahoy = 24, bakal = 24, asin = 24, gas = 24}
	ok(b.bench_state(f, "talas2") != "ready" and not "sibat" in f.owned, "the bench has an order to it")
	play(0.1, 0, Vector2.ZERO, [["bench", "sibat"]]); ok("sibat" in f.owned, "a spear is made")
	var left: int = f.stuff.kahoy; play(0.1, 0, Vector2.ZERO, [["bench", "sibat"]]); ok(int(f.stuff.kahoy) == left, "and paid for once")
	for s: String in Armory.SCHOOLS:
		var n := 0
		for c: Dictionary in Armory.CHARMS.values(): n += int(c.school == s)
		ok(n == 3, "%s has three charms" % s)

func score() -> void:
	fresh(); b.over = "dark"; b.tally.nests = 3; f.tally.kills = 900; f.tally.parries = 900; f.tally.slips = 900
	var lost := Reckoning.of(b)
	b.over = "won"; b.tally.nests = 0; f.tally.parries = 0; f.tally.slips = 0; f.tally.taken = 400.0; b.lamp = 5.0; b.t = 900.0; f.tally.falls = 1
	var won := Reckoning.of(b)
	ok(lost.score <= 3600, "farming cannot beat the cap (%d)" % lost.score); ok(lost.rank == "-" and won.rank != "-", "only a night that ends in morning is ranked")
	var plain: int = won.score; f.tally.kills = 5000; ok(Reckoning.of(b).score == plain, "kills are not paid")
	# Six at the lamp, nobody home: how long until it is out.
	for row: Array in [["madali", 42.0, 60.0], ["tanod", 28.0, 40.0], ["bangungot", 28.0, 40.0]]:
		var alone := Battle.new(0, row[0], 3); var eaten := 0.0; alone.lamp = 100.0
		while alone.lamp > 0.0 and eaten < 90.0: alone.dim(6.0, Beast.make("aso")); alone.step({1: Intent.new()}); eaten += Battle.TICK
		ok(eaten > row[1] and eaten < row[2], "%s leaves %d s to come back to the lamp" % [row[0], eaten]); alone.close()
	for level: String in WatchNights.LEVELS: ok(is_equal_approx(WatchNights.LEVELS[level].factor, {"madali": 0.7, "tanod": 1.0, "bangungot": 1.5}[level]), "harder pays more")

func checkpoint() -> void:
	fresh(); f.stuff.kahoy = 11; f.charms.assign(["ganti"]); f.owned.append("sibat"); b.lamp = 61.0; b.nests[0].dead = true
	var saved := b.remember(); saved = bytes_to_var(var_to_bytes(saved))
	var c := Battle.new(0, "tanod", 99); c.resume(saved); var g: Fighter = c.fighters[1]
	ok(g.stuff.kahoy == 11 and g.charms == ["ganti"] and "sibat" in g.owned and c.nests[0].dead and c.tally.nests == 1 and c.boss != null and c.tally.dusk == b.tally.dusk, "trying the widow again keeps what was earned")
	c.close()

func endless() -> void:
	if b: b.close()
	b = Battle.new(0, "tanod", 5, [1], WatchNights.ENDLESS); f = b.fighters[1]; b.fall_dark(); var last := ""; var fair := true; var far := true
	for i in 9:
		b.lamp = 100.0; f.pos = b.field.near(Vector2(0.0, -4.7)); f.hp = 100.0; b.beasts.clear()
		if b.boss: b.boss = null; b.phase = "night"; b.tally.bosses += 1
		var k := 0
		for j in 3:
			if not b.nests[j].dead: k = j
		last = b.nests[k].id; var broods: int = b.nests[k].broods; b.nests[k].broods = 2; b.gnaw(b.nests[k], 9000.0, f, "apoy"); fair = fair and b.nests[k].dead and broods == 0
		var limit := b.t + 40.0
		while b.nests[k].dead and b.t < limit: b.lamp = 100.0; f.hp = 100.0; b.step({}); b.events.clear()
		far = far and not b.nests[k].dead and b.nests[k].at.distance_to(f.pos) > 12.0 and b.nests[k].id != last and b.nests.map(func(n: Dictionary) -> String: return n.id).all(func(id: String) -> bool: return b.nests.filter(func(n: Dictionary) -> bool: return n.id == id).size() == 1)
	for s in Field.NESTS.slice(3):
		var room := 9.0
		for w: Rect2 in b.field.walls: room = minf(room, s.at.distance_to(s.at.clamp(w.position, w.end)))
		ok(room > 1.2 and s.at.length() > 18.0, "room to fight at %s (%.1f)" % [s.id, room])
	ok(b.tally.nests == 9 and fair, "nests can be broken without end"); ok(far, "each comes back elsewhere, away from the player"); ok(b.nests.any(func(n: Dictionary) -> bool: return n.most > 550.0), "and harder")
	b.boss = null; b.phase = "night"; b.tally.bosses = 0; b.call_boss(); var x := b.boss; ok(x != null and b.over == "", "she comes"); b.slain(x, f, "talim"); ok(b.over == "" and b.phase == "night" and b.boss == null and b.lamp > 90.0, "her fall is not the end"); b.step({}); b.call_boss(); ok(b.boss is Weaver and x is Widow, "somebody else comes next"); x = b.boss; b.slain(x, f, "talim"); b.step({}); b.call_boss(); ok(b.boss is Serpent and b.pots.size() > 3, "then what lives in the sky"); x = b.boss; b.slain(x, f, "talim"); ok(b.over == "" and not b.beasts.any(func(q: Beast) -> bool: return q.kind == "lunok"), "which leaves nothing behind"); b.step({}); b.call_boss(); ok(b.boss is Widow, "then she comes back")
	var early := b.press(); b.t += 600.0; ok(b.press() > early + 1.0, "the dark presses harder with time")
	b.close(); b = Battle.new(0, "madali", 6, [1], WatchNights.ENDLESS); f = b.fighters[1]
	while b.over == "" and b.t < 1500.0: f.hp = 100.0; b.step({}); b.events.clear()
	var r := b.result(); ok(b.over == "dark" and r.score == 0, "waiting ends in the dark and earns nothing (%d s)" % b.t)
	f.tally.parries = 5000; ok(b.result().score == 0, "parries alone earn nothing")

## The second night's master: every guard he has can be taken from him.
func boss2() -> Weaver:
	fresh(); b.config = WatchNights.NIGHTS[1].duplicate(true); b.config.boss_at = 1.0e9; b.call_boss(); f.pos = b.field.near(Vector2(0.0, -4.7)); b.boss.pos = f.pos + Vector2(0, -6); b.take_events(); return b.boss

func dolls_of(kind := "manika") -> Array:
	return b.beasts.filter(func(x: Beast) -> bool: return x.kind == kind and x.hp > 0.0)

func second() -> void:
	var w := boss2(); w.rest_left = 1.0e9
	ok(w is Weaver and dolls_of().size() == 3 and w.dolls == 3, "he comes with three dolls")
	for d: Beast in dolls_of():
		var room := b.field.path(f.pos, d.pos); ok(room.size() > 0 and d.pos.distance_to(w.pos) > 3.0, "a doll can be walked to")
	var kept := w.soften(100.0, "talim"); ok(kept < 30.0, "a doll takes most of a wound (%d of 100 left)" % kept)
	for d: Beast in dolls_of(): d.harm(9000.0, "talim", 0.0, f.pos, f)
	ok(w.dolls == 0 and w.state == "stun" and is_equal_approx(w.soften(100.0, "talim"), 100.0), "without dolls he is stunned and bare")
	w.rest_left = 1.0e9; w.go("circle"); w.turn_to(f.pos, 1.0e4); var whole := w.hp
	var light := w.harm(10.0, "talim", 10.0, f.pos, f); var heavy := w.harm(10.0, "talim", 60.0, f.pos, f); var behind := w.harm(10.0, "talim", 10.0, w.pos * 2.0 - f.pos, f); w.go("rest"); var after := w.harm(10.0, "talim", 10.0, f.pos, f)
	ok(light < heavy * 0.5 and is_equal_approx(behind, heavy) and is_equal_approx(after, heavy) and w.hp < whole, "his staff stops light blows from the front while he stands ready (%.0f, %.0f, %.0f, %.0f)" % [light, heavy, behind, after])
	# At his second stage he multiplies; light undoes the false ones, and so does a blow.
	w.hp = w.most * 0.55; w.go("circle"); w.rest_left = 0.0; var limit := b.t + 14.0
	while dolls_of("larawan").is_empty() and b.t < limit: f.hp = 100.0; b.lamp = 100.0; b.step({}); b.take_events()
	ok(w.stage == 2 and dolls_of("larawan").size() == 2 and w.lies == 2, "he has two false images")
	var images := dolls_of("larawan")
	if images.size() == 2:
		var hp := w.hp; images[0].harm(5.0, "talim", 0.0, f.pos, f); ok(w.lies == 1 and w.hp == hp, "a blow scatters an image and costs him nothing")
		for i in 60: images[1].lit = 0.2; images[1].step(Battle.TICK)
		ok(w.lies == 0 and dolls_of("larawan").is_empty(), "a steady light undoes the other")
	# In the third he goes for the lamp, and pain stops him.
	w.hp = w.most * 0.25; w.go("circle"); b.step({}); ok(w.stage == 3, "the swarm takes him"); w._to = b.field.near(Field.FRONT); w._then = "hinga"; w._land(); var had := b.lamp
	for i in 60: f.hp = 100.0; b.step({})
	ok(w.state == "hinga" and b.lamp < had - 1.0 and b.lamp > had - 4.0, "he drinks the lamp slowly (%.1f)" % (had - b.lamp))
	w.harm(Weaver.BREAK * 0.4, "talim", 0.0, f.pos, f); b.step({}); ok(w.state == "hinga", "a scratch does not stop him"); w.harm(Weaver.BREAK, "talim", 0.0, f.pos, f); b.step({}); ok(w.state == "stun", "real pain does")
	var worst := 0.0; var w2 := boss2(); w2._to = b.field.near(Field.FRONT); w2._then = "hinga"; w2._land(); had = b.lamp
	while w2.state == "hinga": f.hp = 100.0; b.step({})
	worst = had - b.lamp; ok(worst < 26.0, "left alone, one drink is not the end (%.1f)" % worst)
	w2.harm(1.0e6, "talim", 0.0, f.pos, f); for i in 10: w2.harm(1.0e6, "talim", 0.0, f.pos, f)
	ok(b.over == "won" and dolls_of().is_empty(), "killing him ends the night")
	# The ground says so before it opens, wherever one stands.
	for level: String in WatchNights.LEVELS:
		fresh(level); b.config = WatchNights.NIGHTS[1]; b.call_boss(); w = b.boss; w.pos = f.pos + Vector2(0, -5); w.stage = 3; w.rest_left = 1.0e9; w.go("circle"); w.attack = w.spec.attacks.hukay; b.pits.clear(); b._dig_at(w)
		ok(b.pits.size() == 3 and b.pits.all(func(q: Dictionary) -> bool: return q.long >= 0.9), "%s: the ground gives warning" % level)
	b.pits = b.pits.slice(0, 1); var hp2 := f.hp; f.pos = b.pits[0].at + Vector2(b.pits[0].r + 0.4, 0); w.go("still")
	for i in 120: w.go("still"); b.step({}); b.shots.clear()
	ok(b.pits.is_empty() and f.hp == hp2, "outside the circle it does nothing")

## Fire can be sent home, insects can be cut down, and a santelmo that goes out is dangerous to stand by.
func fire() -> void:
	for blow: String in ["parry", "none"]:
		var x := threaten("santelmo", "bola"); x.poise = 1.0e9; x.rest_left = 1.0e9; var hp := x.hp; var mine := f.hp; said.clear()
		for i in 400:
			var c := Intent.new(); c.yaw = f.yaw; c.pitch = f.pitch
			var due := b.shots.any(func(q: Dictionary) -> bool: return q.by == 0 and Vector2(q.at.x, q.at.z).distance_to(f.pos) < 1.9)
			if blow == "parry" and due: c.bits = Intent.GUARD
			b.step({1: c})
			for e in b.take_events(): said[e.k] = int(said.get(e.k, 0)) + 1
			if x.state == "rest" and b.shots.is_empty() and i > 80: break
		if blow == "parry": ok(said.has("returned") and x.hp < hp and f.hp == mine, "a ball turned aside flies home (%d to %d)" % [hp, x.hp])
		else: ok(f.hp < mine and x.hp == hp, "a ball ignored burns")
	var o := threaten("santelmo", "sabog"); f.pos = o.pos + Vector2(1.0, 0); o.harm(9000.0, "bato", 0.0, f.pos, f); ok(b.fires.size() == 1 and b.fires[0].at.distance_to(o.pos) < 0.5, "it spills when it goes out")
	var w := boss2(); w.prey = f; w.attack = w.spec.attacks.kulisap; w.face = atan2(f.pos.x - w.pos.x, f.pos.y - w.pos.y); b.shots.clear(); b.hurl(w); ok(b.shots.size() == 3 and Battle.SWARM < Fighter.RUN and Battle.SWARM > Fighter.WALK, "three swarms, slower than a run")
	f.yaw = atan2(-(w.pos - f.pos).x, -(w.pos - f.pos).y); w.rest_left = 1.0e9; said.clear(); var tap := false; var before := f.hp
	for i in 300:
		w.go("still"); var c := Intent.new(); c.yaw = f.yaw
		var near := b.shots.any(func(q: Dictionary) -> bool: return Vector2(q.at.x, q.at.z).distance_to(f.pos) < 3.2)
		tap = not tap; if near and tap: c.bits = Intent.HIT
		b.step({1: c}); for e in b.take_events(): said[e.k] = int(said.get(e.k, 0)) + 1
	ok(said.get("swat", 0) >= 1, "a blade clears insects from the air (%d of 3, %d hurt)" % [said.get("swat", 0), before - f.hp])
	# A battle in the middle of all that survives being written down.
	boss2(); w = b.boss; w.attack = w.spec.attacks.hukay; w.prey = f; b._dig_at(w); w.attack = w.spec.attacks.kulisap; b.hurl(w); var bytes := BattleState.capture(b); var c2 := Battle.new(1, "tanod", 3)
	ok(BattleState.restore(c2, bytes) and BattleState.mark(c2) == BattleState.mark(b) and c2.pits.size() == b.pits.size() and c2.pits[0].from == c2.boss and c2.boss is Weaver and (c2.boss as Weaver).dolls == 3, "the second night can be handed over")
	for i in 240: b.step({}); c2.step({})
	ok(BattleState.mark(c2) == BattleState.mark(b), "and goes on the same in both places"); c2.close()

func book() -> void:
	var file := "user://unit_watch_book.json"; DirAccess.remove_absolute(ProjectSettings.globalize_path(file))
	var k := WatchBook.new(file); ok(k.is_open(0) and not k.is_open(1) and k.night == 0, "the second night starts locked")
	k.file({won = false, night = 0, level = "madali", score = 900, rank = "-", t = 100.0, lamp = 0.0}); ok(not k.is_open(1), "losing opens nothing")
	k.file({won = true, night = 0, level = "madali", score = 5000, rank = "B", t = 300.0, lamp = 40.0}); ok(k.is_open(1) and k.night == 1 and not k.is_open(2) and not k.is_open(-1), "winning at any level opens the next")
	k.file({won = true, night = 1, level = "tanod", score = 7000, rank = "A", t = 350.0, lamp = 50.0}); k = WatchBook.new(file)
	ok(k.is_open(1) and k.is_open(2) and not k.is_open(3) and k.night == 2 and k.top(1, "tanod").score == 7000 and k.top(0, "tanod").is_empty() and k.top(0, "madali").score == 5000, "each night keeps its own record")
	var h := FileAccess.open(file, FileAccess.WRITE); h.store_string('{"night": 7, "won": ["una", 4]}'); h.close(); k = WatchBook.new(file); ok(k.night == 0 and k.is_open(1), "a strange file does no harm")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(file))

## The slingshot itself, not only the numbers: a hunter's shot does more, a fighter's less.
func slings() -> void:
	var did := {}
	for id: String in [""] + Armory.CALLINGS.keys():
		fresh(); b.t = 0.0; b.order(f, ["calling", id]); f.pos = Vector2(-6.0, -4.6); f.yaw = PI / 2.0; f.pitch = 0.0
		var x := b.spawn("kapre", f.pos + f.facing() * 5.0, "hunt", -1); x.go("rest", 99.0); var hp := x.hp; b.loose(f, 1.0); play(0.6); did[id] = hp - x.hp
	ok(did[""] > 3.0 and absf(did.mangangaso / did[""] - Armory.CALLINGS.mangangaso.sling) < 0.02 and absf(did.mandirigma / did[""] - Armory.CALLINGS.mandirigma.sling) < 0.02, "a calling changes the slingshot: %s" % did)

## The sigbin does nothing while it is watched, for a while.
func stalker() -> void:
	fresh(); f.pos = Vector2(-2.0, -4.6); f.yaw = PI / 2.0
	var x := b.spawn("sigbin", Vector2(-7.0, -4.6), "hunt", -1); x.go("circle"); x.rest_left = 0.0; var early := false
	for i in int(4.5 / Battle.TICK):
		var c := Intent.new(); c.yaw = atan2(-(x.pos - f.pos).x, -(x.pos - f.pos).y); b.step({1: c}); early = early or x.state in ["wind", "strike"]
	ok(not early, "watched, it holds back")
	x.pos = Vector2(-7.0, -4.6); (x as Stalker).watched = 0.0; x.rest_left = 0.2; var away := 0.0
	while x.state != "wind" and away < 6.0:
		var c := Intent.new(); c.yaw = atan2((x.pos - f.pos).x, (x.pos - f.pos).y); b.step({1: c}); away += Battle.TICK
	ok(x.state == "wind" and away < 4.0, "turned away from, it comes (%.1f s)" % away)
	(x as Stalker).watched = 0.0; var stare := 0.0; x.go("circle"); b.release(x); x.rest_left = 0.0
	while x.state != "wind" and stare < 14.0:
		var c := Intent.new(); c.yaw = atan2(-(x.pos - f.pos).x, -(x.pos - f.pos).y); b.step({1: c}); stare += Battle.TICK
	ok(x.state == "wind" and stare > 4.0, "staring at it does not work for ever (%.1f s)" % stare)
	x = threaten("sigbin", "dakma"); f.stamina = 100.0; x.poise = 1.0e9; play(1.2); ok(int(said.get("sapped", 0)) == 1 and f.stamina < 80.0, "its bite takes your breath")

## The last night: the serpent. Noise, the ground, the belly, the moon.
func boss3() -> Serpent:
	fresh(); b.config = WatchNights.NIGHTS[2].duplicate(true); b.config.boss_at = 1.0e9; b.call_boss(); f.pos = b.field.near(Vector2(-3.0, -4.7)); b.take_events(); return b.boss

func pots_of() -> void:
	b.pots.clear()
	for p: Vector2 in WatchNights.POTS: b.pots.append({at = b.field.near(p), rest = 0.0})

func third() -> void:
	var s := boss3(); pots_of(); s.rest_left = 1.0e9; s._hungry = 1.0e9; b.step({})
	ok(s is Serpent and s.belly and s.coil.size() == Serpent.LINKS and s.y > 4.0 and s.up, "it comes through the air")
	for p: Dictionary in b.pots: ok(b.field.path(f.pos, p.at).size() > 0 and p.at.distance_to(Field.LAMP) > 3.0, "a pot can be walked to")
	s.pos = f.pos + f.facing(); var hp := s.hp; f.begin("wind", 0.0); f.move = Armory.MELEE.bolo.light[0] if Armory.MELEE.has("bolo") else Armory.MELEE.values()[0].light[0]; f.hit_already.clear(); b.blow(f); ok(s.hp == hp, "in the air no blade reaches it")
	# One pot is not enough, the same pot twice is not either, two are.
	f.act = ""; f.pos = b.pots[0].at + Vector2(0, 1.0); f.yaw = 0.0; f.pitch = -0.5; var o := b.offer(f); ok(o.get("kind", "") == "pot", "a pot can be struck: %s" % o)
	b.use(f); ok(s.up and s.noise > 0.4 and b.offer(f).get("kind", "") != "pot", "one is not enough, and it rests"); play(3.0)
	f.pos = b.pots[1].at + Vector2(0, 1.0); f.yaw = 0.0; f.pitch = -0.5; b.use(f); ok(not s.up and s.state == "stun", "a second in time brings it down"); play(1.0); ok(s.y < 0.4 and Array(s.coil).all(func(c: Vector3) -> bool: return c.y < 0.9), "all of it (%.1f)" % s.y)
	ok(b.offer(f).get("kind", "") != "pot", "on the ground nobody needs pots")
	s = boss3(); pots_of(); s.rest_left = 1.0e9; s._hungry = 1.0e9; s.hear(Serpent.BANG); play(9.5); s.rest_left = 1.0e9; s.hear(Serpent.BANG); ok(s.up, "too far apart, the first is forgotten"); s.hear(1.0); ok(not s.up and s.span > Serpent.FALL, "a church bell is enough alone")
	# On the ground: scales, belly, and what comes up again.
	s.go("circle"); s.up = false; s.stage = 2; s.rest_left = 1.0e9; s._hungry = 1.0e9; s.y = 0.0; var hard := s.harm(10.0, "talim", 0.0, f.pos, f); var soft := s.belly.harm(10.0, "talim", 0.0, f.pos, f); ok(hard < soft * 0.7 and is_equal_approx(soft, 10.0), "scales turn a blow, the belly does not (%.1f, %.1f)" % [hard, soft])
	b.lamp = 50.0; s.gulped = 0.0; s.state = "circle"; s.belly.harm(Serpent.COUGH * s.most * 1.1, "talim", 0.0, f.pos, f); ok(s.state == "stun" and b.lamp > 55.0, "enough of it, and some of the light comes back (%.0f)" % b.lamp)
	var held := s.gulped; s.belly.harm(400.0, "talim", 0.0, f.pos, f); ok(s.gulped == held and s.state == "stun", "it cannot be kept lying there")
	# Over the store it drinks the lamp, slowly enough to be stopped.
	s = boss3(); pots_of(); s._hungry = 0.0; s.go("circle"); s.rest_left = 1.0e9; b.lamp = 100.0; b.step({}); ok(s.state == "hover", "it goes for the lamp")
	while s.state == "hover": f.hp = 100.0; b.step({})
	ok(b.lamp < 90.0 and b.lamp > 68.0, "left alone, one drink is not the end (%.0f)" % b.lamp); s._hungry = 0.0; s.go("circle"); play(2.0); s.hear(0.5); s.hear(0.5); ok(s.state == "stun", "noise stops it")
	# It comes down for good, then takes the moon.
	s = boss3(); s.hp = s.most * 0.6; s.go("circle"); s.rest_left = 1.0e9; b.step({}); ok(s.stage == 2 and not s.up, "hurt enough, it stays on the ground")
	s.hp = s.most * 0.3; s.go("circle"); s.rest_left = 1.0e9; said.clear(); b.step({}); ok(s.stage == 3 and s.state == "swallow", "then it rises for the moon"); play(4.0); ok(int(said.get("moon_gone", 0)) == 1 and not s.up, "and comes back")
	# The charge breaks on a wall; a restored battle is the same battle.
	s = boss3(); s.up = false; s.y = 0.0; s.stage = 2; s.prey = f; f.pos = Vector2(-6.0, -4.6); s.pos = Vector2(-12.0, -4.6); s.turn_to(Vector2(-12.0, 9.0), 1.0e4); s.start("daluhong"); s.go("strike", 1.2); play(1.2); ok(int(said.get("crash", 0)) >= 1 or s.state in ["stun", "circle"], "a wall stops its charge")
	var bytes := BattleState.capture(b); var c := Battle.new(2, "tanod", 1); ok(BattleState.restore(c, bytes) and BattleState.mark(c) == BattleState.mark(b) and c.boss is Serpent and (c.boss as Serpent).belly in c.beasts and (c.boss as Serpent).coil.size() == Serpent.LINKS and c.pots.size() == b.pots.size(), "the serpent survives being sent to the other side"); c.close()
	b.slain(b.boss, f, "talim"); ok(b.over == "won" and b.beasts.is_empty(), "and it can be killed")

func callings() -> void:
	ok(Armory.CALLINGS.keys() == Armory.SCHOOLS, "one calling for each school of charms")
	for id: String in Armory.CALLINGS:
		fresh(); b.t = 0.0; var had: Dictionary = f.stuff.duplicate(); b.order(f, ["calling", id]); var kit: Dictionary = Armory.CALLINGS[id]
		var gains := int(kit.owned.size() > 0) + int(kit.stuff.size() > 0) + int(kit.heal > 1.0) + int(kit.sling > 1.0) + int(kit.heavy < 1.0); var pays := int(kit.cups < 3) + int(kit.hp < 100.0) + int(kit.blade < 1.0) + int(kit.sling < 1.0)
		ok(f.calling == id and gains >= 2 and pays >= 1, "%s is better at something and pays for it" % id)
		ok(f.most == kit.hp and f.hp <= f.most and f.flasks == kit.cups and f.stuff.keys().all(func(k: String) -> bool: return f.stuff[k] == had[k] + int(kit.stuff.get(k, 0))), "%s starts with their own things" % id)
		f.hp = 10.0; f.begin("drink", 0.1); play(0.2); ok(is_equal_approx(f.hp, 10.0 + 45.0 * kit.heal), "%s heals by %.0f" % [id, f.hp - 10.0])
		var other: String = Armory.SCHOOLS[(Armory.SCHOOLS.find(id) + 1) % 3]; b.order(f, ["calling", other]); ok(f.calling == id, "nobody has two callings"); var saved: Dictionary = bytes_to_var(var_to_bytes(b.remember()))
		var c := Battle.new(0, "tanod", 9); c.resume(saved); ok(c.fighters[1].calling == id and c.fighters[1].most == kit.hp and c.fighters[1].stuff == f.stuff, "%s is still one when the last fight is tried again" % id); c.close()
	fresh(); b.t = 30.0; b.order(f, ["calling", "albularyo"]); ok(f.calling == "", "too late once the night is under way"); b.t = 0.0; b.order(f, ["calling", "hari"]); ok(f.calling == "", "nor anything unheard of")
	for a: Array in [["calling", "albularyo"], ["calling", 5]]: ok(WatchPeer.unpack([0, 0.0, 0.0, 0.0, 0.0, "", [a]]).orders.size() == int(a[1] is String), "over the wire: %s" % str(a))

func replay() -> void:
	var marks: Array = []
	for round in 2:
		if b: b.close()
		b = Battle.new(0, "tanod", 1234); var bot := WatchBot.new(1, "average", 5, "fair")
		while b.over == "" and b.t < 150.0: b.step({1: bot.think(b)}); b.events.clear()
		f = b.fighters[1]
		marks.append([snappedf(f.pos.x, 0.0001), snappedf(f.pos.y, 0.0001), f.hp, b.lamp, b.beasts.size(), f.tally])
	ok(str(marks[0]) == str(marks[1]), "the same seed and keys give the same night")
