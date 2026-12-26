class_name TownBot
extends RefCounted
## Plays a TownSim through ordinary command bytes. Used for balance, replays, network runs and captures.
## Skill numbers are assumptions about players, not measurements.
const SKILL := {
	"novice": {react = 1.9, spot = 0.62, slip = 0.07, look = 3.2, know = 0.45, brave = 0.5},
	"average": {react = 1.1, spot = 0.86, slip = 0.025, look = 2.0, know = 0.8, brave = 0.8},
	"expert": {react = 0.55, spot = 0.98, slip = 0.004, look = 1.0, know = 0.98, brave = 1.0},
	"camper": {react = 0.8, spot = 0.9, slip = 0.01, look = 1.0, know = 0.9, brave = 0.0},
	"serve_all": {react = 0.8, spot = 0.0, slip = 0.0, look = 0.4, know = 0.9, brave = 0.6},
	"refuse_all": {react = 0.8, spot = 1.0, slip = 1.0, look = 0.4, know = 0.9, brave = 0.6},
	"idle": {react = 99.0, spot = 0.0, slip = 0.0, look = 99.0, know = 0.0, brave = 0.0, idle = true},
}
var s: Dictionary
var rng := RandomNumberGenerator.new()
var id := 1
var cmd := Cmd.new()
var path := PackedVector2Array(); var at := 0; var goal := Vector2.INF
var seen := {}          # threat key -> seconds aware
var judged := -1; var verdict := false; var watch := 0.0
var press := 0.0        # spacing between presses
var stuck := 0.0; var was := Vector2.ZERO
var doing := ""
func _init(player := 1, skill := "average", seed_value := 1) -> void:
	id = player; s = SKILL[skill]; rng.seed = hash([seed_value, player, skill])
func think(sim: TownSim) -> PackedByteArray:
	var k: Keeper = sim.keepers[id]; var dt := TownSim.TICK
	cmd.buttons = 0; cmd.move = Vector2.ZERO; cmd.target = Cmd.NONE; press = maxf(0.0, press - dt); doing = ""
	if s.has("idle") or k.down > 0.0: return cmd.pack()
	if not danger(sim, k, dt): work(sim, k, dt)
	stuck = stuck + dt if cmd.move != Vector2.ZERO and k.pos.distance_to(was) < 0.01 else 0.0
	was = k.pos
	if stuck > 1.0: goal = Vector2.INF; cmd.move = Vector2(rng.randf_range(-1, 1), 1).sign(); 
	return cmd.pack()
func aware(key: String, yes: bool, dt: float, haste := 1.0) -> bool:
	if not yes: seen.erase(key); return false
	if not seen.has(key): seen[key] = -s.react * haste * rng.randf_range(0.7, 1.5) if rng.randf() < s.know else -9.0
	seen[key] += dt; return seen[key] > 0.0
func look(k: Keeper, p: Vector3) -> float:
	var d := (p - k.eye()).normalized(); cmd.yaw = lerp_angle(cmd.yaw, atan2(-d.x, -d.z), 0.35); cmd.pitch = lerpf(cmd.pitch, asin(clampf(d.y, -1, 1)), 0.35); return k.angle_to(p)
func use(sim: TownSim, k: Keeper, key: String) -> bool:   # walk, face, press
	var g: Dictionary = sim.map.targets[sim.map.by_key[key]]; return use_at(sim, k, g)
func use_at(sim: TownSim, k: Keeper, g: Dictionary) -> bool:
	if k.hide >= 0: tap(Cmd.USE); return false
	var flat := Vector2(g.at.x, g.at.z)
	if k.pos.distance_to(flat) > g.reach - 0.25 or not sim.sight(k.pos, flat, 0.75) and g.kind not in ["window", "door", "hide", "home"]: go(sim, k, flat, false); return false
	if look(k, g.at) < 14.0 and press <= 0.0: cmd.target = g.id; tap(Cmd.USE); return true
	return false
