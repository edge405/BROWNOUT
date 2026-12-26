class_name Snapshot
extends RefCounted
## What one viewer may know about a night right now. Views and network clients see only this, so a secret
## that is not in here cannot leak: latent hands, false neighbours and hidden players are simply absent.

const MONEY_AT := Vector3(0.47, 1.012, 0.17)

static func make(sim: TownSim, who: int) -> Dictionary:
	var hunting: bool = sim.hunter != null and sim.hunter.id == who
	var k: Keeper = sim.keepers.get(who)
	var doors := PackedByteArray()
	for i in sim.open.size():
		doors.append((1 if sim.open[i] else 0) | sim.bars[i] << 1)
	var c := sim.counter
	var s := {
		t = snappedf(sim.t, 0.01), n = sim.ticks, len = sim.config.length, grid = sim.grid, lit = sim.powered(),
		gen = [sim.gen.running, snappedf(sim.gen.fuel, 0.01), sim.gen.cans, snappedf(sim.gen.pull, 0.01), sim.gen.allowed],
		doors = doors, shut = snappedf(c.shut, 0.02), bar = c.bar, phase = c.phase, raise = c.phase != TownCounter.Phase.SHUT or c.timer <= 0.0,
		q = snappedf(c.quality(), 0.01) if c.phase == TownCounter.Phase.WAITING else 0.0,
		want = c.remaining.duplicate() if c.phase == TownCounter.Phase.WAITING else [],
		ask = c.phase == TownCounter.Phase.WAITING and c.visit.hides_hands and not c.asked,
		served = c.served.duplicate(), candles = _spots(sim.candles), wards = _spots(sim.wards), packs = _spots(sim.packs),
		sites = sim.sites.keys(), cams = sim.cams_ok.duplicate(), delivery = sim.delivery.duplicate(), bell = sim.bell_left, quiet = snappedf(sim.quiet, 0.1),
		cctv = sim.run.has("cctv"), stock = sim.run.stock.duplicate(), gear = sim.run.gear.duplicate(), ending = sim.ending,
		run = [sim.run.score(), sim.run.acc.streak, sim.run.pesos, sim.run.candles, sim.earned, sim.config.quota, sim.run.lost.duplicate()],
		folk = [], beings = [], players = [], me = {}, leaf = false, omen = [],
	}
	for i in sim.folk.size():
		var f := sim.folk[i]
		if f.state in ["home", "gone", "taken"]:
			continue
		var hands := 0
		if f == c.guest and f.state == "window":
			hands = 1 if c.visit.hides_hands and not c.asked else 2
		s.folk.append([f.uid, i, f.person, snappedf(f.pos.x, 0.01), snappedf(f.pos.y, 0.01), snappedf(f.yaw, 0.01), snappedf(f.moving, 0.1), f.state, f.wet(),
			f.third, f.visit.style if f.third and f.visit else "", hands, snappedf(c.creep, 0.01) if f == c.guest else 0.0])
	for x: Keeper in sim.keepers.values():
		if x.id == who or x.gone or hunting and not _hunter_sees(sim, x):
			continue
		s.players.append([x.id, x.name, x.look, snappedf(x.pos.x, 0.01), snappedf(x.pos.y, 0.01), snappedf(x.yaw, 0.01), snappedf(x.pitch, 0.01), x.crouched, x.beam(), snappedf(x.down, 0.1), x.hide, x.held(), snappedf(x.vel.length(), 0.1), x.watching >= 0])
	if hunting:
		s.me = _hunter_me(sim)
		return s
	if not k:
		return s
	for b in sim.beings:
		var row := b.view(sim, k)
		if not row.is_empty():
			s.beings.append(row)
		if b is ManananggalBeing and not b.gone and b.legs >= 0:
			var at: Vector2 = TownMap.LEGS[b.legs]
			if at.distance_to(k.pos) < 15.0 and sim.sight(k.pos, at):
				s.beings.append(["half", at.x, at.y, 0.0, float(b.legs) * 1.3, "stand", 0.0])
	if sim.hunter and not sim.hunter.gone:
		var row := _hunter_row(sim, k)
		if not row.is_empty():
			s.beings.append(row)
	# Dry leaves among the bills show only in the light of the lamp that is on them.
	s.leaf = c.phase == TownCounter.Phase.WAITING and c.visit.pays_with_leaves() and k.beam() and k.store and k.angle_to(MONEY_AT) < 14.0
	var chased := false
	for b in sim.beings:
		chased = chased or b.hunting and b.prey == k.id and b.state in ["chase", "race", "dive", "shriek", "stomp"]
	s.omen = sim.omen.view(k)
	s.me = {
		x = k.pos.x, z = k.pos.y, vx = k.vel.x, vz = k.vel.y, jump = k.jump, hide = k.hide, watch = k.watching, down = snappedf(k.down, 0.05), how = k.down_how,
		safe = snappedf(k.safe, 0.1), polite = snappedf(k.polite, 0.1), shirt = snappedf(k.shirt, 0.1), calm = snappedf(k.calm_hold, 0.05), battery = snappedf(k.battery, 0.005), light = k.beam(),
		breath = snappedf(k.breath, 0.01), winded = k.winded, bag = k.bag.duplicate(true), slots = k.slots, slot = k.slot, refuse = snappedf(k.refuse_hold, 0.05), seen = snappedf(k.seen_by, 0.02),
		lit = k.lit, roofed = k.roofed, turns = k.turns, crouch = k.crouched, chased = chased, run = k.running,
	}
	return s

