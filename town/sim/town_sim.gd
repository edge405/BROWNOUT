class_name TownSim
extends RefCounted
## The authoritative barangay night. No nodes, no engine time, no global randomness: the same seed and the
## same commands always give the same night. Offline play, LAN hosts, bots and replay checks all step this.

const TICK := 1.0 / 30.0
const FOLK_ID := 200         ## Target ids for things that move.
const PACK_ID := 230
const MATE_ID := 240
const STEP_BACK := 0.6
const DOWN_SOLO := 2.8
const DOWN_TEAM := 11.0
const LANTERN := 3.4

var map := TownMap.shared()
var run: TownRun
var config: Dictionary
var rng := RandomNumberGenerator.new()
var t := 0.0
var ticks := 0
var keepers := {}            ## id -> Keeper
var folk: Array[Folk] = []
var beings: Array[Being] = []
var counter: TownCounter
var gen := PowerModel.new()
var hunter: AswangPlayer     ## Only in versus.
var grid := false            ## Transformer working: lane lamps and the store bulb.
var grid_left := 0.0
var open: Array[bool] = []
var bars: Array[int] = []
var shut: Array[Rect2] = []  ## Closed leaves, for movement and sight.
var candles: Array[Dictionary] = []
var wards: Array[Dictionary] = []
var packs: Array[Dictionary] = []
var sites := {}              ## site index -> note id
var cams_ok := [true, true, true, true]
var delivery := {}           ## {who, home, item, left}
var bell_left := 2
var quiet := 0.0             ## Seconds the bell keeps everything away.
var noises: Array[Dictionary] = []
var events: Array[Dictionary] = []
var calm := 0.0
var ending := ""             ## "" while running, "dawn" or the cause of failure.
var earned := 0
var mistakes := 0
var fails := {}
var tally := {sold = 0, harms = 0}
var tell_weights := {}
var auto_guests_off := false
var trails: Array = []       ## Positions once a second, for the morning map.
var omen := Omen.new()
var _next_delivery := 40.0
var sky: Dictionary          ## A row of TownNights.WEATHER.
var _storm := 0.0

func _init(state: TownRun, players: Array = [1], settings := {}) -> void:
	run = state
	config = settings if not settings.is_empty() else TownNights.for_run(run)
	rng.seed = hash([run.run_seed, run.night, "town"])
	sky = TownNights.WEATHER[config.get("weather", "ulan")]
	for i in TownMap.DOORS.size():
		open.append(false)
		bars.append(0)
	for id: int in players:
		add_keeper(id)
	for id in People.NEIGHBOURS:
		if id in run.lost:
			continue
		var f := Folk.new()
		f.person = id
		f.home = TownMap.HOME_OF[id]
		f.pos = f.door()
		f.plans = TownNights.routine(id, run, config.length)
		folk.append(f)
	counter = TownCounter.new(self)
	var kinds := {"kapre": KapreBeing, "white": WhiteLadyBeing, "tiktik": TiktikBeing, "aswang": AswangBeing, "tikbalang": TikbalangBeing, "manananggal": ManananggalBeing}
	for kind: String in kinds:
		if int(config.beings.get(kind, 0)) > 0:
			var b: Being = kinds[kind].new()
			beings.append(b)
			b.setup(self, int(config.beings[kind]))
	omen.setup(self)
	gen.grid = false
	gen.allowed = not "walang_kuryente" in run.mods
	gen.fuel = 0.35
	gen.cans = 1
	if run.mode in ["town", "nightmare"]:
		for tell: String in Nights.TELLS:
			tell_weights[tell] = clampf(1.0 + 0.5 * float(run.habits.get("fail_" + tell, 0)), 1.0, 2.2)
	var free: Array = range(TownMap.SITES.size())
	for note: String in config.get("notes", []):
		var at: int = free.pop_at(rng.randi_range(0, free.size() - 1))
		sites[at] = note
	_storm = rng.randf_range(40.0, 70.0)
	refresh_doors()

func add_keeper(id: int) -> Keeper:
	var k := Keeper.new()
	k.id = id
	k.slots = 4 + (1 if run.has("bayong") else 0)
	k.pos = TownMap.WAKE + Vector2(0.9 * (keepers.size()), 0)
	keepers[id] = k
	for x: Keeper in keepers.values():
		x.alone = keepers.size() < 2
	return k

