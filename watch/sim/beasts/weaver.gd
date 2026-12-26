class_name Weaver
extends Beast
## The mambabarang. Three fights in one: behind his dolls, among his images, and inside his swarm, where he goes for the lamp.
## He never trades blows for long. What he leans on can always be taken from him: the dolls, the dark, his concentration.

const SPLIT := 0.62                 ## Share of health where he multiplies.
const LAST := 0.30                  ## And where the insects take him.
const SHIELD := 0.22                ## What is left of a wound while a doll stands.
const DOLLS := 3
const STAFF := 0.30                 ## What gets past the staff while he stands ready.
const BREAK := 70.0                 ## Hurt that breaks his hold on the lamp.

var stage := 1
var dolls := 0
var lies := 0
var pressed := 0.0                  ## Hurt since he last slipped away.
var _near := 0.0
var _split_in := 0.0
var _lamp_in := 9.0
var _held := 0.0
var _to := Vector2.ZERO

func ring_at() -> float:
	return 6.4 if stage < 3 else 3.0

func arrive() -> void:
	for i in DOLLS:
		var at := battle.field.near(pos + Vector2.from_angle(TAU * i / DOLLS + 0.5) * 9.0)
		battle.spawn("manika", at, "guard", -1).go("still")
		dolls += 1

func _seek() -> Fighter:
	var best: Fighter = null
	for f: Fighter in battle.fighters.values():
		if f.alive() and (best == null or pos.distance_to(f.pos) < pos.distance_to(best.pos)):
			best = f
	return best

func choose() -> void:
	prey = _seek()
	if state in ["travel", "guard"] and prey:
		go("circle")
	elif state in ["circle", "close"] and not prey:
		go("travel")

func _may(name: String, d: float) -> bool:
	if stage == 3:
		return name in ["tungkod", "sakmal"] and (name != "sakmal" or d > 2.2) or name == "hukay" and d > 3.0
	return name == "tungkod" or name in ["kulisap", "hukay"] and d > 2.6

func step(dt: float) -> void:
	if prey:
		_near = _near + dt if pos.distance_to(prey.pos) < 3.2 else maxf(0.0, _near - dt)
	if stage == 2:
		_split_in -= dt
	elif stage == 3:
		_lamp_in -= dt
	super(dt)

func act(dt: float) -> void:
	match state:
		"swarm":                       # nothing but insects, on their way somewhere else
			pos = pos.lerp(_to, 1.0 - exp(-5.0 * dt)) if span - t > dt else _to
			if t >= span:
				_land()
			return
		"split":
			if t >= span:
				_multiply()
			return
		"hinga":
			_breathe_in(dt)
			return
	if state in ["circle", "close"]:
		# He changes when he is next on his feet, so an opening is never cut short.
		if stage == 1 and hp < most * SPLIT:
			_go_two()
			return
		if stage == 2 and hp < most * LAST:
			_go_three()
			return
		if _near > 1.5 or pressed > (70.0 if stage < 3 else 110.0):
			# Whoever crowds him is left standing where the ground opens.
			battle.dig(self, pos, 0.90)
			if stage == 3:
				_near = 0.0
				pressed = 0.0
				rest_left = 0.4
				return super(dt)
			slip_away()
			return
		if stage == 2 and _split_in <= 0.0 and lies == 0:
			battle.release(self)
			go("split", 1.1)
			battle.tell("splits", pos, {who = id})
			return
		if stage == 3 and _lamp_in <= 0.0:
			_lamp_in = 26.0
			_to = battle.field.near(Field.FRONT + Vector2(0, -0.6))
			_vanish("hinga")
			return
	super(dt)

func _close(dt: float) -> void:
	# He casts from where he is; only the swarm runs at people.
	if stage < 3 and prey:
		var d := pos.distance_to(prey.pos)
		turn_to(prey.pos, 9.0)
		var name := pick(d) if battle.field.sight(pos, prey.pos) else ""
		if name != "":
			start(name)
			return
		if t > 1.6:
			slip_away()
		return
	super(dt)

