class_name Battle
extends RefCounted
## One night of the watch: the only place where rules are applied. Advances in fixed ticks from the Intents of its
## fighters and says what happened through `events`. Draws nothing, plays nothing, reads no clock and no file.

const TICK := 1.0 / 60.0
const LAMP := 100.0
const HOME := Vector2(0.0, 3.9)
const RECALL_COST := 16.0            ## Lamp light spent to bring someone back the first time,
const RECALL_MORE := 7.0             ## and this much more each time after, except on the gentle level.
const FEED_RATE := 3.0               ## However many are at the lamp, it takes half a minute to put out. Time enough to come back.
const GAS_LIGHT := 9.0
const POT_REST := 11.0               ## Seconds before the same pot frightens it again.
const SERVE_AT := Vector2(0.0, 0.95)

var config := {}
var level := "tanod"
var night := 0
var rng := RandomNumberGenerator.new()
var field: Field
var t := 0.0
var phase := "dusk"                  ## dusk, night, boss
var over := ""                       ## "", "won" or "dark"
var over_t := 0.0
var fighters := {}
var beasts: Array[Beast] = []
var shots: Array[Dictionary] = []
var fires: Array[Dictionary] = []
var pits: Array[Dictionary] = []      ## Ground about to break open: {at, r, left, long, from, blow}.
var builds := {}
var nests: Array[Dictionary] = []
var piles: Array[Dictionary] = []
var drops: Array[Dictionary] = []
var customer := {}                   ## Someone at the window, wanting something.
var tabako_left := false             ## Only where there is somebody to give it to.
var bell_left := true
var pots: Array[Dictionary] = []      ## Things that make a noise: {at, rest}. Only where something in the sky fears it.
var lamp := LAMP
var boss: Beast
var director := Director.new()
var memory := {guard = 0.0, dodge = 0.0, ranged = 0.0, melee = 0.0, traps = 0.0, mash = 0.0}
var learned := {}
var events: Array[Dictionary] = []
var blessed := false
var hurt_scale := 1.0
var wind_scale := 1.0
var feed_scale := 1.0
var tokens := 2
var recall_time := 5.0
var tally := {nests = 0, lamp_low = LAMP, sales = 0, killed = {}, dusk = 0.0, boss_t = 0.0, half = false, friend = false, bosses = 0}
var _ids := 0
var _claims := {}                    ## Beast id to the fighter whose attention it has.
var _next_blow := 0.0
var _feed_room := 6.0

func _init(night_: int, level_: String, seed_: int, crew: Array = [1], settings := {}) -> void:
	night = night_
	level = level_
	rng.seed = seed_
	config = settings if not settings.is_empty() else WatchNights.NIGHTS[night]
	var l: Dictionary = WatchNights.LEVELS[level]
	hurt_scale = l.hurt
	wind_scale = l.wind
	feed_scale = l.feed
	tokens = l.tokens
	field = Field.take()
	for id: int in crew:
		var f := Fighter.new()
		f.battle = self
		f.id = id
		f.pos = HOME + Vector2(-0.7 * (id - 1), 0)
		fighters[id] = f
	for n: Dictionary in config.nests:
		var at := Vector2.ZERO
		for s in Field.NESTS:
			if s.id == n.id:
				at = field.near(s.at)
		nests.append({id = n.id, at = at, hp = 380.0, most = 380.0, broods = 0, stock = float(n.stock), wards = n.wards.duplicate(), keeper = n.get("keeper", ""), woken = false, dead = false, calm = 0.0})
	for p: Dictionary in WatchNights.PILES:
		piles.append({at = field.near(p.at), has = p.has.duplicate(), taken = false})
	if config.get("pots", false):
		for p: Vector2 in WatchNights.POTS:
			pots.append({at = field.near(p), rest = 0.0})
	for l_: Array in config.get("lurkers", WatchNights.LURKERS):
		var b := spawn(l_[0], field.near(l_[1]), "guard", -1)
		b.go("lie")
	for i in nests.size():
		if nests[i].keeper == "kapre":
			tabako_left = true
			var k: Giant = spawn("kapre", field.near(TownMap.TREES[0] + Vector2(0, 2.6)), "guard", i)
			k.seated = true
			k.go("lie")
	director.begin(self)

func tell(k: String, at: Vector2, d := {}) -> void:
	events.append({k = k, x = at.x, z = at.y, d = d})

func take_events() -> Array[Dictionary]:
	var out := events
	events = []
	return out

# --- the clockwork

func step(intents: Dictionary) -> void:
	t += TICK
	if over != "":
		over_t += TICK
	for id: int in fighters:
		(fighters[id] as Fighter).step(intents.get(id, Intent.new()), TICK)
	_light()
	_feed_room = minf(6.0, _feed_room + FEED_RATE * feed_scale * (0.5 if phase == "boss" else 1.0) * TICK)
	for b: Beast in beasts.duplicate():
		if b.hp > 0.0:
			b.step(TICK)
	_fly()
	_erupt()
	_burn()
	_traps()
	_nests()
	_pick_up()
	_trade()
	for p: Dictionary in pots:
		p.rest = maxf(0.0, p.rest - TICK)
	if over != "":
		return
	match phase:
		"dusk":
			if t >= config.dusk:
				fall_dark()
		_:
			dim(config.drain * press() * (Serpent.THIRST if moonless() else 1.0) * TICK, null)
	director.step(TICK)
	for id: int in builds.keys():
		var b: Dictionary = builds[id]
		if b.has("life"):
			b.life -= TICK
			if b.life <= 0.0:
				_unbuild(b)

## In the night without a morning the dark leans on the lamp a little harder with every minute and every nest.
func press() -> float:
	return 1.0 + 0.11 * (t - tally.dusk) / 60.0 + 0.055 * tally.nests if config.get("endless", false) else 1.0

func fall_dark() -> void:
	if phase != "dusk":
		return
	phase = "night"
	tally.dusk = t
	customer = {}
	tell("dark", Field.LAMP)

func call_boss(rung := false) -> void:
	if boss or over != "":
		return
	if phase == "dusk":
		fall_dark()
	phase = "boss"
	var kinds: Array = config.get("bosses", [config.boss])
	boss = spawn(kinds[tally.bosses % kinds.size()], Field.PLAZA, "hunt", -1)
	var living := living_nests()
	if config.get("endless", false):
		boss.most *= minf(0.50 + 0.14 * tally.bosses, 1.2)
	boss.most *= (1.0 + 0.10 * living) * (1.0 + 0.55 * (fighters.size() - 1))
	boss.hp = boss.most
	tally.boss_t = t
	tell("boss", boss.pos, {rung = rung, living = living, kind = boss.kind})
	if boss is Weaver:
		(boss as Weaver).arrive()
	elif boss is Serpent:
		(boss as Serpent).arrive()
		if rung:
			(boss as Serpent).hear(1.0)

## The moon is in its throat, and the lamp is the last light there is.
func moonless() -> bool:
	return boss is Serpent and boss.hp > 0.0 and (boss as Serpent).stage == 3