# --- the clock

## `cmds`: player id -> 8 command bytes. Missing players stand still.
func step(cmds: Dictionary) -> void:
	if ending != "":
		return
	var dt := TICK
	ticks += 1
	t += dt
	run.clock += dt
	calm = maxf(0.0, calm - dt)
	quiet = maxf(0.0, quiet - dt)
	for k: Keeper in keepers.values():
		k.seen_by = maxf(0.0, k.seen_by - dt * 1.2)
		var c := Cmd.unpack(cmds.get(k.id, PackedByteArray()))
		if not c:
			c = Cmd.new()
			c.yaw = k.yaw
			c.pitch = k.pitch
			c.slot = k.slot
		if k.down > 0.0:
			_lie_down(k, dt)
			continue
		if k.gone:
			continue
		k.tick(self, c, dt)
		_act(k, c, dt)
	if hunter:
		hunter.tick(self, Cmd.unpack(cmds.get(hunter.id, PackedByteArray())), dt)
	if keepers.values().any(func(k: Keeper) -> bool: return k.active()):
		counter.tick(dt)
	for i in range(folk.size() - 1, -1, -1):
		folk[i].tick(self, dt)
		if folk[i].state in ["gone", "taken"]:
			if folk[i] == counter.guest:
				counter.lost_customer(folk[i])
			folk.remove_at(i)
	omen.tick(self, dt)
	if quiet <= 0.0:
		for b in beings:
			b.tick(self, dt)
	_power(dt)
	_world(dt)
	noises.clear()
	if gen.running:
		noise(Vector2(2.55, 7.5), 9.0 if run.has("muffler") else 18.0)
	if ticks % 30 == 0:
		_trail()
	if t >= float(config.length) and ending == "" and keepers.values().all(func(k: Keeper) -> bool: return k.down <= 0.0):
		_dawn()

func _power(dt: float) -> void:
	for e in gen.tick(dt):
		if e == "generator_stopped":
			tell("gen_stop", Vector2(2.55, 7.5))
	if grid:
		grid_left -= dt
		if grid_left <= 0.0:
			grid = false
			tell("fuse_blows", TownMap.FUSE)

func _world(dt: float) -> void:
	for list: Array in [candles, wards]:
		for i in range(list.size() - 1, -1, -1):
			list[i].left -= dt
			if list[i].left <= 0.0:
				list.remove_at(i)
	_storm -= dt
	if _storm <= 0.0:
		_storm = rng.randf_range(45.0, 80.0) * sky.storm
		tell("lightning", Vector2.ZERO, {near = rng.randf() < 0.4})
		if grid and rng.randf() < sky.blow:
			grid = false
			tell("fuse_blows", TownMap.FUSE)
		if rng.randf() < 0.22 and cams_ok.has(true) and run.has("cctv"):
			var i := rng.randi_range(0, 3)
			if cams_ok[i]:
				cams_ok[i] = false
				tell("cam_breaks", Vector2(TownMap.CAMS[i].fix), {cam = i})
	if not delivery.is_empty():
		delivery.left -= dt
		if delivery.left <= 0.0:
			trust(delivery.who, -1)
			tell("delivery_late", TownMap.HOUSES[delivery.home].door, {who = delivery.who})
			delivery = {}
	elif config.get("deliveries", 0) > 0:
		_next_delivery -= dt
		if _next_delivery <= 0.0 and t < float(config.length) - 60.0:
			_next_delivery = float(config.deliveries) * rng.randf_range(0.8, 1.3)
			var homes := folk.filter(func(f: Folk) -> bool: return f.at_home() and not f.fake and f.home != 9)
			if not homes.is_empty():
				var f: Folk = homes[rng.randi_range(0, homes.size() - 1)]
				var item: String = Items.ALL.keys()[rng.randi_range(0, Items.ALL.size() - 1)]
				if int(run.stock[item]) > 0:
					delivery = {who = f.person, home = f.home, item = item, left = 75.0 + TownMap.HOUSES[f.home].door.length() * 0.8}
					tell("delivery", TownMap.HOUSES[f.home].door, delivery.duplicate())