func tap(bit: int) -> void:
	if press <= 0.0: cmd.buttons |= bit; press = 0.35
func go(sim: TownSim, k: Keeper, to: Vector2, run := false) -> bool:
	if k.hide >= 0: tap(Cmd.USE); return false
	if k.pos.distance_to(to) < 0.4: return true
	if goal.distance_to(to) > 0.6 or at >= path.size(): goal = to; path = sim.map.path(k.pos, to); at = 1 if path.size() > 1 else 0
	if path.is_empty(): return true
	if k.pos.distance_to(path[at]) < 0.35: at = mini(at + 1, path.size() - 1); 
	if at == path.size() - 1 and k.pos.distance_to(path[at]) < 0.35: at = path.size(); return true
	var i := sim.door_between(k.pos, path[at])
	if i >= 0:
		var c := (TownMap.DOORS[i].rect as Rect2).get_center(); look(k, Vector3(c.x, 1.05, c.y)); cmd.target = sim.map.by_key["door:%d" % i]; tap(Cmd.USE); return false
	var d := path[at] - k.pos; cmd.yaw = lerp_angle(cmd.yaw, atan2(-d.x, -d.y), 0.5); cmd.pitch = lerpf(cmd.pitch, -0.05, 0.2)
	if absf(angle_difference(cmd.yaw, atan2(-d.x, -d.y))) < 0.7: cmd.move = Vector2(0, -1)
	if run: cmd.buttons |= Cmd.RUN
	return false
func home(sim: TownSim, k: Keeper, run := true) -> void: go(sim, k, TownMap.WAKE, run)
func light(k: Keeper, on: bool) -> void:
	if k.light != on and k.battery > 0.05: tap(Cmd.LIGHT)
func select(k: Keeper, item: String) -> bool:
	for i in k.bag.size():
		if k.bag[i][0] == item: cmd.slot = i; return k.slot == i
	return false
## The other player, as far as this keeper can really see them.
func rival(sim: TownSim, k: Keeper, dt: float) -> bool:
	var row := Snapshot._hunter_row(sim, k); var h := Vector2(row[1], row[2]) if not row.is_empty() else Vector2.INF; var d := h.distance_to(k.pos)
	if aware("leap", not row.is_empty() and row[5] == "howl" and d < 5.0, dt, 0.5):
		if d < 3.8 and select(k, "asin") or d < 2.7 and select(k, "pagi"): look(k, Vector3(h.x, 0.8, h.y)); tap(Cmd.APPLY); return true
		look(k, Vector3(h.x, 0.8, h.y)); cmd.move = Vector2(1, 0); cmd.buttons |= Cmd.RUN; doing = "sidestep"; return true
	if aware("rival", not row.is_empty() and row[0] == "aswang" and row[5] != "stun" and d < 12.0, dt):
		if d < 3.6 and select(k, "asin") or d < 2.6 and select(k, "pagi"): look(k, Vector3(h.x, 0.8, h.y)); tap(Cmd.APPLY); return true
		if k.pos.distance_to(h) < 11.0 and k.battery > 0.1: light(k, true)
		if not k.store: home(sim, k); return true
		# Something at the sill: shut the window on it and keep it shut.
		if not sim.counter.want_shut and sim.counter.phase == TownCounter.Phase.QUIET and h.distance_to(TownMap.WINDOW_OUT) < 7.0 and rng.randf() < s.know:
			if k.pos.distance_to(Vector2(0, 1.4)) > 0.8: go(sim, k, Vector2(0, 1.4), true)
			elif look(k, Vector3(0, 1.4, -0.4)) < 40.0: cmd.buttons |= Cmd.REFUSE
			doing = "shut"; return true
		look(k, Vector3(h.x, 0.9, h.y)); doing = "burn"; return d < 6.0
	return false
