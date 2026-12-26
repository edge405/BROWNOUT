class_name AswangPlayer
extends RefCounted
## The supernatural seat in versus. Everything it can do costs `lakas`, warns the keeper, or can be answered.
## A disguise always carries one flaw, and the wearer is told which.

const FORMS := ["anino", "tao", "aso"]      ## shadow, person, dog
const SPEED := {"anino": 3.4, "tao": 1.9, "aso": 3.6}
const DASH := {"anino": 3.4, "tao": 2.7, "aso": 4.7}
const COST := {"tao": 18.0, "aso": 12.0, "pounce": 38.0, "howl": 14.0, "cut": 24.0, "claw": 7.0, "climb": 22.0}
const WIND_UP := 0.75
const LOCK := 0.30           ## The leap cannot be steered this close to landing: time to step aside.
const SWING := 1.2           ## Radians a second it can still turn before that.
const RADIUS := 0.26

var id := 2
var pos := Vector2(-28, 20)
var vel := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var form := "anino"
var person := ""
var tell := ""
var lakas := 60.0
var stun := 0.0
var cool := {howl = 0.0, pounce = 0.0, cut = 0.0, claw = 0.0}
var wind := -1.0             ## Counts down before a pounce lands.
var leap := 0.0              ## Where the pounce will go. Follows the eyes slowly, then not at all.
var jump := 0
var body: Folk
var gone := false
var pick := 0
var kills := 0

func eye() -> Vector3:
	return Vector3(pos.x, 0.85 if form == "aso" else 1.56, pos.y)

func aim() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))

func angle_to(p: Vector3) -> float:
	return rad_to_deg(aim().angle_to(p - eye()))

static func top_speed(shape: String, fast: bool, strength: float) -> float:
	return DASH[shape] if fast and strength > 1.0 else SPEED[shape]

func tick(sim: TownSim, c: Cmd, dt: float) -> void:
	for k: String in cool:
		cool[k] = maxf(0.0, cool[k] - dt)
	if not c:
		c = Cmd.new()
		c.yaw = yaw
		c.pitch = pitch
	yaw = c.yaw
	pitch = c.pitch
	if stun > 0.0:
		stun -= dt
		vel = Vector2.ZERO
		return
	var lit := sim.is_lit(pos)
	lakas = minf(100.0, lakas + dt * (1.6 if lit else 4.0))
	for k: Keeper in sim.keepers.values():
		var at := Vector3(pos.x, 1.1, pos.y)
		if k.beam() and at.distance_to(k.eye()) < 11.0 and k.angle_to(at) < 12.0 and sim.sight(k.pos, pos) and form != "tao":
			lakas = maxf(0.0, lakas - dt * 14.0)
	var fast := c.has(Cmd.RUN) and c.move != Vector2.ZERO and form != "anino"
	if fast:
		lakas = maxf(0.0, lakas - dt * (9.0 if form == "aso" else 3.0))
	if wind >= 0.0:
		wind -= dt
		if wind > LOCK:
			leap = rotate_toward(leap, yaw, SWING * dt)
		vel = vel.lerp(Vector2.ZERO, 0.2)
		if wind < 0.0:
			wind = -1.0   # Never a rounded zero: viewers read that as still winding up.
			_land(sim)
		return
	var at_window := body != null and body.state == "window"
	if at_window:
		vel = Vector2.ZERO
		if c.move != Vector2.ZERO and c.has(Cmd.RUN):
			_leave_window(sim)
	else:
		var r := drive(sim.map, pos, vel, c, form, lakas, dt, sim.shut)
		pos = r[0]
		vel = r[1]
	if body:
		body.pos = pos
		if not at_window:
			body.yaw = yaw
		body.moving = vel.length()
	elif vel.length() > 3.0:
		sim.noise(pos, 7.0)
	if c.has(Cmd.FACE):
		pick = (pick + 1) % People.NEIGHBOURS.size()
	if c.has(Cmd.FORM) and not at_window:
		_shift(sim, c.slot)
	if c.has(Cmd.HOWL):
		_distract(sim, c)
	if c.has(Cmd.CUT):
		_sabotage(sim)
	if c.has(Cmd.USE):
		_use(sim, c.target)
	for i in range(sim.wards.size() - 1, -1, -1):
		if (sim.wards[i].pos as Vector2).distance_to(pos) < 1.0:
			sim.break_ward(i)
			_burn(sim, 3.5, 25.0)
			sim.score("warded", {how = "asin"}, sim.keepers.values()[0])

