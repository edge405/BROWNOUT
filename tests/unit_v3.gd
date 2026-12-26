extends SceneTree
## Regressions reported against 2.0: passive wins, extra lives, leaks and lost weekly boards.
var checks := 0
var failed := 0
func ok(v: bool, what: String) -> void:
	checks += 1
	if not v: failed += 1; printerr("FAILED: ", what)

func _initialize() -> void:
	passive()
	one_candle()
	leaks()
	weeks()
	tricks()
	leaps()
	print("%s unit_v3: %d checks, %d failed" % ["PASS" if failed == 0 else "FAIL", checks, failed])
	quit(1 if failed else 0)

## Jumps to the last second of a night in which nobody did anything.
func idle_night(r: TownRun) -> TownSim:
	var ids: Array = [1, 2] if r.mode == "coop" else [1]
	var c := TownNights.for_run(r)
	c.beings = {}
	var s := TownSim.new(r, ids, c)
	s.auto_guests_off = true
	s.t = float(c.length) - 0.05
	while s.ending == "": s.step({})
	return s

func passive() -> void:
	var r := TownRun.begin("coop", 5)
	var nights := 0
	var s: TownSim
	while nights < TownRun.COOP_NIGHTS:
		s = idle_night(r)
		nights += 1
		if s.ending != "dawn": break
		r.night += 1
	ok(s.ending != "dawn", "co-op cannot be won without a sale (ended '%s' after %d nights)" % [s.ending, nights])
	for mode: String in ["nightmare", "seeded"]:
		ok(idle_night(TownRun.begin(mode, 5)).ending != "dawn", "nor can %s" % mode)
	r = TownRun.begin("town", 5)
	r.night = 5
	ok(idle_night(r).ending != "dawn", "nor the last campaign night")
	r = TownRun.begin("town", 5)
	r.candles = 2
	s = idle_night(r)
	ok(s.ending == "dawn" and r.candles == 1, "an early night without sales costs a candle and relights none (%d)" % r.candles)
	# Points: an empty night must be worth nothing.
	ok(r.score() == 0, "and earns no points (%d)" % r.score())

func one_candle() -> void:
	var r := TownRun.begin("town", 5, ["isang_kandila"])
	r.pesos = 999
	ok(not r.buy("dasal") and r.candles == 1, "one candle: the altar sells no second (%d)" % r.candles)
	ok(TownRun.from_dict({"mode": "town", "mods": ["isang_kandila"], "candles": 3}).candles == 1, "nor does an edited save")
	r = TownRun.begin("town", 5, ["isang_kandila", "may_gabay"])
	var c := TownNights.for_run(r)
	c.beings = {}
	var s := TownSim.new(r, [1], c)
	s.hurt(s.keepers[1], "aswang")
	for i in 120: s.step({})
	ok(s.ending != "", "nor does the guide forgive the only candle")
	var w := RunState.begin("story", 5, ["isang_kandila"])
	ok(not "dasal" in Boons.offer(3, [], w.candles, w.max_candles()) and w.max_candles() == 1, "the window game offers no prayer either")
	ok(not "anting" in Boons.offer(1, [], 1, 1) + Boons.offer(2, [], 1, 1) + Boons.offer(3, [], 1, 1) + Boons.offer(4, [], 1, 1), "nor a charm that takes a hit for you")
	ok(RunState.from_dict(_with(w.to_dict(), "candles", 3)).candles == 1, "and its saves are held to one")

func _with(d: Dictionary, k: String, v: Variant) -> Dictionary:
	d = d.duplicate(true)
	d[k] = v
	return d

func leaks() -> void:
	for mode: String in ["town", "nightmare", "seeded", "coop", "versus"]:
		var r := TownRun.begin(mode, 5)
		if mode == "town": r.night = 5
		var s := TownSim.new(r, [1, 2] if mode == "coop" else [1])
		if mode == "versus":
			s.hunter = AswangPlayer.new()
			s.hunter.id = 2
		for i in 900: s.step({}); s.events.clear()
		var watch: WeakRef = weakref(s)
		s = null
		ok(watch.get_ref() == null, "a finished %s night is freed" % mode)
	var run := TownRun.begin("town", 5)
	var session := LocalSession.new(run)
	for i in 60: session.advance(TownSim.TICK, func() -> Cmd: return Cmd.new())
	var w: WeakRef = weakref(session.sim)
	session = null
	ok(w.get_ref() == null, "and so is one played through a session")
	var before := int(Performance.get_monitor(Performance.OBJECT_COUNT))
	for i in 20: TownSim.new(TownRun.begin("town", i + 1))
	ok(int(Performance.get_monitor(Performance.OBJECT_COUNT)) - before < 5, "twenty nights leave no objects (%+d)" % (int(Performance.get_monitor(Performance.OBJECT_COUNT)) - before))