func danger(sim: TownSim, k: Keeper, dt: float) -> bool:
	if sim.hunter and rival(sim, k, dt): return true
	if aware("omen", sim.omen.passing() and absf(k.pos.y - Omen.LANE) < 13.0, dt):
		light(k, false); doing = "respect"
		if absf(k.pos.y - Omen.LANE) < 3.0 and absf(k.pos.x - sim.omen.pos.x) < 22.0: go(sim, k, Vector2(k.pos.x, -9.5 if k.pos.y < Omen.LANE else -0.9)); return true
	for b in sim.beings:
		var d := b.pos.distance_to(k.pos); var mine := b.prey == k.id
		match b.kind:
			"kapre":
				if aware("kapre", b.state == "stir" and d < 8.0 and k.polite <= 0.0, dt): cmd.buttons |= Cmd.CALM; doing = "tabi"
			"white":
				if aware("white", b.state in ["drift", "held"] and mine and d < 11.0, dt):
					light(k, false); doing = "gaze"
					if k.lit and not k.store: home(sim, k, false); return true
					if k.lit: 
						if d < 3.0: go(sim, k, Vector2(-1.7, 1.2)); return true
						continue
					look(k, Vector3(b.pos.x, 1.3, b.pos.y)); return true
			"tiktik":
				if aware("tiktik", b.state == "over" and mine and not k.roofed, dt): light(k, true); look(k, Vector3(b.pos.x, b.h, b.pos.y)); doing = "burn"; return true
			"tikbalang":
				if aware("race", b.state in ["stomp", "race"] and mine, dt): doing = "still"; return true
				if aware("lead", b.state == "lead" and mine, dt): cmd.buttons |= Cmd.CALM; doing = "shirt"; return true
			"manananggal":
				if aware("dive", b.state in ["shriek", "dive"] and k.pos.distance_to((b as ManananggalBeing).mark) < 3.0 and not k.roofed, dt):
					cmd.move = Vector2(1, 0); cmd.buttons |= Cmd.RUN; doing = "dodge"; return true
				if aware("wings", b.state == "circle" and mine and not k.roofed, dt): shelter(sim, k); return true
			"aswang":
				if aware("aswang", b.state in ["howl", "chase", "pound", "window"] and mine, dt):
					doing = "escape"
					if d < 2.7 and select(k, "pagi"): look(k, Vector3(b.pos.x, 0.8, b.pos.y)); tap(Cmd.APPLY); return true
					if d < 3.8 and select(k, "asin"): look(k, Vector3(b.pos.x, 0.8, b.pos.y)); tap(Cmd.APPLY); return true
					if b.state in ["pound", "window"] and k.store:
						if not sim.counter.want_shut: look(k, Vector3(0, 1.4, -0.4)); 
						if not sim.counter.want_shut and k.pos.y < 2.3: cmd.buttons |= Cmd.REFUSE; return true
						if not sim.counter.want_shut: go(sim, k, Vector2(0, 1.4)); return true
					if k.hide >= 0: return true
					var best := -1; var far := 14.0
					for i in TownMap.HIDES.size():
						var h: Vector2 = TownMap.HIDES[i].out; var dd := h.distance_to(k.pos)
						if dd < far and not sim.sight(b.pos, h) and h.distance_to(b.pos) > dd: far = dd; best = i
					if best >= 0 and not k.store: use(sim, k, "hide:%d" % best); if cmd.move != Vector2.ZERO: cmd.buttons |= Cmd.RUN
					else: home(sim, k)
					return true
				if aware("stalk", b.state == "stalk" and mine and d < 12.0, dt): light(k, true); look(k, Vector3(b.pos.x, 0.9, b.pos.y)); doing = "burn"; return true
				if k.hide >= 0 and b.state == "search" and d < 14.0: return true
				if b.state == "search" and mine and d < 9.0: home(sim, k, false); return true
	return false