func _trail() -> void:
	var row: Array = []
	for k: Keeper in keepers.values():
		row.append([0, k.id, snappedf(k.pos.x, 0.1), snappedf(k.pos.y, 0.1)])
		var z := TownMap.zone(k.pos)
		if z != "tindahan":
			run.habits.zones[z] = float(run.habits.zones.get(z, 0.0)) + 0.02
	for b in beings:
		if b.hunting:
			row.append([1, b.kind, snappedf(b.pos.x, 0.1), snappedf(b.pos.y, 0.1)])
	trails.append(row)

func _dawn() -> void:
	var met := earned >= int(config.quota)
	if not met:
		tell("quota_missed", TownMap.WAKE)
		run.candles -= 1
		mistakes += 1
		run.add("harm", {how = "quota"})
		if run.candles <= 0 or earned < run.needed(int(config.quota)):
			finish("quota")
			return
	var clean := mistakes == 0
	# A dawn the store paid for relights a candle, and a night without a mistake relights two.
	if met:
		run.candles = mini(run.candles + (2 if clean else 1), run.max_candles())
	run.add("night_end", {candles = run.candles if met else 0, flawless = clean and met})
	for tell_id: String in fails:
		run.habits["fail_" + tell_id] = int(run.habits.get("fail_" + tell_id, 0)) + int(fails[tell_id])
	finish("dawn")

func finish(cause: String) -> void:
	if ending == "":
		ending = cause
		tell("end", TownMap.WAKE, {cause = cause})

# --- facts others ask about

func sight(a: Vector2, b: Vector2, stop := 0.0) -> bool:
	return map.sight(a, b, shut, stop)

func is_lit(p: Vector2) -> bool:
	if TownMap.in_store(p):
		return powered()
	if grid:
		for l in TownMap.LAMPS:
			if l.distance_squared_to(p) < TownMap.LAMP_REACH * TownMap.LAMP_REACH:
				return true
	for c in candles:
		if (c.pos as Vector2).distance_squared_to(p) < LANTERN * LANTERN * 0.4:
			return true
	return false

func powered() -> bool:
	return grid or gen.running

## True when nothing can walk into the store.
func shut_out() -> bool:
	return not open[0] and bars[0] > 0 or not open[1] and bars[1] > 0

func door_shut(i: int) -> bool:
	return not open[i]

func door_between(a: Vector2, b: Vector2) -> int:
	var ahead := a + (b - a).limit_length(0.75)
	for i in open.size():
		if not open[i] and TownMap.crosses((TownMap.DOORS[i].rect as Rect2).grow(0.12), a, ahead):
			return i
	return -1

func set_door(i: int, value: bool, at: Vector2) -> void:
	open[i] = value
	refresh_doors()
	tell("door_open" if value else "door_shut", (TownMap.DOORS[i].rect as Rect2).get_center(), {door = i})
	noise(at, 5.0)

func refresh_doors() -> void:
	shut.clear()
	for i in open.size():
		if not open[i]:
			shut.append(TownMap.DOORS[i].rect)
	if counter and not counter.shutter_open():
		shut.append(TownMap.SHUT_WINDOW)

func folk_named(id: String) -> Folk:
	for f in folk:
		if f.person == id and not f.fake:
			return f
	return null

func anyone_holds(item: String) -> bool:
	return keepers.values().any(func(k: Keeper) -> bool: return k.count(item) > 0)

func permit(b: Being) -> bool:
	if calm > 0.0 or quiet > 0.0:
		return false
	var n := 0
	for x in beings:
		if x != b and x.hunting:
			n += 1
	return n < int(config.get("hunters", 1))

# --- consequences

func tell(kind: String, at: Vector2, data := {}, to := -1) -> void:
	events.append({k = kind, x = at.x, z = at.y, d = data, to = to})

func noise(at: Vector2, radius: float, by := -1) -> void:
	noises.append({pos = at, r = radius * sky.noise, by = by})