static func _spots(list: Array) -> Array:
	return list.map(func(d: Dictionary) -> Array: return [snappedf(d.pos.x, 0.01), snappedf(d.pos.y, 0.01)])

static func _hunter_sees(sim: TownSim, k: Keeper) -> bool:
	if k.hide >= 0:
		return false
	var d := k.pos.distance_to(sim.hunter.pos)
	return d < 3.0 or d < 34.0 and sim.sight(sim.hunter.pos, k.pos)

## Its shadow is hard to see, its dog is not, and its person looks like anybody.
static func _hunter_row(sim: TownSim, k: Keeper) -> Array:
	var h := sim.hunter
	if h.form == "tao":
		return []
	var d := h.pos.distance_to(k.pos)
	var plain := sim.sight(k.pos, h.pos)
	var spotted := k.beam() and d < 13.0 and k.angle_to(Vector3(h.pos.x, 1.0, h.pos.y)) < 20.0
	if not plain and d > 2.0 or h.form == "anino" and d > 7.0 and not spotted and not sim.is_lit(h.pos) and k.watching < 0:
		return []
	var state := "stun" if h.stun > 0.0 else ("howl" if h.wind >= 0.0 else ("chase" if h.vel.length() > 3.8 else "prowl"))
	return ["aswang" if h.form == "aso" else "shadow", snappedf(h.pos.x, 0.01), snappedf(h.pos.y, 0.01), 0.0, snappedf(h.leap if h.wind >= 0.0 else h.yaw, 0.01), state, snappedf(h.vel.length(), 0.1)]

static func _hunter_me(sim: TownSim) -> Dictionary:
	var h := sim.hunter
	var heard := []
	for k: Keeper in sim.keepers.values():
		if k.running and k.pos.distance_to(h.pos) < 16.0:
			heard.append([snappedf(k.pos.x, 0.5), snappedf(k.pos.y, 0.5)])
	return {hunter = true, x = h.pos.x, z = h.pos.y, vx = h.vel.x, vz = h.vel.y, jump = h.jump, form = h.form, person = h.person, tell = h.tell, lakas = snappedf(h.lakas, 0.5), stun = snappedf(h.stun, 0.1),
		wind = snappedf(h.wind, 0.05), pounce = snappedf(h.cool.pounce, 0.1), howl = snappedf(h.cool.howl, 0.1), cut = snappedf(h.cool.cut, 0.1), pick = h.pick,
		window = h.body != null and h.body.state == "window", heard = heard, lit = sim.is_lit(h.pos), kills = h.kills, hide = -1, watch = -1, down = 0.0}

## Everything closed right now, for movement prediction and sight. Mirrors TownSim.refresh_doors.
static func shut_rects(s: Dictionary) -> Array[Rect2]:
	var out: Array[Rect2] = []
	for i in s.doors.size():
		if not s.doors[i] & 1:
			out.append(TownMap.DOORS[i].rect)
	if s.shut >= 0.5:
		out.append(TownMap.SHUT_WINDOW)
	return out

## Moving targets, numbered the way TownSim numbers them.
static func moving_targets(s: Dictionary) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for f: Array in s.folk:
		if f[7] in ["going", "staying", "back"]:
			out.append({id = TownSim.FOLK_ID + f[1], kind = "folk", key = f[2], at = Vector3(f[3], 1.35, f[4]), reach = 2.4})
	for i in s.packs.size():
		out.append({id = TownSim.PACK_ID + i, kind = "pack", key = str(i), at = Vector3(s.packs[i][0], 0.15, s.packs[i][1]), reach = 2.3})
	for p: Array in s.players:
		if p[9] > 0.0:
			out.append({id = TownSim.MATE_ID + p[0], kind = "mate", key = str(p[0]), at = Vector3(p[3], 0.6, p[4]), reach = 2.2})
	return out