func finish() -> void:
	super()
	rest_left = {1: 1.0, 2: 0.9, 3: 0.4}[stage] * battle.rng.randf_range(0.8, 1.4)
	if battle.rng.randf() < 0.5:
		side = -side

# --- coming and going

var _then := ""

func slip_away() -> void:
	var best := pos
	var far := -1.0
	for i in 8:
		var at := battle.field.near(Field.PLAZA + Vector2.from_angle(TAU * i / 8.0 + battle.rng.randf()) * battle.rng.randf_range(4.0, 11.0))
		var near := INF
		for f: Fighter in battle.fighters.values():
			near = minf(near, at.distance_to(f.pos))
		var worth := -absf(near - 7.5)
		if far == -1.0 or worth > far:
			far = worth
			best = at
	_to = best
	_vanish("")

func _vanish(then: String) -> void:
	battle.release(self)
	_then = then
	_near = 0.0
	pressed = 0.0
	go("swarm", 0.85)
	battle.tell("swarm", pos, {who = id})

func _land() -> void:
	pos = _to
	vel = Vector2.ZERO
	battle.tell("lands", pos, {who = id})
	if _then == "hinga":
		_then = ""
		_held = 0.0
		go("hinga", 8.0)
		battle.tell("drinks", pos, {who = id})
		return
	go("circle")
	rest_left = 0.55

## He draws the light out of the lamp until somebody hurts him enough.
func _breathe_in(dt: float) -> void:
	turn_to(Field.LAMP, 8.0)
	battle.dim((2.6 if battle.level == "bangungot" else 2.0) * dt, null)
	if _held > BREAK:
		stun(3.2, false)
		battle.tell("choked", pos, {who = id})
	elif t >= span:
		go("circle")

func _multiply() -> void:
	_split_in = 24.0
	for i in 2 + mini(1, battle.fighters.size() - 1):
		var at := battle.field.near(pos + Vector2.from_angle(face + TAU * (i + 1) / 4.0) * 3.5)
		var o := battle.spawn("larawan", at, "hunt", -1)
		o.face = face
		o.go("circle")
		o.rest_left = 1.0 + 0.8 * i
		lies += 1
	slip_away()

func lie_gone() -> void:
	lies = maxi(0, lies - 1)

# --- being hurt

func doll_broken(at: Vector2) -> void:
	dolls = maxi(0, dolls - 1)
	battle.tell("doll", at, {left = dolls})
	if hp <= 0.0:
		return
	if dolls == 0:
		stun(3.2, false)
		hp = maxf(1.0, hp - most * 0.08)
		battle.tell("bare", pos, {who = id})

func soften(n: float, _type: String) -> float:
	if state in ["swarm", "split"]:
		return n * 0.15
	if dolls > 0:
		return n * SHIELD
	return n

## Without his dolls he uses the staff. It is down while he strikes and just after, it does not reach behind him,
## and it does not hold a heavy blow. Swinging at him without looking gets nowhere.
func ready_for(from: Vector2) -> bool:
	return dolls == 0 and state in ["circle", "close"] and facing().dot(pos.direction_to(from)) > 0.1

func harm(amount: float, type: String, push: float, from: Vector2, by: Fighter, quiet := false) -> float:
	if by and push < 40.0 and type in ["talim", "tusok", "latigo"] and ready_for(from):
		amount *= STAFF
		push *= 0.2
		battle.tell("staff", pos, {who = id, by = by.id})
	if stage == 3 and type == "apoy":
		amount *= 1.6                   # dry wings
	var n := super(amount, type, push if state != "swarm" else 0.0, from, by, quiet)
	pressed += n
	_held += n
	return n

func _go_two() -> void:
	stage = 2
	for o: Beast in battle.beasts.duplicate():
		if o.kind == "manika":
			battle.remove(o)
	dolls = 0
	_split_in = 0.0
	battle.tell("images", pos, {who = id})
	slip_away()

func _go_three() -> void:
	stage = 3
	for o: Beast in battle.beasts.duplicate():
		if o.kind == "larawan":
			(o as Lie).scatter(false)
	lies = 0
	_lamp_in = 9.0
	battle.tell("devoured", pos, {who = id})
	slip_away()

func row() -> Array:
	return super() + [stage, dolls]