func dim(by: float, from: Beast) -> void:
	if over != "" or by <= 0.0:
		return
	if from:
		by = minf(by, _feed_room)
		if by <= 0.05:
			return
		_feed_room -= by
		tell("dim", Field.LAMP, {n = by, kind = from.kind})
	lamp -= by
	tally.lamp_low = clampf(lamp, 0.0, tally.lamp_low)
	if lamp <= 0.0:
		lamp = 0.0
		_end("dark")

func brighten(by: float) -> void:
	lamp = minf(LAMP, lamp + by)

func _end(how: String) -> void:
	if over == "":
		over = how
		tell("end", Field.LAMP, {how = how})

## What the next fall costs. Someone who keeps falling is running the lamp dry.
func recall_cost(f: Fighter, before := -1) -> float:
	return RECALL_COST + (RECALL_MORE * mini(before if before >= 0 else f.tally.falls, 3) if level != "madali" else 0.0)

func fallen(f: Fighter) -> void:
	for b: Beast in beasts:
		if b.prey and not b.prey.alive():
			release(b)
	dim(recall_cost(f, f.tally.falls - 1), null)

func recall(f: Fighter) -> void:
	if over != "":
		return
	f.hp = f.most * 0.75
	f.stamina = Fighter.STAMINA
	f.pos = HOME
	f.vel = Vector2.ZERO
	f.shove = Vector2.ZERO
	f.act = ""
	f.act_t = 0.0
	f.flasks = maxi(f.flasks, 1)
	f.loaded = true
	# Whatever followed you home gives you a moment.
	for b: Beast in beasts:
		if b.pos.distance_to(HOME) < 5.0 and b.hp > 0.0 and b != boss:
			b.harm(4.0, "liwanag", 40.0, HOME, null)
	tell("recall", f.pos, {who = f.id})

# --- turns: a few may press the attack at once, the others wait for an opening

func ask(b: Beast) -> bool:
	var used := 0
	for id: int in _claims:
		if _claims[id][0] == b.prey.id and id != b.id:
			used += _claims[id][1]
	var limit := tokens + (1 if phase == "boss" and tokens > 1 else 0)
	if used + int(b.spec.token) > maxi(limit, int(b.spec.token) if used == 0 else 0) or t < _next_blow and b != boss:
		return false
	_claims[b.id] = [b.prey.id, int(b.spec.token)]
	_next_blow = t + 0.42
	return true

func release(b: Beast) -> void:
	_claims.erase(b.id)

## Where in the arc behind the prey this one should stand, so a pack spreads out.
func fan(b: Beast) -> float:
	var i := 0
	for o: Beast in beasts:
		if o == b:
			break
		if o.prey == b.prey and o.state in ["circle", "close"]:
			i += 1
	return 0.25 + 0.75 * i

func company(b: Beast) -> int:
	var n := 0
	for o: Beast in beasts:
		if o != b and o.hp > 0.0 and o.prey and o.prey == b.prey and o.state != "flee":
			n += 1
	return n

func habit(what: String) -> float:
	## 0..1, how much of the recent fighting looked like this.
	if what == "mash":
		return clampf(memory.mash / 14.0, 0.0, 1.0)
	var sum: float = memory.guard + memory.dodge + memory.ranged + memory.melee * 0.5 + 6.0
	return clampf(memory[what] * 2.0 / sum, 0.0, 1.0)

func foe_near(at: Vector2, reach: float) -> Beast:
	var best: Beast = null
	for b: Beast in beasts:
		if b.hp > 0.0 and not b.ally and b.y < 1.5 and b.state != "lie":
			var d := b.pos.distance_to(at)
			if d < reach and (best == null or d < best.pos.distance_to(at)):
				best = b
	return best

func ally_post(_b: Beast) -> Vector2:
	return Vector2(3.4, -3.2)

func nearest_nest(at: Vector2) -> int:
	var best := -1
	for i in nests.size():
		if not nests[i].dead and (best < 0 or nests[i].at.distance_to(at) < nests[best].at.distance_to(at)):
			best = i
	return best

func living_nests() -> int:
	return nests.filter(func(n: Dictionary) -> bool: return not n.dead).size()

# --- blows

func spawn(kind: String, at: Vector2, role: String, nest: int) -> Beast:
	var b := Beast.make(kind)
	_ids += 1
	b.id = _ids
	b.battle = self
	b.pos = at
	b.role = role
	b.nest = nest
	b.side = 1.0 if _ids % 2 else -1.0
	b.face = rng.randf() * TAU
	b._think = rng.randf() * Beast.THINK
	beasts.append(b)
	return b

func summon(by: Beast, kind := "tiyanak") -> void:
	tell("summon", by.pos, {who = by.id, kind = kind})
	for i in 2 + fighters.size() - 1:
		var b := spawn(kind, field.near(by.pos + Vector2.from_angle(rng.randf() * TAU) * 4.0), "hunt", -1)
		b.go("circle")

# --- shared nights

## Somebody's connection dropped: they stand aside, unhurt, until they return.
func leave(id: int) -> Fighter:
	var f: Fighter = fighters.get(id)
	fighters.erase(id)
	for b: Beast in beasts:
		if b.prey == f:
			release(b)
			b.prey = null
	return f

func arrive(f: Fighter) -> void:
	if not f:
		return
	fighters[f.id] = f
	if f.down <= 0.0:
		f.pos = HOME
		f.vel = Vector2.ZERO
	tell("arrive", f.pos, {who = f.id})

## A race ends for the one still playing: "ahead" or "behind".
func concede(how: String) -> void:
	_end(how)

func remove(b: Beast) -> void:
	release(b)
	beasts.erase(b)

## A melee sweep, tested every tick it is live. Reaches in three dimensions, so aim matters for things in the air.
func blow(f: Fighter) -> void:
	var m := f.move
	var from := f.eye() - Vector3(0, 0.25, 0)
	var aim := f.aim()
	for b: Beast in beasts:
		if b.hp <= 0.0 or b in f.hit_already or b.ally:
			continue
		var at := Vector3(b.pos.x, clampf(from.y, b.y + 0.1, b.y + float(b.spec.high)), b.pos.y)
		var to := at - from
		var flat := Vector2(to.x, to.z).length() - b.radius
		if Vector2(maxf(flat, 0.0), to.y).length() > m.reach or b.y > 1.0 and absf(to.y) > 1.7:
			continue
		var dir := Vector2(to.x, to.z).normalized()
		var off := rad_to_deg(absf(f.facing().angle_to(dir))) if flat > 0.15 else 0.0
		var wide := rad_to_deg(atan2(b.radius, maxf(flat + b.radius, 0.3)))
		if off - wide > m.arc or b.y > 1.0 and aim.y < 0.05:
			continue
		if not field.sight(f.pos, b.pos, [], b.radius):
			continue
		f.hit_already.append(b)
		_cut(f, b)
	if boss is Serpent:
		_scrape(f, m)
	for s: Dictionary in shots.duplicate():
		if s.has("seek") and s.by == 0:
			var to: Vector3 = s.at - from
			if to.length() < m.reach + 0.2 and absf(f.facing().angle_to(Vector2(to.x, to.z))) < 1.1:
				shots.erase(s)
				tell("swat", Vector2(s.at.x, s.at.z), {who = f.id, y = s.at.y})
	for n: Dictionary in nests:
		if not n.dead and not n in f.hit_already:
			var d: Vector2 = n.at - f.pos
			if d.length() - 0.7 < m.reach and absf(f.facing().angle_to(d)) < 0.9:
				f.hit_already.append(n)
				gnaw(n, m.dmg * _edge(f), f, f.arms().type)

