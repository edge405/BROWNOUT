class_name Beast
extends RefCounted
## Something that hunts. One mind for all of them: travel, sense, take a place around the prey, wait for a turn,
## wind up, strike, recover. Kinds override what makes them themselves.

const FREE := ["travel", "circle", "close", "lie", "guard", "flee", "break", "feed"]
const THINK := 0.14
const TURN_LOCK := 0.20             ## A blow stops following its target this long before it lands.

var battle: Battle
var id := 0
var kind := ""
var spec := {}
var pos := Vector2.ZERO
var y := 0.0
var vel := Vector2.ZERO
var face := 0.0
var hp := 1.0
var most := 1.0
var poise := 1.0
var radius := 0.3
var state := "travel"
var t := 0.0
var span := 0.0
var blow := ""                      ## Name of the attack in progress.
var attack := {}
var prey: Fighter
var role := "hunt"                  ## hunt, siege or guard
var nest := -1
var goal := Vector2.ZERO
var way := PackedVector2Array()
var side := 1.0                     ## Which way round it likes to circle.
var burn := 0.0
var slow := 0.0
var lit := 0.0                      ## Seconds of being plainly lit, for ghosts and shy things.
var cowed := 0.0                    ## Until light can make it flinch again.
var rest_left := 0.0                ## Before it asks to attack again.
var angry := 0.0                    ## Recently hurt: siegers turn round while this lasts.
var crashed := false
var struck: Array = []
var feint := false
var stuck := 0.0
var ally := false
var _think := 0.0
var _repath := 0.0
var _poise_wait := 0.0
var _want := Vector2.ZERO           ## Where it is walking this moment.
var _pace := 0.0
var _hold := 0.0
var _bite := 0.0
var _hop_wait := 0.0

static func make(kind_: String) -> Beast:
	var b: Beast
	match kind_:
		"tiyanak": b = Imp.new()
		"tikbalang": b = Horse.new()
		"multo": b = Ghost.new()
		"kapre": b = Giant.new()
		"balo": b = Widow.new()
		"kalahati": b = Half.new()
		"santelmo": b = Flame.new()
		"barang": b = Weaver.new()
		"larawan": b = Lie.new()
		"manika": b = Doll.new()
		"bakunawa": b = Serpent.new()
		"lunok": b = Belly.new()
		"sigbin": b = Stalker.new()
		_: b = Hound.new()
	b.kind = kind_
	b.spec = Bestiary.ALL[kind_]
	b.most = b.spec.hp
	b.hp = b.most
	b.poise = b.spec.poise
	b.radius = b.spec.radius
	return b

func facing() -> Vector2:
	return Vector2(-sin(face), -cos(face))

func solid() -> bool:
	return hp > 0.0 and y < 1.2

func open() -> bool:
	## Helpless: blows on it count double.
	return state == "stun"

func center() -> Vector3:
	return Vector3(pos.x, y + float(spec.high) * 0.55, pos.y)

func head() -> Vector3:
	return Vector3(pos.x, y + float(spec.high) * 0.88, pos.y) + Vector3(facing().x, 0, facing().y) * 0.12

func go(to: String, long := 0.0) -> void:
	state = to
	t = 0.0
	span = long

func step(dt: float) -> void:
	t += dt
	rest_left = maxf(0.0, rest_left - dt)
	angry = maxf(0.0, angry - dt)
	slow = maxf(0.0, slow - dt)
	lit = maxf(0.0, lit - dt)
	cowed = maxf(0.0, cowed - dt)
	_poise_wait = maxf(0.0, _poise_wait - dt)
	_hop_wait = maxf(0.0, _hop_wait - dt)
	if _poise_wait == 0.0:
		poise = minf(spec.poise, poise + spec.poise * 0.5 * dt)
	if burn > 0.0:
		burn -= dt
		harm(Armory.FIRE.burn * dt, "apoy", 0.0, pos, null, true)
		if hp <= 0.0:
			return
	_think -= dt
	_repath -= dt
	if _think <= 0.0:
		_think = THINK
		choose()
	_want = Vector2.ZERO
	_pace = 0.0
	act(dt)
	_walk(dt)

# --- deciding

func choose() -> void:
	prey = _seek()
	if not state in FREE:
		return
	if state == "lie":
		if prey and pos.distance_to(prey.pos) < 4.6:
			spring()
		return
	if state == "flee":
		return
	if prey and _cares(prey):
		if state in ["travel", "guard", "break", "feed"]:
			go("circle")
	elif state in ["circle", "close"]:
		go("guard" if role == "guard" else "travel")
		_repath = 0.0