func score(kind: String, extra := {}, k: Keeper = null) -> void:
	var e: Dictionary = extra.duplicate()
	if k:
		e.by = k.id
	e.x = snappedf(k.pos.x, 0.1) if k else 0.0
	e.z = snappedf(k.pos.y, 0.1) if k else 0.0
	var gained := run.add(kind, e)
	tell("points", Vector2.ZERO, {why = kind, n = gained})

func stat(key: String) -> void:
	tally[key] = int(tally.get(key, 0)) + 1

func slip() -> void:
	mistakes += 1

func earn(n: int) -> void:
	earned += n
	run.earn(n)

func trust(id: String, n: int) -> void:
	run.trust_add(id, n)

func set_heat(at: Vector2) -> void:
	var z := TownMap.zone(at)
	run.habits.zones[z] = float(run.habits.zones.get(z, 0.0)) + 0.1

## After a loss the rest lock themselves in, except on the last night. Grief should teach, not cascade.
func can_take() -> bool:
	return bool(config.get("folk_prey", true)) and int(tally.get("taken", 0)) < (2 if config.get("finale", false) else 1)

func alarm(k: Keeper) -> void:
	for b in beings:
		if b is AswangBeing:
			(b as AswangBeing).called(self, k)

func guest_refused(puppet: int) -> void:
	if puppet > 0 and hunter:
		hunter.refused(self)
		return
	for b in beings:
		if b is AswangBeing:
			(b as AswangBeing).guest_leaves(self, true)

func take_folk(id: String, how: String) -> void:
	var f := folk_named(id)
	if not f:
		return
	f.state = "taken"
	mistakes += 1
	stat("taken")
	run.lose(id)
	score("folk_lost", {who = id, how = how})
	tell("folk_taken", f.pos, {who = id, how = how})
	if run.lost.size() >= TownRun.MAX_LOST:
		finish("alone")

## Something reached a keeper. Alone, a candle goes at once. In a pair, the other has time to pull them up.
func hurt(k: Keeper, how: String, by: Being = null, puppet := 0) -> void:
	if not k.active() or k.safe > 0.0 or ending != "":
		return
	k.down_how = how
	k.down = DOWN_SOLO if not _has_mate(k) else DOWN_TEAM
	k.watching = -1
	if k.hide >= 0:
		run.habits.hides[str(k.hide)] = float(run.habits.hides.get(str(k.hide), 0.0)) + 1.0
	k.hide = -1
	k.light = false
	calm = 12.0
	mistakes += 1
	stat("harms")
	tell("caught", k.pos, {how = how, who = k.id, kind = by.kind if by else "window"})
	if puppet > 0 and hunter:
		hunter.fed(self)
	for b in beings:
		if b.hunting and b != by:
			b.hunting = false
			b.set_state("rest", 14.0)

func _has_mate(k: Keeper) -> bool:
	return keepers.values().any(func(x: Keeper) -> bool: return x != k and x.active())

func _lie_down(k: Keeper, dt: float) -> void:
	k.vel = Vector2.ZERO
	k.down -= dt
	if k.down > DOWN_SOLO and not _has_mate(k):
		k.down = DOWN_SOLO
	if k.down > 0.0:
		return
	k.down = 0.0
	if not k.bag.is_empty():
		packs.append({pos = k.pos, bag = k.bag.duplicate(true)})
		while packs.size() > 6:
			packs.pop_front()
		k.bag.clear()
	# In the campaign, the first time each thing catches you it only teaches.
	var mercy: bool = run.mode == "town" and not "isang_kandila" in run.mods and not run.flags.has("taught_" + k.down_how)
	mercy = mercy or "may_gabay" in run.mods and run.max_candles() > 1 and int(tally.harms) % 2 == 1
	if mercy:
		run.flags["taught_" + k.down_how] = true
		score("harm", {how = k.down_how, mercy = true}, k)
	else:
		run.candles -= 1
		score("harm", {how = k.down_how}, k)
	k.pos = TownMap.WAKE
	k.jump += 1
	k.safe = 5.0
	k.battery = maxf(k.battery, 0.3)
	k.breath = 1.0
	tell("wake", k.pos, {how = k.down_how, mercy = mercy}, k.id)
	if run.candles <= 0:
		finish("tatlo" if k.down_how in ["sold", "waited"] else k.down_how)