## A blow at the serpent's body away from its belly: the scales take most of it.
func _scrape(f: Fighter, m: Dictionary) -> void:
	var s := boss as Serpent
	if s in f.hit_already or s.belly in f.hit_already or s.hp <= 0.0:
		return
	for c: Vector3 in s.coil:
		var d := Vector2(c.x, c.z) - f.pos
		if c.y < 1.2 and d.length() - 0.4 < m.reach and rad_to_deg(absf(f.facing().angle_to(d))) < m.arc + 8.0:
			f.hit_already.append(s)
			s.harm(m.dmg * _edge(f) * 0.35, f.arms().type, 0.0, f.pos, f)
			f.tally.landed += 1
			tell("scales", Vector2(c.x, c.z), {who = s.id, by = f.id})
			return

func _edge(f: Fighter) -> float:
	var k := f.kit("blade")
	if "talas1" in f.bench: k += 0.18
	if "talas2" in f.bench: k += 0.22
	if f.has("init") and f.hp < 45.0: k += 0.35
	return k

func _cut(f: Fighter, b: Beast) -> void:
	var m := f.move
	var dmg: float = m.dmg * _edge(f)
	var type: String = f.arms().type
	var crit := 1.0
	if b.open():
		crit = 2.0
	elif b.facing().dot((b.pos - f.pos).normalized()) > 0.55 and b.state != "lie":
		crit = 1.5
	if f.focus > 0.0:
		crit = maxf(crit, 1.6)
		f.focus = 0.0
	blessed = "basbas" in f.bench
	_deal(f, b, dmg * crit, type, m.poise, crit)
	blessed = false
	f.tally.landed += 1

## Damage from a fighter, with whatever they have learned on top.
func _deal(f: Fighter, b: Beast, dmg: float, type: String, push: float, crit: float) -> void:
	if f.has("ningas") and b.lit > 0.0:
		dmg *= 1.2
	if "basbas" in f.bench and type in ["talim", "tusok", "latigo"]:
		dmg *= 1.10
	var weak: float = b.spec.weak.get(type, 1.0)
	var n := b.harm(dmg, type, push, f.pos, f)
	if crit > 1.0:
		f.tally.crits += 1
	tell("hit", b.pos, {who = f.id, on = b.id, kind = b.kind, n = n, crit = crit, type = type, weak = weak, dead = b.hp <= 0.0, y = b.y + float(b.spec.high) * 0.6, heavy = push > 40.0})

func slain(b: Beast, by: Fighter, type: String) -> void:
	tally.killed[b.kind] = int(tally.killed.get(b.kind, 0)) + 1
	if by:
		by.tally.kills += 1
	tell("slain", b.pos, {who = b.id, kind = b.kind, type = type, by = by.id if by else 0, y = b.y, face = b.face})
	beasts.erase(b)
	if b.kind == "kalahati":
		tally.half = true
		if boss is Widow:
			(boss as Widow).half_dead()
		return
	if b == boss and config.get("endless", false):
		boss = null
		phase = "night"
		tally.bosses += 1
		for o: Beast in beasts.duplicate():
			if o.kind in ["kalahati", "manika", "larawan", "lunok"]:
				remove(o)
		brighten(30.0)
		for g: Fighter in fighters.values():
			g.flasks = g.cups()
			deal_charms(g)
		tell("boss_dead", b.pos)
		return
	if b == boss:
		for o: Beast in beasts.duplicate():
			if not o.ally:
				remove(o)
		_end("won")
		return
	if rng.randf() < {"manika": 0.0, "santelmo": 0.55, "sigbin": 0.5, "tiyanak": 0.30, "aso": 0.45, "multo": 0.6, "tikbalang": 1.0, "kapre": 1.0}.get(b.kind, 0.4):
		var what: String = {"multo": "asin", "kapre": "gas", "santelmo": "gas"}.get(b.kind, Armory.STUFF[rng.randi() % 4])
		drops.append({id = b.id, at = b.pos, what = what, n = 3 if b.most > 140.0 else 1})

## The strike of a beast, tested while it is live.
func land(b: Beast) -> void:
	var a := b.attack
	if b.ally:
		for o: Beast in beasts:
			if not o.ally and o.hp > 0.0 and not o in b.struck and o.pos.distance_to(b.pos) < float(a.reach) + o.radius:
				b.struck.append(o)
				o.harm(46.0, "bangga", 60.0, b.pos, null)
				tell("hit", o.pos, {who = 0, on = o.id, kind = o.kind, n = 46.0, crit = 1.0, type = "bangga", weak = 1.0, dead = o.hp <= 0.0, y = 1.0, heavy = true})
		return
	for f: Fighter in fighters.values():
		if f in b.struck or not f.alive():
			continue
		var d := f.pos - b.pos
		var l := d.length()
		if l > float(a.reach) + Fighter.RADIUS or b.y > 1.9 or b.y < 1.0 and f.y > 0.6 and a.reach < 1.3:
			continue
		if l > 0.3 and rad_to_deg(absf(b.facing().angle_to(d))) > a.arc:
			continue
		if not field.sight(b.pos, f.pos, [], 0.2):
			continue
		if b.blow == "tili" and field.roofed(f.pos) and b.y > 2.0:
			continue
		var dir := d / l if l > 0.01 else b.facing()
		b.struck.append(f)
		if a.get("line", false) and f.guarding() and f.weapon == "sibat" and f.facing().dot(-dir) > 0.5:
			tell("brace", f.pos, {who = f.id})
			_deal(f, b, 65.0, "tusok", 0.0, 1.5)
			b.stun(2.4, true)
			f.tally.parries += 1
			return
		match f.receive(b, a, dir):
			"parry":
				b.poise = 0.0
				b.stun(1.75 if b.most < 200.0 else 1.45, true)
				return
			"hurt":
				if a.has("sap"):
					f.stamina = maxf(0.0, f.stamina - float(a.sap))
					tell("sapped", f.pos, {who = f.id})
			"block":
				if f.has("tibay"):
					b.harm(2.0, "bangga", 26.0, f.pos, f)

