class_name Serpent
extends Beast
## The bakunawa. It has eaten the lights of the village and wants the last one, and then the moon.
## In the air nothing sharp reaches it: noise brings it down, as it always has. On the ground its scales turn most of a
## blow, but what it swallowed shines through its belly, and that is where it can be hurt.

const GROUND := 0.70                ## Share of health where it stops keeping to the air.
const MOON := 0.36                  ## And where it swallows the moon.
const HIGH := 5.0
const LINKS := 12
const GAP := 0.78                   ## Metres between two links of the body.
const SCALES := 0.45                ## What a blow anywhere but the belly is worth.
const COUGH := 0.075                ## Hurt to the belly that makes it bring some of the light back up, as a share of its health.
const BANG := 0.62                  ## Noise of one pot. Two in quick succession bring it down.
const QUIET := 0.030                ## Noise that dies away each second.
const THIRST := 6.0                 ## How much faster the lamp burns while the moon is gone.
const FALL := 3.4                   ## Seconds it lies there.

var stage := 1
var up := true
var noise := 0.0
var coil := PackedVector3Array()
var belly: Beast
var glow := 5.0                     ## Which link the light is in.
var gulped := 0.0
var _low := 0.0                     ## Seconds left near the ground, in the first stage.
var _hungry := 16.0
var _phase := 0.0
var _inside := false

func arrive() -> void:
	y = HIGH
	for i in LINKS:
		coil.append(Vector3(pos.x, HIGH, pos.y) - Vector3(facing().x, 0, facing().y) * GAP * (i + 1))
	belly = battle.spawn("lunok", pos, "guard", -1)
	belly.go("still")
	_carry()

func flying() -> bool:
	return up and state != "stun"

func ring_at() -> float:
	return 8.0 if up else 3.8

func choose() -> void:
	prey = _seek()
	if state in ["travel", "guard", "feed"] and (prey or up):
		go("circle")

func _seek() -> Fighter:
	var best: Fighter = null
	for f: Fighter in battle.fighters.values():
		if f.alive() and (best == null or pos.distance_to(f.pos) < pos.distance_to(best.pos)):
			best = f
	return best

func _may(name: String, d: float) -> bool:
	if up:
		return name in ["sisid", "buga"] and d > 3.0
	match name:
		"tuka": return true
		"hambalos": return d < 3.6
		"daluhong": return d > 4.2
		"hukay": return stage == 3 and d > 3.0
	return false

func step(dt: float) -> void:
	noise = maxf(0.0, noise - QUIET * dt)
	_low = maxf(0.0, _low - dt)
	_phase += dt * 0.35
	if state in ["circle", "close", "travel"]:
		_hungry -= dt
	super(dt)
	if hp <= 0.0:
		return
	var want := 0.0
	var rate := 9.0
	if state == "strike" and blow == "sisid":
		var p := t / span
		want = lerpf(HIGH, 0.35, smoothstep(0.0, 0.42, p)) if p < 0.7 else lerpf(0.35, 2.6, (p - 0.7) / 0.3)
		rate = 14.0
	elif state == "wind" and blow == "sisid":
		want = HIGH + 1.0
		rate = 4.0
	elif state in ["hover", "swallow"]:
		want = 4.4 if state == "hover" else HIGH + 3.0 * sin(PI * t / span)
		rate = 3.0
	elif flying():
		want = HIGH + 0.4 * sin(battle.t * 1.1)
		rate = 2.4
	y = lerpf(y, want, 1.0 - exp(-rate * dt))
	_drag(dt)
	_carry()

## The body follows the head, link by link, and comes to rest when it does.
func _drag(dt: float) -> void:
	var before := Vector3(pos.x - facing().x * 0.45, y + 0.15, pos.y - facing().y * 0.45)
	for i in coil.size():
		var c := coil[i]
		if not flying():
			c.y = lerpf(c.y, 0.0, 1.0 - exp(-7.0 * dt))
		var d := c - before
		var l := d.length()
		if l > GAP:
			c = before + d * (GAP / l)
		coil[i] = c
		before = c

func _carry() -> void:
	glow = 5.0 + 3.0 * sin(_phase)
	if not belly:
		return
	var i := int(glow)
	var c := coil[i].lerp(coil[i + 1], glow - i)
	belly.pos = Vector2(c.x, c.z)
	belly.y = c.y
	belly.face = face

func act(dt: float) -> void:
	match state:
		"hover":
			_swallow_light(dt)
			return
		"rise":
			if t >= span:
				go("circle")
				rest_left = 0.8
			return
		"swallow":
			pos = pos.lerp(Field.PLAZA + Vector2(0, 9), 1.0 - exp(-1.2 * dt))
			if t >= span:
				battle.tell("moon_gone", pos, {who = id})
				battle.summon(self, "sigbin")
				up = false
				go("circle")
				rest_left = 1.2
			return
	if state in ["circle", "close"]:
		# It changes when it is next free to, so an opening is never cut short.
		if stage == 1 and hp < most * GROUND:
			stage = 2
			_hungry = maxf(_hungry, 12.0)
			up = false
			battle.release(self)
			battle.tell("grounded", pos, {who = id})
		elif stage == 2 and hp < most * MOON:
			stage = 3
			_hungry = 18.0
			battle.release(self)
			up = true
			go("swallow", 3.4)
			battle.tell("moon", pos, {who = id})
			return
		elif _hungry <= 0.0:
			_hungry = 26.0
			battle.release(self)
			up = true
			noise = 0.0
			go("hover", 11.0)
			battle.tell("lamon", pos, {who = id})
			return
		elif stage == 1 and not up and _low <= 0.0:
			up = true
			battle.release(self)
			go("rise", 1.2)
			battle.tell("rises", pos, {who = id})
			return
	if up and state in ["circle", "close", "travel", "feed"]:
		_wheel()
		return
	super(dt)