func rec(week: int, score: int, mods: Array = [], who := "Ana") -> Dictionary:
	return {mode = "seeded", seed = 700000 + week, mods = mods, who = who, score = score}

func weeks() -> void:
	var path := "user://test_weeks.json"
	DirAccess.remove_absolute(path)
	var b := TownBook.new(path)
	for w in 8: b.file(rec(2000 + w, 100 + w))
	for m: Array in [["may_gabay"], ["isang_kandila"], ["tahimik"], ["nagmamadali"], ["walang_kuryente"]]: ok(b.file(rec(2007, 50, m)) == 1, "a modifier board of this week is kept")
	var kept := {}
	for k: String in b.boards: kept[TownBook.week_of(k)] = true
	ok(kept.size() == 8 and b.boards.has("seeded/702000"), "eight weeks are kept, however many modifiers were played (%d)" % kept.size())
	ok(b.file(rec(2008, 90)) == 1 and not b.boards.has("seeded/702000") and b.boards.has("seeded/702001"), "a ninth week retires the oldest only")
	ok(b.file(rec(1500, 9999)) == 0 and not b.boards.has("seeded/701500"), "a friend's record from long ago is refused, not crashed on")
	b.file({mode = "town", seed = 5, mods = [], who = "Ana", score = 10})
	ok(b.boards.has("town"), "other boards are untouched")
	# A board set under older rules keeps its place, but nobody can bring one in as new.
	var r := TownTape.record(TownRun.begin("town", 5), [{buys = [], tape = "AAAA"}], "dawn", "Ana")
	r.rules = 2
	ok(TownTape.malformed(r) != "" and TownTape.malformed(r, true) == "", "records from 2.0 stay on the board")
	r.rules = 99
	ok(TownTape.malformed(r, true) != "", "but not ones from the future")
	DirAccess.remove_absolute(path)

## One trick repeated all night is worth little and builds no streak.
func tricks() -> void:
	for kind: String in TownScore.TRICKS:
		var acc := TownScore.fresh()
		var paid: Array = []
		for i in 12: paid.append(TownScore.step(acc, {k = kind, night = 0}))
		ok(paid[2] >= paid[0] and paid[3] < paid[0] and paid[4] < paid[3] and paid.slice(5).all(func(p: int) -> bool: return p == 0), "%s tires: %s" % [kind, paid])
		ok(acc.streak == 3, "and stops feeding the streak (%d)" % acc.streak)
		ok(TownScore.step(acc, {k = kind, night = 1}) >= paid[0], "but the next night it is new again")
	var acc := TownScore.fresh()
	for i in 6: TownScore.step(acc, {k = "delivered", night = 0})
	ok(acc.streak == 6, "errands outside never tire")

## A hunter who tracks perfectly still misses a keeper who steps aside at the end, and hits one who stands.
func leaps() -> void:
	for dodge: bool in [false, true]:
		var s := TownSim.new(TownRun.begin("versus", 5), [1])
		s.hunter = AswangPlayer.new()
		s.hunter.id = 2
		s.auto_guests_off = true
		var h := s.hunter
		var k: Keeper = s.keepers[1]
		k.pos = Vector2(-1, -4.6)
		k.safe = 0.0
		h.pos = Vector2(-3.2, -4.6)
		h.form = "aso"
		h.lakas = 100.0
		var hunt := Cmd.new()
		var keep := Cmd.new()
		for i in 30:
			var d := k.pos - h.pos
			hunt.yaw = atan2(-d.x, -d.y)
			hunt.buttons = Cmd.USE if i == 0 else 0
			keep.yaw = 0.0
			keep.move = Vector2(0, -1) if dodge and h.wind >= 0.0 and h.wind < 0.36 else Vector2.ZERO
			keep.buttons = Cmd.RUN if dodge else 0
			s.step({1: keep.pack(), 2: hunt.pack()})
		ok((k.down > 0.0) != dodge, "a leap %s (down %.1f, keeper %s, hunter %s)" % ["misses a keeper who steps aside" if dodge else "catches one who stands still", k.down, k.pos, h.pos])