## Something thrown by a beast.
func hurl(b: Beast) -> void:
	if not b.prey:
		return
	if b.attack.throws == "hukay":
		_dig_at(b)
		return
	if b.attack.throws == "kulisap":
		# Slow, and they follow. A swing clears them out of the air.
		for i in 3 if b == boss else 2:
			var out := b.facing().rotated((i - 1) * 0.55 if b == boss else (i - 0.5) * 0.6)
			_shoot({kind = "kulisap", from = b, by = 0, at = Vector3(b.pos.x + out.x * 0.5, 1.35, b.pos.y + out.y * 0.5), v = Vector3(out.x, 0.10, out.y) * SWARM, g = 0.0, dmg = b.attack.dmg, blow = b.attack, seek = b.prey.id})
		return
	var from := b.center() + Vector3(b.facing().x, 0.8, b.facing().y)
	var to := Vector3(b.prey.pos.x, 1.0, b.prey.pos.y) + Vector3(b.prey.vel.x, 0, b.prey.vel.y) * 0.45
	var flat := Vector2(to.x - from.x, to.z - from.z).length()
	var time := maxf(0.35, flat / (15.0 if b.attack.throws == "bato" else 13.0))
	var v := (to - from) / time + Vector3(0, 4.9 * time, 0)
	for wide: float in ([-0.17, 0.0, 0.17] if b.attack.throws == "tubig" else [0.0]):
		_shoot({kind = b.attack.throws, from = b, by = 0, at = from, v = v.rotated(Vector3.UP, wide), g = 9.8, dmg = b.attack.dmg, blow = b.attack})

const SWARM := 5.0                   ## Speed of thrown insects: a run outpaces them, a walk does not.

## The ground opens where each fighter stands, and where they are going.
func _dig_at(b: Beast) -> void:
	for f: Fighter in fighters.values():
		if not f.alive() or f.pos.distance_to(b.pos) > 18.0:
			continue
		for i in 3 if b.get("stage") == 3 else 1:
			var at := field.near(f.pos + f.vel * 0.55 * i + (Vector2.from_angle(rng.randf() * TAU) * 1.2 if i else Vector2.ZERO))
			dig(b, at, 0.95 + 0.38 * i)

func dig(b: Beast, at: Vector2, long: float) -> void:
	long *= 1.15 if wind_scale > 1.0 else 1.0
	_ids += 1
	pits.append({id = _ids, at = at, r = 1.75, left = long, long = long, from = b, blow = b.spec.attacks.hukay})
	tell("dig", at, {long = long})

func _erupt() -> void:
	for p: Dictionary in pits.duplicate():
		p.left -= TICK
		if p.left > 0.0:
			continue
		pits.erase(p)
		tell("erupt", p.at, {r = p.r})
		for f: Fighter in fighters.values():
			if p.from and f.alive() and f.pos.distance_to(p.at) < p.r + Fighter.RADIUS * 0.5:
				f.receive(p.from, p.blow, p.at.direction_to(f.pos) if p.at.distance_to(f.pos) > 0.05 else f.facing())

## Fire that nobody threw.
func spill(at: Vector2, r: float, life: float) -> void:
	_ids += 1
	fires.append({id = _ids, at = at, r = r, left = life, by = 0})
	tell("fire", at, {r = r})

# --- from the hands of a fighter

func loose(f: Fighter, draw: float) -> void:
	var r: Dictionary = Armory.RANGED.tirador
	var k := draw * draw
	_shoot({kind = "bala", from = null, by = f.id, at = f.eye() + f.aim() * 0.35 - Vector3(0, 0.06, 0), v = f.aim() * lerpf(r.speed[0], r.speed[1], draw), g = 6.0,
		dmg = lerpf(r.dmg[0], r.dmg[1], k) * (1.0 + (0.18 if "talas1" in f.bench else 0.0)), poise = lerpf(r.poise[0], r.poise[1], k)})
	tell("loose", f.pos, {who = f.id, n = draw})

func blast(f: Fighter) -> void:
	var r: Dictionary = Armory.RANGED.sumpak
	tell("blast", f.pos, {who = f.id})
	var got := {}
	for i: int in r.pellets:
		var dir := f.aim().rotated(Vector3.UP, deg_to_rad(rng.randfn() * r.spread * 0.6)).rotated(Vector3(cos(f.yaw), 0, -sin(f.yaw)), deg_to_rad(rng.randfn() * r.spread * 0.6))
		var hit := _ray(f.eye(), dir, r.range)
		if hit.is_empty():
			continue
		if hit.has("nest"):
			gnaw(hit.nest, r.dmg * 0.6, f, "bala")
			continue
		var b: Beast = hit.beast
		got[b] = got.get(b, 0.0) + r.dmg * (1.0 - 0.5 * hit.d / r.range) * (1.5 if hit.head else 1.0)
	for b: Beast in got:
		_deal(f, b, got[b] * (2.0 if b.open() else 1.0), "bala", r.poise * got[b] / r.dmg, 2.0 if b.open() else 1.0)
	for b: Beast in beasts:                                       # everyone within earshot turns round
		if b.role == "guard" and b.state == "guard" and b.pos.distance_to(f.pos) < 14.0:
			b.angry = 6.0

func _ray(from: Vector3, dir: Vector3, reach: float) -> Dictionary:
	var best := {}
	var far := reach
	for b: Beast in beasts:
		if b.hp <= 0.0 or b.ally:
			continue
		var hit := _through(from, dir, far, b)
		if hit.is_empty() or not field.sight(Vector2(from.x, from.z), b.pos, [], b.radius) and b.y < 2.0:
			continue
		far = hit.d
		best = hit
	for n: Dictionary in nests:
		if not n.dead:
			var c := Vector3(n.at.x, 0.8, n.at.y)
			var along := (c - from).dot(dir)
			if along > 0.0 and along < far and (from + dir * along).distance_to(c) < 0.9:
				far = along
				best = {nest = n, d = along}
	return best

## Where a straight line passes through a beast: a column with a ball on top.
func _through(from: Vector3, dir: Vector3, reach: float, b: Beast) -> Dictionary:
	var h := b.head()
	var a := (h - from).dot(dir)
	if a > 0.0 and a < reach and (from + dir * a).distance_to(h) < 0.13 + 0.05 * float(b.spec.high):
		return {beast = b, d = a, head = true}
	var flat := Vector2(dir.x, dir.z)
	var to := b.pos - Vector2(from.x, from.z)
	var l := flat.length_squared()
	if l < 0.0001:
		return {}
	a = to.dot(flat) / l
	if a < 0.0 or a > reach:
		return {}
	var p := from + dir * a
	if Vector2(p.x, p.z).distance_to(b.pos) < b.radius + 0.12 and p.y > b.y - 0.05 and p.y < b.y + float(b.spec.high):
		return {beast = b, d = a, head = false}
	return {}

func _shoot(s: Dictionary) -> void:
	_ids += 1
	s.id = _ids
	s.age = 0.0
	shots.append(s)