# --- what a keeper can do

func _act(k: Keeper, c: Cmd, dt: float) -> void:
	if c.has(Cmd.REFUSE) and k.hide < 0:
		if not k.refused:
			k.refuse_hold += dt / 0.38
			if k.refuse_hold >= 1.0:
				k.refused = true
				k.refuse_hold = 0.0
				if TownMap.in_store(k.pos) and k.pos.y < 2.4 and k.angle_to(Vector3(0, 1.4, -0.4)) < 60.0:
					counter.refuse(k)
				else:
					tell("too_far", k.pos, {}, k.id)
	else:
		k.refused = false
		k.refuse_hold = 0.0
	if c.has(Cmd.APPLY) and k.hide < 0 and k.watching < 0:
		_apply(k)
	if c.has(Cmd.DROP) and k.held() != "":
		packs.append({pos = k.pos + Vector2(-sin(k.yaw), -cos(k.yaw)) * 0.4, bag = [k.bag[k.slot]]})
		k.bag.remove_at(k.slot)
		tell("putdown", k.pos)
	if c.has(Cmd.USE):
		if k.hide >= 0:
			_unhide(k)
		elif k.watching >= 0:
			k.watching = (k.watching + 1) % 4
		elif c.target != Cmd.NONE:
			_use(k, c.target)

func _unhide(k: Keeper) -> void:
	k.pos = TownMap.HIDES[k.hide].out
	k.hide = -1
	k.jump += 1
	tell("rustle", k.pos)

## Where a target is right now, and how far it can be reached. Empty when it does not exist.
func target(id: int) -> Dictionary:
	if id < map.targets.size():
		return map.targets[id]
	if id >= MATE_ID:
		var m: Keeper = keepers.get(id - MATE_ID)
		return {id = id, kind = "mate", key = str(id - MATE_ID), at = Vector3(m.pos.x, 0.6, m.pos.y), reach = 2.2} if m and m.down > 0.0 else {}
	if id >= PACK_ID:
		var i := id - PACK_ID
		return {id = id, kind = "pack", key = str(i), at = Vector3(packs[i].pos.x, 0.15, packs[i].pos.y), reach = 2.3} if i < packs.size() else {}
	var f := id - FOLK_ID
	if f >= 0 and f < folk.size() and folk[f].state in ["going", "staying", "back"]:
		return {id = id, kind = "folk", key = folk[f].person, at = Vector3(folk[f].pos.x, 1.35, folk[f].pos.y), reach = 2.4}
	return {}