func spring() -> void:
	role = "hunt"
	battle.tell("ambush", pos, {who = id, kind = kind})
	go("circle")
	rest_left = 0.25

func _seek() -> Fighter:
	var best: Fighter = null
	var near := INF
	for f: Fighter in battle.fighters.values():
		if not f.alive():
			continue
		var d := pos.distance_to(f.pos)
		var reach: float = spec.sense * (1.35 if f.torch else 1.0) * (2.0 if angry > 0.0 or battle.phase == "boss" and spec.get("boss", false) else 1.0)
		if prey == f and state in ["circle", "close"]:
			reach *= 1.4
		if d < near and d < reach and (d < 3.0 or battle.field.sight(pos, f.pos)):
			near = d
			best = f
	return best

func _cares(f: Fighter) -> bool:
	if role == "guard":
		return pos.distance_to(f.pos) < 9.5 or angry > 0.0
	if role == "siege":
		return angry > 0.0 or pos.distance_to(f.pos) < 2.6
	return true

## Picks a blow for this distance. The better the pack knows you, the worse the choice suits you.
func pick(d: float) -> String:
	var bag: Array = []
	for n: String in spec.attacks:
		var a: Dictionary = spec.attacks[n]
		if d <= a.from + 0.2 and _may(n, d):
			var w := 1.0
			if a.red:
				w = 0.30 + 1.1 * battle.habit("guard")
			bag.append([n, w])
	var sum := 0.0
	for b: Array in bag:
		sum += b[1]
	var roll := battle.rng.randf() * sum
	for b: Array in bag:
		roll -= b[1]
		if roll <= 0.0:
			return b[0]
	return ""

func _may(_name: String, _d: float) -> bool:
	return true

func start(name: String) -> void:
	blow = name
	attack = spec.attacks[name]
	struck.clear()
	crashed = false
	# A blow from outside the prey's view gives longer warning.
	var unseen := prey != null and prey.facing().dot((pos - prey.pos).normalized()) < 0.15
	var long: float = attack.wind * battle.wind_scale * (1.28 if unseen else 1.0)
	if battle.habit("dodge") > 0.45 and not attack.get("line", false):
		long += battle.rng.randf_range(0.0, 0.30)          # held back, to catch an early dodge
	go("wind", long)
	battle.tell("windup", pos, {who = id, kind = kind, blow = blow, red = attack.red, long = long, unseen = unseen, at = prey.id if prey else 0})

# --- doing

func act(dt: float) -> void:
	match state:
		"travel": _travel(dt)
		"guard": _stand(dt)
		"circle": _circle(dt)
		"close": _close(dt)
		"wind": _windup(dt)
		"strike": _striking(dt)
		"rest", "stun", "flinch", "cower":
			if t >= span:
				go("circle" if prey else "travel")
				_repath = 0.0
		"flee": _flee(dt)
		"break": _break(dt)
		"feed": _feed(dt)
		"hop": _hop(dt)

func _travel(_dt: float) -> void:
	goal = Field.LAMP if not ally else battle.ally_post(self)
	if role == "guard" and nest >= 0:
		goal = battle.nests[nest].at
		if pos.distance_to(goal) < 3.0:
			go("guard")
			return
	if not ally and pos.distance_to(Field.LAMP) < 1.35:
		go("feed")
		_bite = 0.6
		return
	follow(spec.speed * 0.72)

func _stand(dt: float) -> void:
	# Pacing beside the nest.
	_hold -= dt
	if _hold <= 0.0:
		_hold = battle.rng.randf_range(1.5, 4.0)
		goal = battle.field.near(battle.nests[nest].at + Vector2.from_angle(battle.rng.randf() * TAU) * 2.4) if nest >= 0 else pos
	if pos.distance_to(goal) > 0.5:
		walk_to(goal, spec.speed * 0.25)

func follow(pace: float) -> void:
	if _repath <= 0.0 or way.is_empty():
		_repath = 0.8 + 0.3 * battle.rng.randf()
		way = battle.field.path(pos, goal)
	while way.size() > 1 and pos.distance_to(way[0]) < 0.45:
		way.remove_at(0)
	if not way.is_empty():
		walk_to(way[0], pace)