func _fly() -> void:
	for s: Dictionary in shots.duplicate():
		s.age += TICK
		s.v.y -= s.g * TICK
		var from: Vector3 = s.at
		if s.has("seek"):
			var to: Fighter = fighters.get(s.seek)
			if to and to.alive() and s.age < 2.4:
				var want := (to.eye() - Vector3(0, 0.35, 0) - from).normalized()
				s.v = (s.v as Vector3).normalized().slerp(want, 1.0 - exp(-2.6 * TICK)) * SWARM if (s.v as Vector3).normalized().dot(want) > -0.98 else s.v
		var step: Vector3 = s.v * TICK
		var l := step.length()
		var dir := step / l
		var done := false
		if s.by != 0:
			var f: Fighter = fighters.get(s.by)
			for b: Beast in beasts:
				if b.hp <= 0.0 or b.ally:
					continue
				var hit := _through(from, dir, l + 0.05, b)
				if not hit.is_empty():
					if s.kind == "bote":
						_splash(s.at, f)
					else:
						var crit := (2.4 if f.has("lawin") else 1.8) if hit.head else 1.0
						if b.open():
							crit = maxf(crit, 2.0)
						f.tally.hits += 1
						_deal(f, b, s.dmg * crit * (f.kit("sling") if s.kind == "bala" else 1.0), "bato", s.poise * (1.8 if hit.head else 1.0), crit)
					done = true
					break
			if not done:
				for n: Dictionary in nests:
					if not n.dead and Vector3(n.at.x, 0.7, n.at.y).distance_to(from) < 0.95:
						if s.kind == "bote":
							_splash(s.at, f)
						else:
							gnaw(n, s.dmg * 0.5, f, "bato")
						done = true
						break
		else:
			for f: Fighter in fighters.values():
				if f.alive() and Vector2(from.x, from.z).distance_to(f.pos) < 0.5 and from.y > f.y and from.y < f.y + 1.8:
					done = true
					if s.from and f.receive(s.from, s.blow, Vector2(dir.x, dir.z).normalized()) == "parry" and s.from.hp > 0.0:
						# Turned aside in time, it goes back to whoever sent it.
						done = false
						s.by = f.id
						s.at = from
						s.v = (s.from.center() - from).normalized() * 19.0
						s.g = 0.0
						s.age = 0.0
						s.dmg = 34.0
						s.poise = 70.0
						s.erase("seek")
						tell("returned", f.pos, {who = f.id})
						step = Vector3.ZERO
					break
		if not done:
			s.at = from + step
			if s.at.y <= 0.05:
				done = true
				if s.kind == "bote":
					_splash(s.at, fighters.get(s.by))
			elif s.at.y < 2.6 and not field.sight(Vector2(from.x, from.z), Vector2(s.at.x, s.at.z)):
				done = true
				if s.kind == "bote":
					_splash(from, fighters.get(s.by))
			elif s.age > 4.0:
				done = true
		if done:
			tell("land", Vector2(s.at.x, s.at.z), {kind = s.kind, y = s.at.y})
			shots.erase(s)

## Salt and fire, once the arm has come round.
func cast(f: Fighter, what: String) -> void:
	if what == "gas":
		_shoot({kind = "bote", from = null, by = f.id, at = f.eye() + f.aim() * 0.4, v = (f.aim() + Vector3(0, 0.22, 0)).normalized() * Armory.FIRE.speed, g = 11.0, dmg = 0.0})
		return
	var reach: float = Armory.SALT.reach * (1.35 if f.has("kulo") else 1.0)
	tell("salt", f.pos, {who = f.id})
	for b: Beast in beasts.duplicate():
		if b.hp <= 0.0 or b.ally or b.y > 2.4:
			continue
		var d := b.pos - f.pos
		if d.length() < reach + b.radius and rad_to_deg(absf(f.facing().angle_to(d))) < Armory.SALT.arc and field.sight(f.pos, b.pos, [], b.radius):
			_deal(f, b, Armory.SALT.dmg * (1.8 if f.has("kulo") else 1.0), "asin", Armory.SALT.poise * (1.4 if b.spec.weak.get("asin", 1.0) > 1.0 else 0.7), 1.0)
	for n: Dictionary in nests:
		if not n.dead and n.at.distance_to(f.pos) < reach:
			gnaw(n, 14.0, f, "asin")

func _splash(at: Vector3, f: Fighter) -> void:
	var wide: float = Armory.FIRE.radius * (1.3 if f and f.has("santelmo") else 1.0)
	_ids += 1
	fires.append({id = _ids, at = Vector2(at.x, at.z), r = wide, left = Armory.FIRE.life * (1.7 if f and f.has("santelmo") else 1.0), by = f.id if f else 0})
	tell("fire", Vector2(at.x, at.z), {r = wide})
	for b: Beast in beasts.duplicate():
		if b.hp > 0.0 and not b.ally and b.pos.distance_to(Vector2(at.x, at.z)) < wide + b.radius and b.y < 2.0:
			if f:
				_deal(f, b, Armory.FIRE.dmg, "apoy", 20.0, 1.0)
			b.burn = maxf(b.burn, 2.5)

func _burn() -> void:
	for p: Dictionary in fires.duplicate():
		p.left -= TICK
		if p.left <= 0.0:
			fires.erase(p)
			continue
		for b: Beast in beasts:
			if b.hp > 0.0 and b.y < 1.0 and not b.ally and b.pos.distance_to(p.at) < p.r + b.radius * 0.5:
				b.burn = maxf(b.burn, 0.8)
		for n: Dictionary in nests:
			if not n.dead and n.at.distance_to(p.at) < p.r + 0.7:
				gnaw(n, 15.0 * TICK, fighters.get(p.by), "apoy", true)
		for f: Fighter in fighters.values():
			if f.alive() and f.pos.distance_to(p.at) < p.r * 0.8 and not f.safe():
				f.hp = maxf(1.0, f.hp - 9.0 * TICK)

# --- light

func _light() -> void:
	for b: Beast in beasts:
		if b.hp <= 0.0:
			continue
		for f: Fighter in fighters.values():
			if f.torch and f.alive() and f.act != "dodge":
				var to := b.center() - f.eye()
				if to.length() < 10.0 and f.aim().angle_to(to) < 0.30 and field.sight(f.pos, b.pos, [], b.radius):
					b.lit += TICK * 2.0
					if b.lit > 0.25: b.lit = 0.35
		for s: Dictionary in builds.values():
			if s.kind == "sulo" and s.pos.distance_to(b.pos) < Armory.BUILDS.sulo.radius:
				b.lit = 0.35

# --- building

func order(f: Fighter, o: Array) -> void:
	match o[0]:
		"build": raise_build(f, o[1], Vector2(o[2], o[3]), o[4])
		"bench": _bench(f, o[1])
		"charm": _choose(f, o[1])
		"calling": _call(f, o[1])

## Only in the first moments, before anything has been done with the hands one has.
func _call(f: Fighter, id: String) -> void:
	if f.calling != "" or t > 3.0 or not Armory.CALLINGS.has(id):
		return
	answer(f, id)
	for k: String in Armory.CALLINGS[id].stuff:
		f.stuff[k] += Armory.CALLINGS[id].stuff[k]
	for w: String in Armory.CALLINGS[id].owned:
		f.owned.append(w)