func _use(k: Keeper, id: int) -> void:
	var g := target(id)
	if g.is_empty():
		return
	var at: Vector3 = g.at
	var flat := Vector2(at.x, at.z)
	# The client says what it aimed at. The authority decides whether that was possible.
	if k.pos.distance_to(flat) > float(g.reach) + 0.35 or k.pos.distance_to(flat) > 0.7 and k.angle_to(at) > 38.0:
		return
	if g.kind not in ["window", "door", "hide", "home"] and not sight(k.pos, flat, 1.3 if g.kind in ["well", "altar", "desk", "tree"] else 0.75):
		return
	var i := int(g.key) if (g.key as String).is_valid_int() else 0
	match g.kind:
		"shelf":
			if k.held() == g.key and int(run.stock[g.key]) < Items.ALL[g.key].stock:
				k.take(g.key)
				run.stock[g.key] += 1
				tell("putdown", flat, {item = g.key})
			elif int(run.stock[g.key]) > 0 and k.give(g.key):
				run.stock[g.key] -= 1
				tell("take", flat, {item = g.key})
			else:
				tell("no", flat, {}, k.id)
		"gear":
			if k.held() == g.key and int(k.bag[k.slot][1]) == Gear.TOOLS[g.key].uses:
				k.take(g.key)
				run.gear[g.key] += 1
				tell("putdown", flat)
			elif int(run.gear.get(g.key, 0)) > 0 and k.give(g.key, Gear.TOOLS[g.key].uses):
				run.gear[g.key] -= 1
				tell("take", flat, {item = g.key})
			else:
				tell("no", flat, {}, k.id)
		"window":
			if not TownMap.in_store(k.pos):
				return
			if counter.want_shut:
				counter.raise()
			elif counter.phase == TownCounter.Phase.WAITING:
				counter.hand(k)
		"gen":
			var r := gen.work_cord()
			if r != "no":
				tell("cord_" + r, flat)
				if r == "start":
					noise(flat, 14.0)
		"fuel":
			if gen.refuel():
				tell("refuel", flat)
		"cctv":
			if run.has("cctv") and powered():
				k.watching = 0
				tell("click", flat)
			else:
				tell("no_power" if run.has("cctv") else "no_cctv", flat, {}, k.id)
		"fuse":
			if grid:
				return
			if not k.take("piyus"):
				tell("need", flat, {item = "piyus"}, k.id)
				return
			grid = true
			grid_left = rng.randf_range(85.0, 115.0) * (1.5 if run.has("poste") else 1.0) + (20.0 if int(run.trust.get("dado", 0)) >= 2 else 0.0)
			score("repaired", {}, k)
			tell("grid_on", flat)
		"bell":
			if bell_left <= 0:
				tell("no", flat, {}, k.id)
				return
			bell_left -= 1
			quiet = 18.0
			tell("church_bell", flat)
			for b in beings:
				if b.hunting:
					b.set_state("rest", 20.0)
		"altar", "desk", "well":
			_rite(k, g.kind)
		"door":
			if bars[i] > 0:
				bars[i] = 0
				k.give("tabla")
				tell("unbar", flat)
			else:
				set_door(i, not open[i], flat)
		"hide":
			for x: Keeper in keepers.values():
				if x.hide == i:
					return
			k.hide = i
			k.pos = TownMap.HIDES[i].at
			k.jump += 1
			k.light = false
			run.habits.hides[str(i)] = float(run.habits.hides.get(str(i), 0.0)) + 0.34
			tell("rustle", flat)
		"home":
			if not delivery.is_empty() and delivery.home == i and k.take(delivery.item):
				earn(int(Items.ALL[delivery.item].price * 2.5) + 10)
				score("delivered", {who = delivery.who}, k)
				trust(delivery.who, 2)
				tell("delivered", flat, {who = delivery.who})
				_gratitude(k, delivery.who)
				delivery = {}
			else:
				tell("knock_home", flat, {home = i})
		"tree":
			for b in beings:
				if b is KapreBeing and (b as KapreBeing).tree == i and not (b as KapreBeing).friend:
					if k.take("tabako"):
						(b as KapreBeing).offer(self, k)
					else:
						tell("need", flat, {item = "tabako"}, k.id)
		"legs":
			for b in beings:
				if b is ManananggalBeing and (b as ManananggalBeing).legs == i and not b.gone:
					if k.take("asin"):
						(b as ManananggalBeing).salted(self, k)
					else:
						tell("need", flat, {item = "asin"}, k.id)
		"cam":
			if not cams_ok[i]:
				cams_ok[i] = true
				score("repaired", {}, k)
				tell("cam_fixed", flat, {cam = i})
		"site":
			if sites.has(i):
				var note: String = sites[i]
				sites.erase(i)
				if not note in run.notes:
					run.notes.append(note)
				score("evidence", {id = note}, k)
				tell("note", flat, {id = note})
		"folk":
			var f := folk[id - FOLK_ID]
			if f.spoke <= 0.0 and not f.fake:
				f.spoke = 6.0
				tell("chat", f.pos, {who = f.person, trust = int(run.trust.get(f.person, 0))})
		"pack":
			var p := packs[i]
			while not p.bag.is_empty() and k.bag.size() < k.slots:
				k.bag.append(p.bag.pop_front())
			if p.bag.is_empty():
				packs.remove_at(i)
			tell("take", flat)
		"mate":
			var m: Keeper = keepers[int(g.key)]
			m.down = 0.0
			m.safe = 3.0
			score("saved", {who = "mate"}, k)
			tell("revived", m.pos, {who = m.id})

