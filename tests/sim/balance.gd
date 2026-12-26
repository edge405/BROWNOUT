extends SceneTree
## Monte Carlo balance model on the real rules (plan, scoring, Tiktik brain) with modelled players.
## Player skill numbers are assumptions, not measurements. godot --headless --script tests/sim/balance.gd -- novice endless_expert
const SKILL := {
	"novice": {wrong = 0.90, twin = 0.60, dry = 0.72, again = 0.45, leaf = 0.55, slip = 0.07, inspect = 6.5, fetch = 8.5, roof = 0.50, hide = 0.65, react = 5.5},
	"average": {wrong = 0.98, twin = 0.86, dry = 0.91, again = 0.80, leaf = 0.86, slip = 0.025, inspect = 4.5, fetch = 6.5, roof = 0.82, hide = 0.88, react = 4.0},
	"expert": {wrong = 0.999, twin = 0.975, dry = 0.99, again = 0.965, leaf = 0.975, slip = 0.004, inspect = 2.6, fetch = 4.8, roof = 0.97, hide = 0.98, react = 2.8},
	"serve_all": {wrong = 0.0, twin = 0.0, dry = 0.0, again = 0.0, leaf = 0.0, slip = 0.0, inspect = 0.4, fetch = 4.8, roof = 0.97, hide = 0.98, react = 2.8},
	"refuse_all": {wrong = 1.0, twin = 1.0, dry = 1.0, again = 1.0, leaf = 1.0, slip = 1.0, inspect = 0.4, fetch = 4.8, roof = 0.97, hide = 0.98, react = 2.8},
	"camper": {idle = true},
}
var rng := RandomNumberGenerator.new()
func _initialize() -> void:
	rng.seed = 4
	var want := OS.get_cmdline_user_args()
	for name: String in SKILL:
		if not name in want: continue
		var line := "%-10s" % name
		var alive := 0; var pts := [[], [], [], [], []]; var runs := 400; var reached := [0, 0, 0, 0, 0]; var why := {}
		for i in runs:
			var r := RunState.begin("story", i + 1); var out := ""
			for n in 5:
				r.night = n; reached[n] += 1; var before: float = r.acc.score
				out = night(r, SKILL[name]); pts[n].append(r.acc.score - before)
				if out != "": break
				if r.pesos >= 80: r.pesos -= 80
			if out == "": alive += 1
			else: why[out] = int(why.get(out, 0)) + 1
		for n in 5:
			pts[n].sort(); line += "  N%d %3d%% %6d" % [n + 1, reached[n] * 100 / runs, pts[n][pts[n].size() / 2] if not pts[n].is_empty() else 0]
		print(line, "  | finish %d%%  fails %s" % [alive * 100 / runs, why])
	for name: String in ["novice", "average", "expert"]:
		if not "endless_" + name in want: continue
		var waves := []
		for i in 200:
			var r := RunState.begin("endless", i + 1); var n := 0
			while n < 60:
				r.night = n
				if night(r, SKILL[name]) != "": break
				n += 1
			waves.append(n)
		waves.sort(); print("endless %-8s waves p25 %d  median %d  p75 %d  max %d" % [name, waves[50], waves[100], waves[150], waves[199]])
	quit()

func night(r: RunState, s: Dictionary) -> String:
	var c := Nights.for_run(r.mode, r.night); var plan := NightPlan.new(r.run_seed, r.night, c); var brain := TiktikBrain.new(hash([r.run_seed, r.night])); brain.start(c.tiktik, c.corner)
	var t := 3.2; var i := 0; var served := []; var pesos := 0; var slips := 0; var twice := {}
	while t < c.length and not s.has("idle"):
		var v := plan.visit(i, served, r.lost, r.tell_weights()); i += 1; t += 2.7
		var spent: float = s.inspect * rng.randf_range(0.6, 1.6)
		if v.hides_hands: spent += 1.0
		var spots := rng.randf() < float(s.get("wrong" if v.tell == "hands" and v.style == "wrong" else ("twin" if v.tell == "hands" else v.tell), 1.0))
		var refuse: bool = spots if not v.is_human() else rng.randf() < float(s.slip)
		if not refuse or v.latent: spent += float(s.fetch) * rng.randf_range(0.8, 1.4) * (1.45 if v.order.size() > 1 else 1.0)
		spent += roof(r, brain, s, 2.7 + spent + c.gap)
		r.clock += spent + 2.7; t += spent
		if r.candles <= 0: return "tiktik"
		var q := 1.0 - spent / v.patience; var e := {i = v.index, who = v.person, q = q, n = v.order.size()}
		if q <= 0.0:
			slips += 1
			if v.is_human(): r.add("walked_off", e)
			elif r.harm("waited", e): return "taken"
			t += c.gap + 2.6; continue
		if refuse:
			t += 3.6
			if v.is_human():
				slips += 1; r.add("turned_away", e)
				if r.lose_neighbour(v.person): return "alone"
			else: r.add("caught_out", e); r.note_read(v.tell, spent)
		else:
			t += 2.6; served.append(v.person)
			if v.is_human(): r.add("served", e); pesos += Items.price(v.order)
			else:
				slips += 1; r.note_fail(v.tell)
				if r.harm("sold", e): return "taken"
		t += c.gap; r.clock += c.gap + 3.0
	r.pesos += pesos
	if pesos < c.quota:
		slips += 1
		if r.harm("quota"): return "quota"
	r.end_night(0.5, slips == 0, pesos >= c.quota)
	return ""

func roof(r: RunState, b: TiktikBrain, s: Dictionary, span: float) -> float:
	var cost := 0.0; var left := span; var reply := 99.0; var hide := false
	while left > 0.0:
		left -= 0.1; reply -= 0.1
		for e in b.tick(0.1, b.gap if reply <= 0.0 and b.state == TiktikBrain.State.CORNER else -1, 1.2, hide):
			match e:
				"corner": reply = s.react * rng.randf_range(0.7, 1.5) if rng.randf() < s.roof else 99.0
				"burned": r.add("warded"); cost += s.react * 0.6; reply = 99.0
				"dropped": hide = rng.randf() < s.hide; left = maxf(left, 11.0)
				"caught": r.harm("tiktik"); cost += 1.0
	return cost