func answer(f: Fighter, id: String) -> void:
	f.calling = id
	if id != "":
		f.most = Armory.CALLINGS[id].hp
		f.hp = minf(f.hp, f.most)
	f.flasks = mini(f.flasks, f.cups())

func can_build(f: Fighter, kind: String, at: Vector2, turn: float) -> String:
	var spec: Dictionary = Armory.BUILDS.get(kind, {})
	if spec.is_empty():
		return "bad"
	if not Armory.afford(f.stuff, spec.cost):
		return "poor"
	if f.pos.distance_to(at) > 3.6 or not field.walkable(at) or not field.sight(f.pos, at):
		return "bad"
	var r := footprint(kind, at, turn)
	for b: Dictionary in builds.values():
		if (b.rect as Rect2).grow(0.05).intersects(r):
			return "bad"
	if at.distance_to(Field.LAMP) < 1.4 or builds.size() >= 28:
		return "bad"
	return ""

## Builds sit square to the lanes, whichever way is closest to `turn`.
static func footprint(kind: String, at: Vector2, turn: float) -> Rect2:
	var s: Vector2 = Armory.BUILDS[kind].size
	if absf(sin(turn)) > 0.7071:
		s = Vector2(s.y, s.x)
	return Rect2(at - s * 0.5, s)

func raise_build(f: Fighter, kind: String, at: Vector2, turn: float) -> void:
	if f.act in ["down", "strike", "hurt", "broken"]:
		return
	var why := can_build(f, kind, at, turn)
	if why != "":
		tell("cannot", f.pos, {who = f.id, why = why})
		return
	var spec: Dictionary = Armory.BUILDS[kind]
	Armory.pay(f.stuff, spec.cost)
	_ids += 1
	var b := {id = _ids, kind = kind, pos = at, rect = footprint(kind, at, turn), turn = 0.0 if absf(sin(turn)) <= 0.7071 else PI * 0.5, by = f.id}
	if spec.has("hp"):
		b.hp = spec.hp
		b.most = spec.hp
	if spec.has("uses"):
		b.uses = spec.uses * (2 if f.has("bitag") else 1)
		b.bite = 1.5 if f.has("bitag") else 1.0
	if spec.has("life"):
		b.life = spec.life
	builds[b.id] = b
	if spec.get("solid", false):
		field.barricade(b.id, b.rect, true)
	f.begin("build", 0.38)
	tell("built", at, {who = f.id, kind = kind})

func _unbuild(b: Dictionary, broken := false) -> void:
	builds.erase(b.id)
	field.barricade(b.id, Rect2(), false)
	tell("wrecked" if broken else "spent", b.pos, {kind = b.kind})

func barrier_near(at: Vector2, reach: float) -> Dictionary:
	var best := {}
	var near := reach
	for b: Dictionary in builds.values():
		if b.kind == "harang":
			var q: Vector2 = at.clamp(b.rect.position, b.rect.end)
			if q.distance_to(at) < near:
				near = q.distance_to(at)
				best = b
	return best

func batter(b: Dictionary, by: float, from: Beast) -> void:
	b.hp -= by
	tell("batter", b.pos, {kind = from.kind, hp = b.hp / b.most})
	if b.hp <= 0.0:
		_unbuild(b, true)

func _traps() -> void:
	for id: int in builds.keys():
		var tr: Dictionary = builds[id]
		if not tr.has("uses"):
			continue
		var r: Rect2 = tr.rect
		for b: Beast in beasts.duplicate():
			if b.hp <= 0.0 or b.y > 0.5 or b.ally or b.still() or tr.get("hit", {}).get(b.id, -9.0) > t - 1.6:
				continue
			if not r.grow(b.radius * 0.6).has_point(b.pos):
				continue
			if tr.kind == "suyak" and b.kind == "multo":
				continue
			if not tr.has("hit"):
				tr.hit = {}
			tr.hit[b.id] = t
			tr.uses -= 1
			var spec: Dictionary = Armory.BUILDS[tr.kind]
			var f: Fighter = fighters.get(tr.by)
			if tr.kind == "suyak":
				b.slow = spec.slow
				b.harm(spec.dmg * tr.bite, "tusok", 14.0, b.pos - b.facing(), f)
			else:
				# Nothing that walks at night crosses salt easily.
				b.harm(spec.dmg * tr.bite, "asin", 60.0 if b.most < 200.0 else 20.0, b.pos + b.facing(), f)
				b.pos = field.slide(b.pos, -b.facing() * 0.5, b.radius)
			memory.traps += 1.0
			tell("trap", b.pos, {kind = tr.kind, on = b.id, dead = b.hp <= 0.0})
			if f:
				f.tally.traps += 1
			if int(memory.traps) % 3 == 0:
				field.fear(tr.pos)
				learn("traps")
			if tr.uses <= 0:
				_unbuild(tr)
				break

## Says once what the pack has worked out about you.
func learn(what: String) -> void:
	if not learned.has(what):
		learned[what] = true
		tell("learned", Field.LAMP, {what = what})

# --- the workbench and the charms

func bench_state(f: Fighter, id: String) -> String:
	var line: Dictionary = Armory.BENCH[id]
	if id in f.bench or id in f.owned:
		return "have"
	if line.need != "" and not line.need in f.bench:
		return "locked"
	return "ok" if Armory.afford(f.stuff, line.cost) else "poor"

func _bench(f: Fighter, id: String) -> void:
	if not Armory.BENCH.has(id) or bench_state(f, id) != "ok" or f.pos.distance_to(Field.BENCH) > 3.0:
		return
	Armory.pay(f.stuff, Armory.BENCH[id].cost)
	if Armory.MELEE.has(id) or Armory.RANGED.has(id):
		f.owned.append(id)
		f.take(id)
	else:
		f.bench.append(id)
	tell("forged", f.pos, {who = f.id, what = id})

func deal_charms(f: Fighter) -> void:
	## One from each school while they last, so every choice is between ways to play.
	var out: Array = []
	for s: String in Armory.SCHOOLS:
		var left: Array = Armory.CHARMS.keys().filter(func(c: String) -> bool: return Armory.CHARMS[c].school == s and not c in f.charms)
		if not left.is_empty():
			out.append(left[rng.randi() % left.size()])
	f.offer = out
	if not out.is_empty():
		tell("charms", f.pos, {who = f.id, offer = out})

func _choose(f: Fighter, id: String) -> void:
	if id in f.offer:
		f.charms.append(id)
		f.offer = []
		tell("charm", f.pos, {who = f.id, what = id})

# --- nests