## People who trust you give what they can.
func _gratitude(k: Keeper, who: String) -> void:
	if int(run.trust.get(who, 0)) < 2:
		return
	var gift: String = {"berto": "tabla", "nena": "asin", "dado": "piyus", "ising": "kandila", "joy": "baterya", "kap": "pagi", "boyet": "tabako", "totoy": "baterya", "tess": "asin"}.get(who, "")
	if gift != "" and k.give(gift, 1):
		tell("gift", k.pos, {who = who, item = gift}, k.id)

## Story acts on the last nights. TownStory decides what they mean.
func _rite(k: Keeper, place: String) -> void:
	var r := TownStory.act(run, config, place, k)
	if r.is_empty():
		return
	if r.get("take", "") != "":
		k.take(r.take)
	if r.has("flag"):
		run.flags[r.flag] = true
		score("evidence", {id = r.flag}, k)
	tell("rite", k.pos, {id = r.say})
	if r.get("quiet", 0.0) > 0.0:
		quiet = r.quiet

func _apply(k: Keeper) -> void:
	var item := k.held()
	match item:
		"baterya":
			k.battery = 1.0
			k.take(item)
			tell("battery_in", k.pos, {}, k.id)
		"kandila":
			var at := map.slide(k.pos, k.pos + Vector2(-sin(k.yaw), -cos(k.yaw)) * 0.7 - k.pos, 0.1, shut)
			candles.append({pos = at, left = 80.0})
			k.take(item)
			tell("candle", at)
		"asin":
			k.take(item)
			tell("salt", k.pos)
			if hunter and hunter.struck(self, "asin", k):
				return
			for b in beings:
				if _in_front(k, b.pos, 4.2, 42.0) and b.struck(self, "asin", k):
					score("warded", {how = "asin"}, k)
					return
			wards.append({pos = k.pos + Vector2(-sin(k.yaw), -cos(k.yaw)) * 0.8, left = 110.0})
		"pagi":
			tell("whip", k.pos)
			noise(k.pos, 7.0)
			var hit: bool = hunter != null and hunter.struck(self, "pagi", k)
			for b in beings:
				if not hit and _in_front(k, b.pos, 2.9, 60.0) and b.struck(self, "pagi", k):
					hit = true
			if hit:
				tell("whip_hit", k.pos)
				if k.wear():
					tell("tool_breaks", k.pos, {item = "pagi"}, k.id)
		"tabla":
			for i in TownMap.DOORS.size():
				var c := (TownMap.DOORS[i].rect as Rect2).get_center()
				if c.distance_to(k.pos) < 2.0:
					if bars[i] > 0:
						continue
					k.take(item)
					if open[i]:
						set_door(i, false, c)
					bars[i] = 3 + (2 if run.has("trangka") else 0)
					tell("bar", c, {door = i})
					noise(c, 8.0)
					return
			tell("no_door", k.pos, {}, k.id)
		_:
			tell("no_use", k.pos, {}, k.id)

func _in_front(k: Keeper, at: Vector2, reach: float, angle: float) -> bool:
	var d := at - k.pos
	return d.length() < 0.8 or d.length() < reach and rad_to_deg(absf(angle_difference(k.yaw, atan2(-d.x, -d.y)))) < angle and sight(k.pos, at)

func break_ward(i: int) -> void:
	wards.remove_at(i)

func batter(i: int) -> void:
	bars[i] -= 1
	var at := (TownMap.DOORS[i].rect as Rect2).get_center()
	tell("pound", at, {n = 1, door = i})
	if bars[i] <= 0:
		bars[i] = 0
		open[i] = true
		refresh_doors()
		tell("door_breaks", at, {door = i})

## A short digest of the whole state. Two runs that agree here took the same path.
func digest() -> int:
	var parts: Array = [ticks, run.score(), run.candles, run.pesos, earned, rng.state, omen.state, snappedf(omen.pos.x, 0.001), snappedf(omen.pos.y, 0.001)]
	for k: Keeper in keepers.values():
		parts.append_array([snappedf(k.pos.x, 0.001), snappedf(k.pos.y, 0.001), k.battery, k.bag])
	for b in beings:
		parts.append_array([b.kind, b.state, snappedf(b.pos.x, 0.001), snappedf(b.pos.y, 0.001)])
	return hash(parts)