## Overhead: wide circles, then down from wherever you are not looking, or water from its mouth.
func _wheel() -> void:
	var mid := prey.pos if prey else Field.FRONT
	var from := pos - mid
	var d := maxf(from.length(), 0.01)
	var dir := from / d * clampf((ring_at() - d) * 0.5, -1.0, 1.0) + from.orthogonal().normalized() * side
	_want = dir.normalized()
	_pace = 5.4
	turn_to(pos + _want if d > 11.0 or rest_left > 0.5 else mid, 5.0)
	if not prey or rest_left > 0.0 or t < 0.9:
		return
	turn_to(mid, 60.0)
	if d > 3.0 and d < 14.0:
		start("sisid" if stage >= 2 or battle.rng.randf() < 0.55 else "buga")

func _walk(dt: float) -> void:
	if not flying():
		super(dt)
		return
	# Roofs and walls are beneath it.
	if not state in ["strike", "hover", "swallow"]:
		vel = vel.lerp(_want * _pace, 1.0 - exp(-3.0 * dt))
		pos += vel * dt
	pos = _inside_bounds(pos)

func _inside_bounds(at: Vector2) -> Vector2:
	return at.clamp(Field.BOUNDS.position + Vector2.ONE * 2.0, Field.BOUNDS.end - Vector2.ONE * 2.0)

func _striking(dt: float) -> void:
	if blow == "sisid":
		pos = _inside_bounds(pos + facing() * float(attack.dash) * dt)
		if y < 1.8:
			battle.land(self)
		if state == "strike" and t >= span:
			finish()
		return
	super(dt)

func finish() -> void:
	var dived := blow == "sisid"
	super()
	rest_left = {1: 1.4, 2: 0.8, 3: 0.45}[stage] * battle.rng.randf_range(0.8, 1.4)
	if battle.rng.randf() < 0.4:
		side = -side
	if stage == 1:
		return
	if dived:
		up = false
	elif stage == 3 and not up and battle.rng.randf() < 0.22:
		up = true

## Its charge does not turn, and walls are harder than its head.
func _plough(from: Vector2, want: float) -> void:
	var b := battle.barrier_near(pos, 1.1)
	if not b.is_empty():
		battle.batter(b, 120.0, self)
		if battle.builds.has(b.id):
			_crash()
			return
	if t > 0.15 and from.distance_to(pos) < want * 0.45:
		_crash()

func _crash() -> void:
	crashed = true
	battle.tell("crash", pos, {who = id})
	stun(2.4, false)

## Over the store, drinking the lamp, until the noise is too much for it.
func _swallow_light(dt: float) -> void:
	pos = pos.lerp(Field.FRONT + Vector2(0, -1.0), 1.0 - exp(-2.2 * dt))
	turn_to(Field.LAMP, 6.0)
	if t > 1.6:
		battle.dim({"madali": 1.6, "tanod": 2.3, "bangungot": 2.9}[battle.level] * dt, null)
	if t >= span:
		if stage >= 2:
			up = false
		go("circle")
		rest_left = 1.0

# --- noise

## Whether a noise would trouble it now.
func hears() -> bool:
	return up and state != "swallow" and hp > 0.0

func hear(loud: float) -> void:
	if not hears():
		return
	noise += loud
	if noise >= 1.0:
		fall(FALL if loud < 1.0 else FALL + 2.0)

func fall(long: float) -> void:
	stun(long, false)
	battle.tell("felled", pos, {who = id})

func stun(long: float, parried: bool) -> void:
	if hp <= 0.0:
		return
	if up:
		up = false
		_low = 9.0
		noise = 0.0
		_hungry = maxf(_hungry, 9.0)
		long = maxf(long, 2.6)
	super(long, parried)

# --- being hurt

func soften(n: float, _type: String) -> float:
	if state == "swallow":
		return n * 0.15
	return n if _inside or open() else n * SCALES

## A blow to the belly reaches the light.
func through(amount: float, type: String, push: float, from: Vector2, by: Fighter, quiet: bool) -> float:
	_inside = true
	var was := state
	var n := harm(amount, type, push * 0.6, from, by, quiet)
	_inside = false
	if hp <= 0.0 or was in ["stun", "swallow"]:
		return n
	gulped += n
	if gulped >= COUGH * most:
		gulped = 0.0
		_phase += 2.2
		battle.brighten(7.0)
		battle.tell("cough", belly.pos, {who = id})
		stun(2.2, false)
	return n

func row() -> Array:
	return super() + [stage, coil.duplicate(), glow, 1 if up else 0, noise]