func walk_to(at: Vector2, pace: float) -> void:
	_want = pos.direction_to(at)
	_pace = pace
	turn_to(at, 9.0)

func turn_to(at: Vector2, rate: float) -> void:
	var d := at - pos
	if d.length_squared() > 0.0004:
		face = lerp_angle(face, atan2(-d.x, -d.y), 1.0 - exp(-rate * Battle.TICK))

## Someone who only swings is let swing: out of reach, and then in, while the blade is still going the other way.
func _baited(d: float) -> bool:
	if _hop_wait > 0.0 or most > 200.0 or d > 3.3 or not prey.act in ["wind", "strike"] or battle.habit("mash") < 0.6:
		return false
	_hop_wait = 1.6
	go("hop", 0.26)
	return true

func _hop(dt: float) -> void:
	if prey:
		turn_to(prey.pos, 12.0)
		pos = battle.field.slide(pos, (pos - prey.pos).normalized() * 7.5 * dt, radius)
	if t >= span:
		rest_left = 0.0
		if prey and battle.ask(self):
			var name := pick(pos.distance_to(prey.pos))
			if name != "":
				start(name)
				return
		go("close" if prey else "travel")

## Waiting for a turn: hold a distance, and drift towards wherever the prey is not looking.
func _circle(dt: float) -> void:
	if not prey:
		return
	var d := pos.distance_to(prey.pos)
	if not battle.field.sight(pos, prey.pos):
		goal = prey.pos
		follow(spec.speed * 0.9)
		return
	if _baited(d):
		return
	if rest_left <= 0.0 and battle.ask(self):
		go("close")
		return
	var ring := ring_at()
	var from := pos - prey.pos
	var behind := (-prey.facing()).angle()
	var gap := wrapf(behind + side * battle.fan(self) - from.angle(), -PI, PI)
	var along := clampf(gap * 1.6, -1.0, 1.0)
	var out := clampf((ring - d) * 1.2, -1.0, 1.0)
	var dir := from.normalized() * out + from.orthogonal().normalized() * -along
	if dir.length() > 0.25:
		_want = dir.normalized()
		_pace = spec.speed * (0.85 if absf(ring - d) > 1.5 else 0.42)
	turn_to(prey.pos, 8.0)
	_hold -= dt

func ring_at() -> float:
	return 4.0

func _close(_dt: float) -> void:
	if not prey:
		go("travel")
		return
	var d := pos.distance_to(prey.pos)
	if _baited(d):
		return
	var name := pick(d) if battle.field.sight(pos, prey.pos) else ""
	if name != "":
		start(name)
		return
	if t > 4.0:
		rest_left = 0.8
		go("circle")
		return
	if d < 8.0 and battle.field.sight(pos, prey.pos):
		var line := pos.direction_to(prey.pos)
		if battle.habit("ranged") > 0.4 and d > 3.0:        # it has been shot at before
			line = line.rotated(sin(battle.t * 5.2 + id * 1.7) * 0.75)
		walk_to(pos + line, spec.speed)
	else:
		goal = prey.pos
		follow(spec.speed)

func _windup(_dt: float) -> void:
	if prey and t < span - TURN_LOCK:
		turn_to(prey.pos, 10.0)
	if t >= span:
		go("strike", attack.live)
		battle.tell("strike", pos, {who = id, kind = kind, blow = blow})
		if attack.has("throws"):
			battle.hurl(self)

func _striking(dt: float) -> void:
	var dash: float = attack.dash
	if dash > 0.0:
		var from := pos
		pos = battle.field.slide(pos, facing() * dash * dt, radius)
		vel = facing() * dash
		if attack.get("line", false):
			_plough(from, dash * dt)
			if state != "strike":
				return
	if attack.reach > 0.0:
		battle.land(self)
	if state == "strike" and t >= span:
		if attack.has("chain") and prey and pos.distance_to(prey.pos) < 3.4:
			start(attack.chain)
		else:
			finish()

func _plough(_from: Vector2, _want_: float) -> void:
	pass

func finish() -> void:
	var a := attack
	go("rest", a.rest)
	rest_left = battle.rng.randf_range(0.5, 1.4)
	battle.release(self)

