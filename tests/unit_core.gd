extends SceneTree
## Pure rules, no scene. godot --headless --script tests/unit_core.gd
var checks := 0
var failed := 0
func ok(v: bool, what: String) -> void:
	checks += 1
	if not v:
		failed += 1
		printerr("FAILED: ", what)

func _initialize() -> void:
	plan(); scoring(); power(); tiktik(); run_state()
	print("%s unit_core: %d checks, %d failed" % ["PASS" if failed == 0 else "FAIL", checks, failed])
	quit(1 if failed else 0)

func plan() -> void:
	var a := NightPlan.new(42, 3, Nights.story(3)); var b := NightPlan.new(42, 3, Nights.story(3))
	var c := NightPlan.new(43, 3, Nights.story(3)); var differs := false
	for i in 30:
		var x := a.visit(i, ["berto"], []); var y := b.visit(i, ["berto"], []); var z := c.visit(i, ["berto"], [])
		ok(x.person == y.person and x.tell == y.tell and x.order == y.order, "same seed, same visit %d" % i)
		differs = differs or x.person != z.person or x.tell != z.tell
	ok(differs, "another seed gives another night")
	var kinds := {}
	for n in 5:
		for s in 60:
			var p := NightPlan.new(s, n, Nights.story(n)); var served: Array = []; var lost: Array = ["kap"]
			for i in 16:
				var v := p.visit(i, served, lost); kinds[v.tell] = int(kinds.get(v.tell, 0)) + 1
				if n == 0: ok(v.tell in ["", "hands"], "night one only uses hands")
				if v.is_human():
					ok(not v.person in served and not v.person in lost, "a real neighbour never contradicts the rules"); served.append(v.person)
				elif v.tell == "again": ok(v.person in served or v.person in lost, "repeat must be a known face")
				elif served.size() < 8: ok(not v.person in served, "one tell at a time")
				ok(v.order.size() in [1, 2] and v.patience > 15.0, "order and patience sane")
				ok(not (v.latent and v.hides_hands), "latent hand is visible")
			if Nights.story(n).teach != "": ok(p.visit(0, [], []).is_human() and p.visit(1, ["berto"], []).tell == Nights.story(n).teach, "teaching order")
	ok(kinds.has_all(["", "hands", "dry", "again", "leaf"]), "all tells occur: %s" % kinds)
	for w in 40:
		var e := Nights.endless(w); ok(e.patience >= 15.0 and e.gap >= 1.2 and e.corner >= 4.0 and (e.tiktik == 0.0 or e.tiktik >= 14.0), "endless floors")

func scoring() -> void:
	var r := RunState.begin("daily", 20261226); var p := NightPlan.new(20261226, 0, Nights.daily()); var served: Array = []
	for i in 10:
		r.clock += 9.0; var v := p.visit(i, served, [])
		r.add("served" if v.is_human() else "caught_out", {i = i, who = v.person, q = 0.5, n = v.order.size()})
		if v.is_human(): served.append(v.person)
	r.add("night_end", {candles = 3, battery = 0.5, flawless = true})
	var rec := r.record("dawn")
	ok(Scoring.reject_reason(rec) == "", "honest record accepted: " + Scoring.reject_reason(rec))
	var again: Dictionary = JSON.parse_string(JSON.stringify(rec)); ok(Scoring.reject_reason(again) == "", "survives save and load")
	var forged := rec.duplicate(true); forged.score = forged.score + 1000; ok(Scoring.reject_reason(forged) == "seal", "edited score rejected")
	forged.seal = Scoring.seal(forged); ok(Scoring.reject_reason(forged) == "score", "resealed score still rejected")
	forged = rec.duplicate(true); forged.log[3].who = "berto" if forged.log[3].who != "berto" else "nena"; forged.seal = Scoring.seal(forged); ok(Scoring.reject_reason(forged) == "visitor mismatch", "daily visitors re-derived")
	forged = rec.duplicate(true); forged.log.insert(1, forged.log[0].duplicate()); forged.score = Scoring.total(forged.log, []); forged.seal = Scoring.seal(forged); ok(Scoring.reject_reason(forged) != "", "duplicated event rejected")
	ok(Scoring.multiplier(0) == 1.0 and Scoring.multiplier(100) == Scoring.MAX_MULT, "multiplier bounds")
	ok(Scoring.reject_reason({}) != "", "empty record rejected")