func gnaw(n: Dictionary, by: float, f: Fighter, type: String, quiet := false) -> void:
	if n.dead or over != "":
		return
	var ward := nest_wards(nests.find(n))
	var k: float = {"apoy": 2.2, "asin": 1.4, "bato": 0.7}.get(type, 1.0)
	n.hp -= by * k * (1.0 if ward == 0 else 0.45)
	n.calm = 4.0
	# It answers twice before it dies, with whatever it has left.
	if n.hp > 0.0 and n.hp < n.most * [0.66, 0.33, -1.0][n.broods]:
		_brood(n)
	if not quiet:
		tell("nest_hit", n.at, {id = n.id, hp = maxf(0.0, n.hp / n.most), warded = ward > 0})
	_wake(n)
	if n.hp <= 0.0:
		n.dead = true
		n.hp = 0.0
		tally.nests += 1
		brighten(14.0)
		for g: Fighter in fighters.values():
			g.flasks = mini(g.cups(), g.flasks + 1)
			deal_charms(g)
		tell("nest_dead", n.at, {id = n.id, left = living_nests(), by = f.id if f else 0})
		director.nest_fell()

func _brood(n: Dictionary) -> void:
	n.broods += 1
	var pack := director.compose(minf(n.stock, 3.0 + n.broods + 0.8 * tally.nests), 4)
	tell("brood", n.at, {id = n.id, pack = pack})
	for k: String in pack:
		n.stock -= WatchNights.PRICE[k]
		spawn(k, field.near(n.at + Vector2.from_angle(rng.randf() * TAU) * 1.8), "guard", nests.find(n)).go("guard")

func nest_wards(i: int) -> int:
	var n := 0
	for b: Beast in beasts:
		if b.nest == i and b.role in ["guard", "hunt"] and b.hp > 0.0 and b.pos.distance_to(nests[i].at) < 12.0 and not b.ally:
			n += 1
	return n

func _wake(n: Dictionary) -> void:
	if n.woken:
		return
	n.woken = true
	var i := nests.find(n)
	tell("nest_wakes", n.at, {id = n.id})
	for k: String in n.wards:
		var at := field.near(n.at + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(1.6, 3.0))
		var b := spawn(k, at, "guard", i)
		b.go("guard")
	for b: Beast in beasts:
		if b is Giant and (b as Giant).seated and b.nest == i:
			b.spring()
			b.role = "guard"

func _nests() -> void:
	for n: Dictionary in nests:
		if n.dead:
			continue
		n.calm = maxf(0.0, n.calm - TICK)
		if n.calm == 0.0:
			n.hp = minf(n.most, n.hp + 5.0 * TICK)
		if not n.woken:
			for f: Fighter in fighters.values():
				if f.alive() and f.pos.distance_to(n.at) < 6.5 and field.sight(f.pos, n.at, [], 0.8):
					_wake(n)

## A broken nest comes back in another place, out of sight, and the heaps nearby fill up again.
func root(i: int) -> void:
	var sites: Array = Field.NESTS.filter(func(s: Dictionary) -> bool:
		return nests.all(func(n: Dictionary) -> bool: return n.id != s.id) and fighters.values().all(func(f: Fighter) -> bool: return f.pos.distance_to(s.at) > 12.0))
	if sites.is_empty():
		nests[i].rest = 3.0
		return
	var s: Dictionary = sites[rng.randi() % sites.size()]
	var hard: int = tally.nests
	var most: float = 380.0 * minf(1.0 + 0.07 * (hard - 1), 1.9)
	for b: Beast in beasts:
		if b.nest == i:
			b.nest = -1
			if b.role == "guard":
				b.role = "hunt"
				b.go("travel")
	nests[i] = {id = s.id, at = field.near(s.at), hp = most, most = most, broods = 0, stock = minf(7.0 + 0.7 * hard, 14.0), wards = WatchNights.WARDS[mini(hard - 1, WatchNights.WARDS.size() - 1)].duplicate(), keeper = "", woken = false, dead = false, calm = 0.0}
	var empty: Array = piles.filter(func(p: Dictionary) -> bool: return p.taken)
	for k in mini(4, empty.size()):
		var p: Dictionary = empty.pop_at(rng.randi() % empty.size())
		p.taken = false
	tell("nest_new", nests[i].at, {id = s.id, i = i})

# --- things on the ground, and things to do

func _pick_up() -> void:
	for d: Dictionary in drops.duplicate():
		for f: Fighter in fighters.values():
			if f.alive() and f.pos.distance_to(d.at) < 1.1:
				give(f, {d.what: d.n})
				drops.erase(d)
				break

func give(f: Fighter, what: Dictionary) -> void:
	for k: String in what:
		f.stuff[k] = mini(Armory.MAX_STUFF, int(f.stuff.get(k, 0)) + int(what[k]))
	tell("got", f.pos, {who = f.id, what = what.duplicate()})

## What this fighter could do with the use key now: {kind, at, ...} or empty.
func offer(f: Fighter) -> Dictionary:
	if not f.alive() or over != "":
		return {}
	var best := {}
	var score := 0.0
	var look := func(kind: String, at: Vector3, reach: float, more := {}) -> void:
		var to := at - f.eye()
		var flat := Vector2(to.x, to.z).length()
		if flat > reach:
			return
		var s := f.aim().dot(to.normalized()) + (0.25 if flat < 0.9 else 0.0)
		if s > maxf(0.72, score):
			score = s
			best.clear()
			best.merge({kind = kind, at = at})
			best.merge(more)
	for i in piles.size():
		if not piles[i].taken:
			look.call("pile", Vector3(piles[i].at.x, 0.35, piles[i].at.y), 2.0, {i = i, has = piles[i].has})
	look.call("bench", Vector3(Field.BENCH.x, 0.9, Field.BENCH.y), 2.0)
	if lamp < LAMP - 4.0 and int(f.stuff.gas) > 0:
		look.call("oil", Vector3(Field.LAMP.x, 1.1, Field.LAMP.y), 1.9)
	elif phase == "dusk":
		look.call("ready", Vector3(Field.LAMP.x, 1.1, Field.LAMP.y), 1.9)
	if tabako_left:
		look.call("tabako", Vector3(WatchNights.TABAKO.x, 0.9, WatchNights.TABAKO.y), 2.0)
	if boss is Serpent and (boss as Serpent).hears():
		for i in pots.size():
			if pots[i].rest <= 0.0:
				look.call("pot", Vector3(pots[i].at.x, 0.9, pots[i].at.y), 2.0, {i = i})
	if bell_left and phase != "dusk" and (not boss or boss is Serpent and (boss as Serpent).hears()):
		look.call("bell", Vector3(WatchNights.BELL.x, 1.4, WatchNights.BELL.y), 2.0)
	if f.tabako:
		for b: Beast in beasts:
			if b is Giant and not b.ally and b.state == "lie":
				look.call("gift", b.head(), 5.5, {id = b.id})
	for b: Dictionary in builds.values():
		if b.kind == "harang" and b.hp < b.most - 5.0 and int(f.stuff.kahoy) > 0:
			look.call("mend", Vector3(b.pos.x, 0.6, b.pos.y), 2.0, {id = b.id})
	if not customer.is_empty() and customer.here:
		if f.holding != "":
			look.call("sell", Vector3(0, 1.3, -0.8), 2.4, {item = customer.item})
		for s: Dictionary in field.targets:
			if s.kind == "shelf" and f.holding != s.key:
				look.call("shelf", s.at, 2.0, {item = s.key})
	return best