static func drive(map: TownMap, from: Vector2, now: Vector2, c: Cmd, shape: String, strength: float, dt: float, doors: Array) -> Array:
	var want := c.move.rotated(-c.yaw) * top_speed(shape, c.has(Cmd.RUN), strength)
	var v := now.lerp(want, 1.0 - exp(-14.0 * dt))
	return [map.slide(from, v * dt, RADIUS, doors), v]

func _pay(what: String) -> bool:
	if lakas < COST[what]:
		return false
	lakas -= COST[what]
	return true

func _shift(sim: TownSim, want: int) -> void:
	var to: String = FORMS[clampi(want, 0, 2)]
	if to == form or COST.has(to) and lakas < COST[to]:
		sim.tell("no", pos, {}, id)
		return
	if to == "tao":
		var who := People.NEIGHBOURS[pick]
		if who in sim.run.lost and sim.counter.served.is_empty():
			pass   # Wearing the dead is allowed. Everyone will know.
		person = who
		var options := ["dry", "hands", "leaf"] + (["again"] if who in sim.counter.served else [])
		tell = options[sim.rng.randi_range(0, options.size() - 1)]
		body = Folk.new()
		body.person = who
		body.home = TownMap.HOME_OF[who]
		body.fake = true
		body.puppet = id
		body.state = "going"
		body.pos = pos
		body.visit = Visit.new()
		body.visit.person = who
		body.visit.tell = tell
		sim.folk.append(body)
	else:
		_drop_body()
	if COST.has(to):
		lakas -= COST[to]
	form = to
	sim.tell("shift", pos)

func _drop_body() -> void:
	if body:
		body.state = "gone"
		body = null
	person = ""
	tell = ""

func _leave_window(sim: TownSim) -> void:
	sim.counter.lost_customer(body)
	body.state = "going"

func _use(sim: TownSim, target: int) -> void:
	# At the window, in someone's face: ask to buy.
	if form == "tao" and body and body.state == "going" and pos.distance_to(TownMap.WINDOW_OUT) < 1.6:
		if sim.counter.phase != TownCounter.Phase.QUIET or sim.counter.want_shut:
			sim.tell("no", pos, {}, id)
			return
		var v := Visit.new()
		v.index = 500 + sim.counter.index
		sim.counter.index += 1
		v.person = person
		v.tell = tell
		v.latent = tell == "hands"
		v.order.append(Items.ALL.keys()[sim.rng.randi_range(0, Items.ALL.size() - 1)])
		v.patience = 40.0
		sim.counter.seat_puppet(v, body)
		pos = TownMap.WINDOW_OUT
		body.pos = pos
		return
	if form == "aso" or form == "anino":
		var k := _near_keeper(sim, 2.6)
		if k and cool.pounce <= 0.0:
			if form != "aso" or not _pay("pounce"):
				sim.tell("no", pos, {}, id)
				return
			cool.pounce = 9.0
			wind = WIND_UP
			leap = yaw
			sim.tell("howl", pos)
			return
		for f in sim.folk:
			if kills < 2 and form == "aso" and f.outside() and not f.fake and f.pos.distance_to(pos) < 1.8 and cool.pounce <= 0.0 and not sim.is_lit(f.pos):
				cool.pounce = 14.0
				lakas = minf(100.0, lakas + 40.0)
				kills += 1
				sim.take_folk(f.person, "aswang")
				return
	for i in TownMap.DOORS.size():
		if (TownMap.DOORS[i].rect as Rect2).get_center().distance_to(pos) < 1.7:
			if sim.bars[i] > 0:
				if cool.claw <= 0.0 and form != "tao" and _pay("claw"):
					cool.claw = 1.1
					sim.batter(i)
			else:
				sim.set_door(i, not sim.open[i], pos)
			return
	if pos.distance_to(TownMap.WINDOW_OUT) < 1.5 and form == "aso":
		if not sim.counter.shutter_open():
			if cool.claw <= 0.0 and _pay("claw"):
				cool.claw = 1.1
				sim.counter.batter()
		elif cool.claw <= 0.0 and sim.counter.phase == TownCounter.Phase.QUIET and _pay("climb"):
			cool.claw = 2.0
			pos = Vector2(0.0, 0.95)
			jump += 1
			sim.tell("climbs_in", pos)
		return
	for i in TownMap.HIDES.size():
		if (TownMap.HIDES[i].out as Vector2).distance_to(pos) < 1.4 and target >= 0:
			sim.tell("rummage", pos)
			for k: Keeper in sim.keepers.values():
				if k.hide == i and cool.pounce <= 0.0 and form == "aso":
					cool.pounce = 9.0
					sim.hurt(k, "found", null, id)
			return

