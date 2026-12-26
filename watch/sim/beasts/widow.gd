class_name Widow
extends Beast
## The manananggal. Three fights in one: whole and on her feet, torn and in the air, then on the ground with nothing to lose.
## The half she leaves behind is the way to end it early.

const TEAR := 0.62                  ## Share of health where she comes apart.
const LAST := 0.28                  ## And where she comes down for good.
const HIGH := 4.4

var stage := 1
var lift := 100.0                    ## Holds her up. Shots and blows wear it down.
var half: Beast
var defend := 0.0
var _calls := 0
var _rose := 0.0
var _miss := 0

func _init() -> void:
	role = "hunt"

func flying() -> bool:
	return stage == 2 and not state in ["stun", "land"]

func ring_at() -> float:
	return 3.4 if stage != 2 else 7.5

func choose() -> void:
	prey = _seek()
	if not state in FREE:
		return
	if prey:
		if state in ["travel", "guard"]:
			go("circle")
	elif state != "travel" and state != "feed":
		go("travel")

func _seek() -> Fighter:
	# She always knows where you are.
	var best: Fighter = null
	for f: Fighter in battle.fighters.values():
		if f.alive() and (best == null or pos.distance_to(f.pos) < pos.distance_to(best.pos)):
			best = f
	return best

func _may(name: String, d: float) -> bool:
	match stage:
		1: return name in ["kalmot", "yakap", "pagaspas"] and (name != "yakap" or d > 2.4)
		2: return name == "sisid" and d > 3.0 or name == "tili" and d > 3.0
	return name in ["kalmot", "dila", "huli", "yakap"] and (name != "yakap" or d > 2.8) and (name != "dila" or d > 2.2)

func step(dt: float) -> void:
	defend = maxf(0.0, defend - dt)
	if stage == 2:
		lift = minf(100.0, lift + 4.0 * dt)
	super(dt)
	if hp <= 0.0:
		return
	var up := HIGH + 0.5 * sin(battle.t * 1.3) if flying() else 0.0
	if state == "strike" and blow == "sisid":
		var p := t / span
		up = lerpf(HIGH, 0.35, smoothstep(0.0, 0.42, p)) if p < 0.7 else lerpf(0.35, 2.6, (p - 0.7) / 0.3)
		y = lerpf(y, up, 1.0 - exp(-14.0 * dt))
	elif state == "wind" and blow == "sisid":
		y = lerpf(y, HIGH + 1.0, 1.0 - exp(-4.0 * dt))
	else:
		y = lerpf(y, up, 1.0 - exp((-9.0 if up < y else -2.6) * dt))

func act(dt: float) -> void:
	match state:
		"tear":
			if t >= span:
				_apart()
			return
		"land":
			if t >= span:
				go("circle")
			return
	if stage == 2 and state in ["circle", "close"] and prey:
		_wheel(dt)
		return
	super(dt)

## Overhead: wide circles, then a dive from wherever you are not facing.
func _wheel(_dt: float) -> void:
	var from := pos - prey.pos
	var d := from.length()
	var dir := from.normalized() * clampf((ring_at() - d) * 0.5, -1.0, 1.0) + from.orthogonal().normalized() * side
	_want = dir.normalized()
	_pace = 5.6
	turn_to(prey.pos, 6.0)
	if rest_left > 0.0 or t < 0.9:
		return
	if defend > 0.0 or battle.rng.randf() < 0.62 + 0.1 * _miss:
		start("sisid")
	else:
		start("tili")

func _walk(dt: float) -> void:
	if flying():
		# Roofs and walls are beneath her.
		if state != "strike":
			vel = vel.lerp(_want * _pace, 1.0 - exp(-3.0 * dt))
			pos += vel * dt
		pos = pos.clamp(Field.BOUNDS.position + Vector2.ONE * 2.0, Field.BOUNDS.end - Vector2.ONE * 2.0)
		return
	super(dt)

func _striking(dt: float) -> void:
	if blow == "sisid":
		pos += facing() * float(attack.dash) * dt
		pos = pos.clamp(Field.BOUNDS.position + Vector2.ONE * 2.0, Field.BOUNDS.end - Vector2.ONE * 2.0)
		if y < 1.9:
			battle.land(self)
		if state == "strike" and t >= span:
			_miss = 0 if not struck.is_empty() else _miss + 1
			finish()
		return
	super(dt)

func finish() -> void:
	super()
	rest_left = {1: 0.9, 2: 1.5, 3: 0.55}[stage] * battle.rng.randf_range(0.8, 1.4)
	if stage == 1 and battle.rng.randf() < 0.5:
		side = -side
	if stage == 2 and _calls < battle.config.get("calls", 2) and battle.rng.randf() < 0.30:
		_calls += 1
		battle.summon(self)

func soften(n: float, _type: String) -> float:
	return n * (0.15 if state == "tear" else 1.0)

func _after_hurt() -> void:
	if stage == 1 and hp < most * TEAR and state != "tear":
		battle.release(self)
		go("tear", 2.6)
		battle.tell("tear", pos, {who = id})
	elif stage == 2 and hp < most * LAST:
		_down_for_good(false)

func harm(amount: float, type: String, push: float, from: Vector2, by: Fighter, quiet := false) -> float:
	if flying() and not quiet:
		lift -= push * 1.35
		if lift <= 0.0:
			lift = 100.0
			var n := super(amount, type, 0.0, from, by, quiet)
			if hp > 0.0 and stage == 2:
				stun(3.4, false)
				battle.tell("felled", pos, {who = id})
			return n
		push = 0.0
	return super(amount, type, push, from, by, quiet)

func _apart() -> void:
	stage = 2
	lift = 100.0
	half = battle.spawn("kalahati", pos, "guard", -1)
	half.face = face
	battle.tell("apart", pos, {who = id, half = half.id})
	go("circle")
	rest_left = 1.6

## Her other half is dead, or she is nearly so.
func _down_for_good(orphaned: bool) -> void:
	if stage == 3:
		return
	stage = 3
	battle.release(self)
	if orphaned:
		hp = minf(hp, most * 0.34)
		stun(3.6, false)
	else:
		go("land", 1.6)
		if half and half.hp > 0.0:
			# Whole again: she takes some of it back.
			hp = minf(most, hp + most * 0.10)
			battle.remove(half)
			battle.tell("rejoin", pos, {who = id})
	battle.tell("last", pos, {who = id, orphaned = orphaned})

func half_hurt() -> void:
	if stage == 2 and defend <= 0.0 and state in ["circle", "close"]:
		defend = 7.0
		rest_left = 0.0

func half_dead() -> void:
	_down_for_good(true)

func row() -> Array:
	return super() + [stage, 1 if stage == 1 or stage == 3 and not battle.tally.half and (half == null or half.hp > 0.0) else 0]