## Presses the use key. True when something came of it.
func use(f: Fighter) -> bool:
	var o := offer(f)
	if o.is_empty():
		return false
	match o.kind:
		"pile":
			f.search_at = o.i
			f.begin("search", 0.62)
			tell("search", f.pos, {who = f.id})
		"bench":
			tell("bench", f.pos, {who = f.id})
		"oil":
			f.stuff.gas -= 1
			brighten(GAS_LIGHT)
			tell("oil", Field.LAMP, {who = f.id})
		"ready":
			fall_dark()
		"tabako":
			tabako_left = false
			f.tabako = true
			tell("tabako", f.pos, {who = f.id})
		"bell":
			bell_left = false
			tell("bell", WatchNights.BELL, {who = f.id})
			for b: Beast in beasts:
				if not b.ally and b.state != "lie" and b != boss:
					b.stun(4.0, false)
			if boss is Serpent:
				(boss as Serpent).hear(1.0)
			else:
				call_boss(true)
		"pot":
			pots[o.i].rest = POT_REST
			tell("clang", pots[o.i].at, {who = f.id, i = o.i})
			(boss as Serpent).hear(Serpent.BANG)
		"gift":
			for b: Beast in beasts:
				if b.id == o.id:
					b.ally = true
					b.hp = b.most
					(b as Giant).seated = false
					b.nest = -1
					b.role = "friend"
					b.go("travel")
			f.tabako = false
			tally.friend = true
			tell("friend", f.pos, {who = f.id})
		"mend":
			f.stuff.kahoy -= 1
			builds[o.id].hp = minf(builds[o.id].most, builds[o.id].hp + 60.0)
			f.begin("build", 0.4)
			tell("mended", builds[o.id].pos, {who = f.id})
		"shelf":
			f.holding = o.item
			tell("picked", f.pos, {who = f.id, item = o.item})
		"sell":
			_sell(f)
	return true

func searching(f: Fighter) -> bool:
	if f.search_at < 0 or piles[f.search_at].taken or piles[f.search_at].at.distance_to(f.pos) > 2.4:
		return false
	if f.act_t >= f.act_len:
		var p: Dictionary = piles[f.search_at]
		p.taken = true
		give(f, p.has)
		return false
	return true

# --- the shop, for those who have a minute

const WANTED := ["kape", "gatas", "noodles", "pancit", "suka", "toyo", "sardinas", "kandila", "posporo", "sabon", "baterya"]
const FOLK := ["berto", "nena", "dado", "ising", "tess", "joy", "boyet", "kap"]
var _next_guest := 9.0
var _guest := 0

func _trade() -> void:
	if customer.is_empty():
		_next_guest -= TICK
		if _next_guest <= 0.0 and _guest < FOLK.size() and over == "" and phase != "boss":
			if foe_near(Field.FRONT, 13.0) != null:
				_next_guest = 6.0
				return
			customer = {who = FOLK[(_guest * 3 + int(rng.seed % 8)) % FOLK.size()], item = WANTED[rng.randi() % WANTED.size()], t = 0.0, here = false,
				pays = [{kahoy = 2, bakal = 1}, {bakal = 2}, {asin = 2}, {gas = 2}, {kahoy = 3}, {asin = 1, gas = 1}][rng.randi() % 6]}
			_guest += 1
			tell("guest", Field.FRONT, {who = customer.who})
		return
	customer.t += TICK
	if not customer.here and customer.t > 3.4:
		customer.here = true
		tell("wants", Field.FRONT, {who = customer.who, item = customer.item, pays = customer.pays})
	if customer.t > 48.0 or phase == "boss" or foe_near(Field.FRONT, 7.0) != null:
		tell("guest_gone", Field.FRONT, {who = customer.who, scared = customer.t < 48.0})
		_next_guest = 40.0
		customer = {}
		for f: Fighter in fighters.values():
			f.holding = ""

func _sell(f: Fighter) -> void:
	if f.holding != customer.item:
		tell("wrong_item", f.pos, {who = f.id, item = customer.item})
		f.holding = ""
		return
	f.holding = ""
	f.tally.sales += 1
	tally.sales += 1
	var pay: Dictionary = customer.pays.duplicate()
	if customer.t < 16.0:                             # quick hands, a little extra
		for k: String in pay:
			pay[k] += 1
			break
	give(f, pay)
	tell("sold", Field.FRONT, {who = customer.who, quick = customer.t < 16.0})
	customer = {}
	_next_guest = 14.0 if phase == "dusk" else 75.0

# --- trying her again

## How the crew stood when the boss arrived.
func remember() -> Dictionary:
	var out := {t = t, lamp = maxf(lamp, 55.0), nests = nests.map(func(n: Dictionary) -> bool: return n.dead), builds = [], crew = {}, friend = tally.friend, dusk = tally.dusk}
	for b: Dictionary in builds.values():
		out.builds.append(b.duplicate())
	for f: Fighter in fighters.values():
		out.crew[f.id] = {stuff = f.stuff.duplicate(), charms = f.charms.duplicate(), bench = f.bench.duplicate(), owned = f.owned.duplicate(), weapon = f.weapon, calling = f.calling}
	return out

## Starts from there instead of from dusk. Everyone is rested; nests that stood still stand.
func resume(from: Dictionary) -> void:
	t = from.t
	tally.dusk = from.dusk
	lamp = from.lamp
	for i in nests.size():
		if from.nests[i]:
			nests[i].dead = true
			nests[i].hp = 0.0
			tally.nests += 1
	for b: Beast in beasts.duplicate():
		if b.nest >= 0 and nests[b.nest].dead:
			beasts.erase(b)
	for p: Dictionary in piles:
		p.taken = p.at.length() < 14.0
	for id: int in from.crew:
		var f: Fighter = fighters[id]
		var c: Dictionary = from.crew[id]
		f.stuff = c.stuff.duplicate()
		f.charms.assign(c.charms)
		f.bench.assign(c.bench)
		f.owned.assign(c.owned)
		answer(f, c.get("calling", ""))
		f.take(c.weapon)
	for b: Dictionary in from.builds:
		builds[b.id] = b.duplicate()
		_ids = maxi(_ids, b.id)
		if Armory.BUILDS[b.kind].get("solid", false):
			field.barricade(b.id, b.rect, true)
	phase = "night"
	tell("dark", Field.LAMP)
	call_boss()

# --- the reckoning

func result() -> Dictionary:
	return Reckoning.of(self)

## Lets go of everyone, so nothing keeps a finished night in memory.
func close() -> void:
	for b: Beast in beasts:
		b.battle = null
		b.prey = null
		if b is Widow:
			(b as Widow).half = null
		if b is Serpent:
			(b as Serpent).belly = null
	for f: Fighter in fighters.values():
		f.battle = null
		f.hit_already.clear()
	director.battle = null
	shots.clear()
	beasts.clear()
	boss = null