func shelter(sim: TownSim, k: Keeper) -> void:
	var best := TownMap.WAKE; var far := INF
	for r in sim.map.roofs:
		var p := Vector2(clampf(k.pos.x, r.position.x + 0.2, r.end.x - 0.2), clampf(k.pos.y, r.position.y + 0.2, r.end.y - 0.2)); var d := p.distance_to(k.pos)
		if d < far and sim.map.walkable(p): far = d; best = p
	go(sim, k, best, true); doing = "roof"
func work(sim: TownSim, k: Keeper, dt: float) -> void:
	var c := sim.counter; var near := k.pos.length() < 22.0
	if k.hide >= 0: tap(Cmd.USE); return
	if doing != "respect": light(k, not k.lit and not k.store or k.store and not k.lit and c.phase == TownCounter.Phase.WAITING)
	if c.want_shut and near and c.timer <= 0.0 and c.phase != TownCounter.Phase.COMING: 
		if go(sim, k, Vector2(0, 1.2)) or k.pos.y < 2.0 : use(sim, k, "window:")
		return
	if c.phase == TownCounter.Phase.WAITING and (near or c.waited < 6.0): serve(sim, k, dt); return
	if s.brave <= 0.0: go(sim, k, Vector2(0.2, 1.5)); return
	if stock_up(sim, k): return
	if not sim.delivery.is_empty() and sim.delivery.left > 24.0:
		if k.count(sim.delivery.item) > 0: use(sim, k, "home:%d" % sim.delivery.home); return
		if k.bag.size() < k.slots and int(sim.run.stock[sim.delivery.item]) > 0: use(sim, k, "shelf:" + sim.delivery.item); return
	if k.store and c.phase == TownCounter.Phase.COMING and c.guest and c.guest.pos.length() < 9.0: go(sim, k, Vector2(0.2, 1.5)); return
	if not sim.grid and k.count("piyus") > 0 and s.brave > 0.6: use(sim, k, "fuse:"); return
	var best := -1; var far: float = 60.0 * s.brave
	for i: int in sim.sites:
		var d := Vector2(TownMap.SITES[i].x, TownMap.SITES[i].z).distance_to(k.pos)
		if d < far: far = d; best = i
	if best >= 0: use(sim, k, "site:%d" % best); return
	go(sim, k, Vector2(0.2, 1.5))
func stock_up(sim: TownSim, k: Keeper) -> bool:
	if not k.store: return false
	for pair: Array in [["pagi", "gear:pagi"], ["asin", "shelf:asin"], ["piyus", "gear:piyus"]]:
		var left: int = sim.run.gear.get(pair[0], 0) if pair[1].begins_with("gear") else int(sim.run.stock[pair[0]])
		if k.count(pair[0]) == 0 and left > 0 and k.bag.size() < k.slots - 1: use(sim, k, pair[1]); doing = "pack"; return true
	return false
func serve(sim: TownSim, k: Keeper, dt: float) -> void:
	var c := sim.counter; doing = "serve"
	if judged != c.visit.index: judged = c.visit.index; watch = 0.0; verdict = rng.randf() < s.spot if c.guest.fake else rng.randf() < s.slip
	var stand := Vector2(0.0, 1.2)
	var item := ""
	for want in c.remaining: if k.count(want) > 0: item = want
	if watch < s.look:
		if go(sim, k, stand): look(k, Vector3(0, 1.35, -0.9)); watch += dt
		return
	if verdict and (not c.visit.latent or c.guest.third or s.slip >= 1.0):
		if k.pos.distance_to(stand) < 1.1: look(k, Vector3(0, 1.4, -0.4)); if k.angle_to(Vector3(0, 1.4, -0.4)) < 40: cmd.buttons |= Cmd.REFUSE
		else: go(sim, k, stand)
		return
	if item == "":
		var w := c.remaining[0]
		if k.bag.size() >= k.slots: tap(Cmd.DROP); return
		if int(sim.run.stock[w]) <= 0: go(sim, k, stand); return
		use(sim, k, "shelf:" + w); return
	select(k, item)
	if go(sim, k, stand) or k.pos.distance_to(stand) < 0.8: use(sim, k, "window:")