func power() -> void:
	var p := PowerModel.new(); p.grid = false; ok(not p.bulb_lit(), "dark after brownout"); p.toggle_light()
	var died := false
	for i in 1000: died = died or "battery_dead" in p.tick(0.1)
	ok(died and not p.lit() and not p.toggle_light(), "battery runs out and stays out"); p.swap_battery(); ok(p.toggle_light(), "fresh battery works"); p.toggle_light()
	ok(p.work_cord() == "grab", "grab cord"); ok(p.work_cord() == "slip" and not p.running, "early pull slips")
	p.work_cord(); while p.pull < 0.7: p.tick(0.016)
	ok(p.work_cord() == "start" and p.bulb_lit(), "timed pull starts"); p.break_down(); ok(not p.running and p.pulls_needed == 2, "breakdown")
	p.running = true
	for i in 1000: p.tick(0.1)
	ok(not p.running and p.work_cord() == "no", "no fuel, no start"); ok(p.refuel() and p.fuel == 1.0 and not p.refuel(), "refuel once, not when full")

func drive(b: TiktikBrain, until: String, beam: int, hidden: bool, limit := 200.0) -> bool:
	var t := 0.0
	while t < limit:
		if until in b.tick(0.05, b.gap if beam == -2 else beam, 1.0, hidden): return true
		t += 0.05
	return false

func tiktik() -> void:
	var b := TiktikBrain.new(1); ok(not drive(b, "stalk", -1, false, 60), "disabled stays away"); b.start(30.0, 8.0)
	ok(drive(b, "stalk", -1, false), "stalks"); var loud := b.loudness(); b.tick(12.0, -1, 1.0, false); ok(b.loudness() < loud, "quieter when nearer")
	ok(drive(b, "corner", -1, false), "reaches gap"); ok(drive(b, "burned", -2, false, 3.0), "light drives it off")
	ok(drive(b, "corner", -1, false) and drive(b, "dropped", -1, false), "drops in when ignored"); ok(not drive(b, "caught", -1, false, 4.0), "grace period"); ok(drive(b, "caught", -1, false, 2.0), "catches a player in the open")
	ok(drive(b, "dropped", -1, false) and drive(b, "lost_you", -1, true, 12.0), "hiding works")
	b.salt = [1, 1, 1]; ok(drive(b, "salted", -1, false) and b.salt.count(1) == 2, "salt is spent")
	var counts := [0, 0, 0]
	for s in 600:
		var c := TiktikBrain.new(s); c.start(30, 8); c.looked = [12.0, 12.0, 0.0]; drive(c, "stalk", -1, false); counts[c.gap] += 1
	ok(counts[2] > 480, "prefers the unwatched gap: %s" % str(counts))

func run_state() -> void:
	var r := RunState.begin("story", 7, ["tahimik"]); r.boons = ["anting"]; ok(not r.harm("sold") and r.candles == 3 and r.boons.is_empty(), "charm absorbs one")
	ok(not r.harm("sold") and not r.harm("sold") and r.harm("sold"), "third candle ends the run")
	r = RunState.begin("story", 7); ok(not r.lose_neighbour("berto") and not r.lose_neighbour("berto") and not r.lose_neighbour("nena") and r.lose_neighbour("kap"), "three neighbours lost ends the run")
	r.clock = 12.5; r.add("served", {i = 0, q = 0.7}); r.night = 2; r.pesos = 90; r.fails = {dry = 2}
	var q := RunState.from_dict(JSON.parse_string(JSON.stringify(r.to_dict()))); ok(q.score() == r.score() and q.night == 2 and q.pesos == 90 and q.lost == r.lost, "save round trip")
	ok(q.tell_weights().dry > q.tell_weights().hands, "director leans on weaknesses"); q.mode = "daily"; ok(q.tell_weights().is_empty(), "daily is not adaptive")
	r = RunState.begin("story", 1); r.end_night(1.0, false, false); ok(r.score() == 0, "an empty shift is worth nothing"); r.candles = 2; r.end_night(0.5, true, true); ok(r.candles == 3 and r.score() > 0, "flawless relights a candle"); r = RunState.begin("endless", 1); r.candles = 2; r.end_night(0.5, true, true); ok(r.candles == 2, "endless does not")
	ok(RunState.begin("daily", 1, ["isang_kandila"]).candles == 1, "one candle")
	var o := Boons.offer(5, ["pilak"], 3); ok(o.size() == 3 and not "pilak" in o and not "dasal" in o, "boon offer")