func _near_keeper(sim: TownSim, reach: float) -> Keeper:
	for k: Keeper in sim.keepers.values():
		if k.exposed() and k.pos.distance_to(pos) < reach and sim.sight(pos, k.pos):
			return k
	return null

## The leap covers ground, but only where you aimed it. A keeper who saw the wind-up can step aside.
func _land(sim: TownSim) -> void:
	var ahead := Vector2(-sin(leap), -cos(leap))
	for i in 6:
		pos = sim.map.slide(pos, ahead * 0.3, RADIUS, sim.shut)
		var k := _near_keeper(sim, 0.85)
		if k:
			sim.hurt(k, "aswang", null, id)
			_drop_body()
			form = "anino"
			return
	sim.tell("swoop", pos)

func fed(sim: TownSim) -> void:
	lakas = minf(lakas, 25.0)      # Fed and slow. The keeper gets time to recover.
	pos = Vector2(-28, 20) if sim.keepers.values()[0].pos.x > 0.0 else Vector2(29, 22)
	jump += 1
	body = null
	person = ""
	form = "anino"

func refused(sim: TownSim) -> void:
	body = null
	person = ""
	form = "anino"
	_burn(sim, 3.0, 25.0)

func _burn(sim: TownSim, seconds: float, cost: float) -> void:
	stun = seconds
	lakas = maxf(0.0, lakas - cost)
	wind = -1.0
	sim.tell("salted", pos)

func struck(sim: TownSim, how: String, k: Keeper) -> bool:
	if not sim._in_front(k, pos, 4.2 if how == "asin" else 2.9, 50.0):
		return false
	var was_person := form == "tao"
	if body and body == sim.counter.guest:
		sim.counter.lost_customer(body)
	_drop_body()
	form = "anino"
	if how == "asin":
		_burn(sim, 4.5, 35.0)
	else:
		_burn(sim, 2.0, 50.0)
		pos = Vector2(28, -31) if k.pos.x < 0.0 else Vector2(-29, -32)
		jump += 1
	sim.score("banished" if how == "pagi" else "warded", {who = "aswang", unmasked = was_person}, k)
	return true

## A sound thrown where you look, up to sixteen metres off.
func _distract(sim: TownSim, c: Cmd) -> void:
	if cool.howl > 0.0 or not _pay("howl"):
		sim.tell("no", pos, {}, id)
		return
	cool.howl = 7.0
	var at := pos + Vector2(-sin(yaw), -cos(yaw)) * 16.0
	at = at.clamp(TownMap.BOUNDS.position, TownMap.BOUNDS.end)
	sim.tell(["howl", "knock", "folk_scream", "weep"][clampi(c.slot, 0, 3)], at, {who = People.NEIGHBOURS[pick], from = at})

func _sabotage(sim: TownSim) -> void:
	if cool.cut > 0.0 or lakas < COST.cut:
		sim.tell("no", pos, {}, id)
		return
	if sim.gen.running and pos.distance_to(Vector2(2.55, 7.5)) < 3.4:
		sim.gen.break_down()
		sim.tell("gen_stop", Vector2(2.55, 7.5))
	elif sim.grid and pos.distance_to(TownMap.FUSE) < 3.0:
		sim.grid = false
		sim.tell("fuse_blows", TownMap.FUSE)
	else:
		var hit := false
		for i in TownMap.CAMS.size():
			if sim.cams_ok[i] and pos.distance_to(TownMap.CAMS[i].fix) < 2.5:
				sim.cams_ok[i] = false
				sim.tell("cam_breaks", TownMap.CAMS[i].fix, {cam = i})
				hit = true
				break
		if not hit:
			sim.tell("no", pos, {}, id)
			return
	lakas -= COST.cut
	cool.cut = 12.0