func _flee(_dt: float) -> void:
	var home := battle.nearest_nest(pos)
	if home < 0 or t > 14.0:
		role = "hunt"
		go("circle" if prey else "travel")
		return
	goal = battle.nests[home].at
	if pos.distance_to(goal) < 2.6:
		hp = minf(most, hp + 7.0 * Battle.TICK)
		if hp > most * 0.85:
			nest = home
			role = "guard"
			go("guard")
		return
	follow(spec.speed * 1.08)

func _break(dt: float) -> void:
	var b: Dictionary = battle.builds.get(int(span), {})
	if b.is_empty():
		go("travel")
		_repath = 0.0
		return
	turn_to(b.pos, 8.0)
	_bite -= dt
	if _bite <= 0.0:
		_bite = 0.85
		battle.batter(b, _strength() * 2.2, self)

func _feed(dt: float) -> void:
	turn_to(Field.LAMP, 8.0)
	if pos.distance_to(Field.LAMP) > 1.7:
		go("travel")
		return
	_bite -= dt
	if _bite <= 0.0:
		_bite = 1.15
		battle.dim(_strength() * 0.62, self)

func _strength() -> float:
	return {"tiyanak": 4.0, "aso": 7.0, "multo": 7.5, "tikbalang": 14.0, "kapre": 20.0, "balo": 13.0}.get(kind, 5.0)

func _walk(dt: float) -> void:
	var push := _want * _pace * (0.45 if slow > 0.0 else 1.0)
	for o in battle.beasts:
		if o != self and o.y < 1.2:
			var d := pos - o.pos
			var l := d.length()
			var gap := radius + o.radius + 0.25
			if l < gap:
				push += (d / l if l > 0.01 else Vector2.from_angle(id * 1.3)) * (gap - l) * 5.0
	if state == "strike" and attack.dash > 0.0:
		return
	vel = vel.lerp(push, 1.0 - exp(-9.0 * dt))
	if vel.length() < 0.02:
		return
	var from := pos
	pos = battle.field.slide(pos, vel * dt, minf(radius, 0.3), walls_too())
	y = lerpf(y, 0.95 if Field.on_sill(pos) else 0.0, 1.0 - exp(-10.0 * dt))
	if state == "travel" and _pace > 0.0:
		stuck = stuck + dt if pos.distance_to(from) < _pace * dt * 0.3 else maxf(0.0, stuck - dt * 2.0)
		if stuck > 0.25:
			var b := battle.barrier_near(pos, 1.3)
			if not b.is_empty():
				stuck = 0.0
				go("break", b.id)
				_bite = 0.4
			elif stuck > 2.0:
				stuck = 0.0
				pos = battle.field.near(pos)
				_repath = 0.0

func walls_too() -> Array:
	return battle.field.blocking()

# --- being hurt

## Returns the damage done. `quiet` is for burning, which neither staggers nor speaks.
func harm(amount: float, type: String, push: float, from: Vector2, by: Fighter, quiet := false) -> float:
	if hp <= 0.0:
		return 0.0
	var n: float = amount * float(spec.weak.get(type, 1.0))
	n = soften(n, type)
	hp -= n
	if state == "lie":
		spring()
	angry = 6.0
	if by:
		by.tally.dealt += n
		if not prey:
			prey = by
	if hp <= 0.0:
		hp = 0.0
		die(by, type)
		return n
	if not quiet:
		poise -= push
		_poise_wait = 1.6
		vel += (pos - from).normalized() * minf(push * 0.10, 4.0) * (0.35 if most > 140.0 else 1.0)
		if poise <= 0.0:
			poise = spec.poise
			stun(1.05 if most > 140.0 else 0.85, false)
		elif most < 100.0 and push > 9.0 and state in ["circle", "close", "travel", "guard"]:
			go("flinch", 0.20)
	_after_hurt()
	return n

func soften(n: float, _type: String) -> float:
	return n

func _after_hurt() -> void:
	pass

func stun(long: float, parried: bool) -> void:
	if hp <= 0.0:
		return
	battle.release(self)
	go("stun", long)
	poise = spec.poise
	battle.tell("stagger", pos, {who = id, kind = kind, parried = parried, long = long})

func die(by: Fighter, type: String) -> void:
	battle.release(self)
	state = "dead"
	battle.slain(self, by, type)

## Everything the view and the network need.
func row() -> Array:
	return [id, kind, pos.x, pos.y, y, face, state, t, span, blow, hp / most, vel.length(), lit, burn, 1 if ally else 0, side]

func still() -> bool:
	return spec.get("still", false)
