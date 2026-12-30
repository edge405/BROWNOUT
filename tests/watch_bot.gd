class_name WatchBot
extends RefCounted
## Plays the watch through Intents, as a person would: with a reaction time, a shaky hand and a plan.
## `plan`: fair (prepares, breaks nests, meets the widow), turtle (never leaves home), rush (no preparation),
## spam (only swings), kite (only shoots).

const SKILLS := {
	"novice": {react = 0.42, slip = 0.28, parry = 0.05, block = 0.50, aim = 0.16, greed = 0.8},
	"average": {react = 0.30, slip = 0.60, parry = 0.28, block = 0.80, aim = 0.08, greed = 0.45},
	"expert": {react = 0.22, slip = 0.88, parry = 0.70, block = 0.95, aim = 0.035, greed = 0.2},
}
var id := 1
var skill := {}
var plan := "fair"
var rng := RandomNumberGenerator.new()
var _way := PackedVector2Array()
var _way_for := Vector2.INF
var _way_t := 0.0
var _tap := 0
var _answer := {}                  ## Beast id and blow start to what was decided.
var _yaw := 0.0
var _pitch := 0.0
var _built := 0
var _plan_t := 0.0
var _goal := Vector2.INF
var _hold := 0.0
var _use := false

const POSTS := [["harang", Vector2(0.0, -1.75), 0.0], ["suyak", Vector2(-1.0, -3.0), 0.0], ["suyak", Vector2(1.0, -3.0), 0.0], ["harang", Vector2(4.4, 6.0), PI * 0.5], ["guhit", Vector2(0.0, -4.0), 0.0]]

func _init(who: int, skill_: String, seed_: int, plan_ := "fair") -> void:
	id = who
	skill = SKILLS[skill_]
	plan = plan_
	rng.seed = seed_

func think(b: Battle) -> Intent:
	var c := Intent.new()
	var f: Fighter = b.fighters[id]
	c.yaw = f.yaw
	c.pitch = f.pitch
	if not f.alive() or b.over != "":
		return c
	if not f.offer.is_empty():
		c.orders.append(["charm", f.offer[rng.randi() % f.offer.size()]])
	_plan_t -= Battle.TICK
	var foe := _threat(b, f)
	if foe:
		_fight(b, f, foe, c)
	else:
		_errand(b, f, c)
	return c

func _threat(b: Battle, f: Fighter) -> Beast:
	var best: Beast = null
	var least := INF
	var guarded := b.boss is Weaver and (b.boss as Weaver).dolls > 0
	var near := 9.0 if plan != "kite" else 14.0
	for o: Beast in b.beasts:
		if o.kind == "lunok" and (b.boss as Serpent).up:
			continue
		if o.hp <= 0.0 or o.ally or o.state == "lie" or o.kind == "kalahati" and b.boss and b.boss.y < 1.5:
			continue
		var d := o.pos.distance_to(f.pos)
		var reach := 40.0 if o == b.boss or o.kind in ["manika", "larawan"] else near
		if o == b.boss and (guarded and not o.open() and d > 3.0 or b.boss is Weaver and (b.boss as Weaver).lies > 0 and d > 4.0):
			d += 25.0
		if o.kind == "kalahati":
			d += 6.0
		if o == b.boss and o.y > 2.0:
			d += 3.0
		# The boss and the dolls are marked on the screen, wherever they stand.
		if d < reach and d < least and (b.field.sight(f.pos, o.pos) or d < 3.0 or o == b.boss or o.kind == "manika"):
			best = o
			least = d
	return best

func _face(f: Fighter, at: Vector3, c: Intent, rate := 11.0) -> float:
	var to := at - f.eye()
	var yaw := atan2(-to.x, -to.z)
	var pitch := atan2(to.y, Vector2(to.x, to.z).length())
	var k := 1.0 - exp(-rate * Battle.TICK)
	c.yaw = lerp_angle(f.yaw, yaw, k)
	c.pitch = lerpf(f.pitch, pitch, k)
	return absf(wrapf(yaw - f.yaw, -PI, PI))

func _press(c: Intent, bit: int) -> void:
	# A press needs a release before it.
	if _tap != bit:
		c.bits |= bit
		_tap = bit
	else:
		_tap = 0

func _fight(b: Battle, f: Fighter, foe: Beast, c: Intent) -> void:
	var d := foe.pos.distance_to(f.pos)
	var shaky := Vector3(sin(b.t * 2.3), sin(b.t * 3.1) * 0.5, cos(b.t * 1.9)) * float(skill.aim) * d
	var off := _face(f, foe.center() + shaky, c)
	c.bits |= Intent.TORCH if foe.kind in ["multo", "tiyanak", "larawan"] else 0
	for p: Dictionary in b.pits:
		if p.at.distance_to(f.pos) < p.r + 0.5 and p.long - p.left > skill.react and int(p.id * 37) % 100 < (skill.slip + 1.0) * 50.0 * (1.0 if plan != "spam" else 0.7):
			c.move = (f.pos - p.at).normalized().rotated(c.yaw) if p.at.distance_to(f.pos) > 0.1 else Vector2(1, 0)
			if p.left < 0.22 and rng.randf() < skill.slip:
				_press(c, Intent.DODGE)
			return
	for s: Dictionary in b.shots:
		if s.by == 0 and plan != "spam" and Vector2(s.at.x, s.at.z).distance_to(f.pos) < 2.6 and s.age > skill.react and int(s.id) % 100 < skill.block * 100.0:
			_face(f, s.at, c, 24.0)
			c.bits |= Intent.GUARD
			return
	# Watch the hands of whoever is winding up.
	for o: Beast in b.beasts:
		if o.state in ["wind", "strike"] and not o.ally and o.prey == f and o.hp > 0.0:
			var od := o.pos.distance_to(f.pos)
			if od > float(o.attack.from) + 2.0:
				continue
			var key := "%d/%d" % [o.id, int((b.t - o.t) * 10.0)] if o.state == "wind" else "%d/s" % o.id
			var left: float = o.span - o.t if o.state == "wind" else 0.0
			if o.state == "strike" and _answer.get(o.id, "") == "":
				continue
			if o.state == "wind" and (not _answer.has(o.id) or _answer.get(str(o.id) + "k", "") != key):
				_answer[str(o.id) + "k"] = key
				var a := ""
				var roll := rng.randf()
				if o.attack.red:
					a = "dodge" if roll < skill.slip else ""
				elif plan == "spam":
					a = ""
				elif roll < skill.parry:
					a = "parry"
				elif roll < skill.block:
					a = "guard" if rng.randf() < 0.7 and f.stamina > 30.0 else "dodge"
				_answer[o.id] = a
			if o.t < skill.react and o.state == "wind":
				continue
			var a: String = _answer.get(o.id, "")
			var travel: float = clampf((od - o.attack.reach) / maxf(o.attack.dash, 1.0), 0.0, 0.5) if o.attack.dash > 0.0 else 0.0
			var due: float = left + travel
			if a == "parry":
				_face(f, o.center(), c, 20.0)
				if due < 0.13 + rng.randf() * 0.03:
					c.bits |= Intent.GUARD
					return
			elif a == "guard":
				_face(f, o.center(), c, 20.0)
				if due < 0.45:
					c.bits |= Intent.GUARD
					return
			elif a == "dodge" and due < 0.17:
				c.move = Vector2(1.0 if rng.randf() < 0.5 else -1.0, 0.1)
				_press(c, Intent.DODGE)
				return
			if a != "" and left < 0.5:
				return                                     # hold still for it
	if b.boss is Serpent and (b.boss as Serpent).up and foe in [b.boss, (b.boss as Serpent).belly] and plan not in ["spam", "kite", "turtle"]:
		var pot := -1
		for i in b.pots.size():
			if b.pots[i].rest <= 0.0 and (pot < 0 or f.pos.distance_to(b.pots[i].at) < f.pos.distance_to(b.pots[pot].at)):
				pot = i
		if pot >= 0:
			var at: Vector2 = b.pots[pot].at
			if f.pos.distance_to(at) > 1.3:
				_walk(b, f, at, c)
				c.bits |= Intent.RUN if f.stamina > 35.0 else 0
			else:
				_face(f, Vector3(at.x, 0.9, at.y), c, 14.0)
				if b.offer(f).get("kind", "") == "pot": _press(c, Intent.USE)
			return
	if f.hp < 42.0 and f.flasks > 0 and d > 3.0:
		_press(c, Intent.HEAL)
		return
	var air := foe.y > 1.6
	var want := "sibat" if f.calling == "mandirigma" else f.melee      # what a fighter came with
	if plan == "kite" or air or foe.kind == "santelmo" and d > 3.2 or d > 7.0 and foe == b.boss:
		want = "sumpak" if "sumpak" in f.owned and d < 8.0 and int(f.stuff.bakal) > 0 else "tirador"
	if plan == "spam":
		want = f.melee
	if f.weapon != want:
		c.weapon = want
		return
	if want == "tirador":
		if off < 0.12 or f.act == "draw":
			if f.act != "draw" or f.draw < 0.98:
				c.bits |= Intent.HIT
		var at := foe.head() + shaky
		if f.act == "draw":
			var time := at.distance_to(f.eye()) / 32.0
			_face(f, at + Vector3(foe.vel.x, 0, foe.vel.y) * time + Vector3(0, 3.0 * time * time, 0), c, 14.0)
		c.move = Vector2(sin(b.t * 0.8), 0.6 if d < 6.0 else 0.0)
		return
	if want == "sumpak":
		if off < 0.1:
			_press(c, Intent.HIT)
		return
	var reach: float = f.arms().light[0].reach
	if foe.kind in ["aso", "multo"] and d < 3.2 and int(f.stuff.asin) > 2 and off < 0.3 and rng.randf() < 0.02 and plan != "spam":
		_press(c, Intent.SALT)
	if d > reach * 0.85 + foe.radius:
		if f.stamina > 45.0 or d > 5.0 or foe.open() or plan == "spam":
			_walk(b, f, foe.pos, c, d > 6.0)
	elif d < 0.9:
		c.move = Vector2(0, 1)
	var safe: bool = foe.open() or foe.state in ["rest", "flinch", "cower", "flee", "break", "feed", "travel"] or rng.randf() < skill.greed * 0.1 or plan == "spam"
	if d < reach + foe.radius and off < 0.5 and f.stamina > (25.0 if plan != "spam" else 5.0) and (safe or f.act in ["rest", "strike"]):
		if foe.open() and foe.span - foe.t > 0.8 and f.act in ["", "wind", "charge"]:
			if f.act != "charge" or f.act_t < 0.3:
				c.bits |= Intent.HIT                    # hold for the heavy one
		else:
			_press(c, Intent.HIT)

func _walk(b: Battle, f: Fighter, to: Vector2, c: Intent, run := true) -> void:
	_way_t -= Battle.TICK
	if _way.is_empty() or _way_for.distance_to(to) > 1.0 or _way_t <= 0.0:
		_way = b.field.path(f.pos, to)
		_way_for = to
		_way_t = 1.5
	while _way.size() > 0 and f.pos.distance_to(_way[0]) < 0.35:
		_way.remove_at(0)
	var at := _way[0] if _way.size() > 0 else to
	var dir := f.pos.direction_to(at)
	c.move = dir.rotated(c.yaw)
	if run and _threat(b, f) == null:
		c.yaw = lerp_angle(f.yaw, atan2(-dir.x, -dir.y), 0.2)
		c.pitch = lerpf(f.pitch, 0.0, 0.1)
		c.move = dir.rotated(c.yaw)
		c.bits |= Intent.RUN if f.stamina > 25.0 else 0

func _errand(b: Battle, f: Fighter, c: Intent) -> void:
	if f.hp < 60.0 and f.flasks > 0:
		_press(c, Intent.HEAL)
		return
	if f.act == "search":
		c.bits |= Intent.USE
		return
	if plan == "kite" and f.weapon != "tirador":
		c.weapon = "tirador"
	var home := plan == "turtle"
	# Somebody at the lamp?
	var feeding := false
	var within := false
	for o: Beast in b.beasts:
		if o.hp > 0.0 and not o.ally and o.pos.distance_to(Field.LAMP) < 9.0 and o.role != "guard":
			feeding = true
			within = within or o.pos.y > -0.6      # the counter hides it from the street, its noise does not
	if feeding and b.phase != "boss":
		return _walk(b, f, Vector2(0.4, 1.6) if f.pos.y > 0.0 or within else Vector2(0, -1.6), c)
	if b.lamp < 55.0 and int(f.stuff.gas) > 0 and b.phase != "boss":
		return _go_use(b, f, Vector3(0, 1.1, 2.75), Vector2(0.0, 1.7), "oil", c)
	if plan != "rush" and b.t < (70.0 if b.phase == "dusk" else 0.0) or home:
		if _built < POSTS.size() and not home or home and _built < POSTS.size() * 3:
			var p: Array = POSTS[_built % POSTS.size()]
			if Armory.afford(f.stuff, Armory.BUILDS[p[0]].cost):
				if f.pos.distance_to(p[1]) < 2.2 and b.field.sight(f.pos, p[1]):
					c.orders.append(["build", p[0], p[1].x, p[1].y, p[2]])
					_built += 1
				else:
					_walk(b, f, p[1] + Vector2(0, -1.4) if p[1].y < 0.0 else p[1] + Vector2(0, 1.2), c)
				return
		if _pile(b, f, c, 17.0 if not home else 12.0):
			return
	if home:
		if f.pos.distance_to(Vector2(0, 1.2)) > 0.8:
			_walk(b, f, Vector2(0, 1.2), c)
		else:
			_face(f, Vector3(0, 1.2, -6), c)
		return
	if b.phase == "dusk" and plan != "rush":
		return _go_use(b, f, Vector3(0, 1.1, 2.75), Vector2(0.0, 1.7), "ready", c)
	for id_: String in ["talas1", "sibat" if id % 2 else "sumpak", "basbas", "talas2"]:
		if b.phase != "boss" and b.bench_state(f, id_) == "ok" and plan != "rush" and f.pos.distance_to(Field.BENCH) < 16.0:
			if f.pos.distance_to(Field.BENCH) < 1.8:
				c.orders.append(["bench", id_])
			else:
				_walk(b, f, Field.BENCH + Vector2(0, 0.6), c)
			return
	if _pile(b, f, c, 7.0):
		return
	if b.phase == "boss":
		return
	var i := b.nearest_nest(f.pos)
	if i < 0:
		return _walk(b, f, Field.PLAZA + Vector2(0, 5), c)
	var n: Dictionary = b.nests[i]
	var d := f.pos.distance_to(n.at)
	if d > 1.9:
		return _walk(b, f, n.at, c, d > 7.0)
	var off := _face(f, Vector3(n.at.x, 0.8, n.at.y), c)
	if f.weapon != f.melee:
		c.weapon = f.melee
	elif int(f.stuff.gas) > 1 and b.fires.is_empty() and rng.randf() < 0.05:
		_press(c, Intent.FIRE)
	elif off < 0.4 and f.stamina > 20.0:
		_press(c, Intent.HIT)

func _pile(b: Battle, f: Fighter, c: Intent, reach: float) -> bool:
	var best := -1
	for i in b.piles.size():
		if not b.piles[i].taken and b.piles[i].at.distance_to(f.pos) < reach and (best < 0 or b.piles[i].at.distance_to(f.pos) < b.piles[best].at.distance_to(f.pos)):
			best = i
	if best < 0:
		return false
	var at: Vector2 = b.piles[best].at
	_go_use(b, f, Vector3(at.x, 0.35, at.y), at, "pile", c, 1.2)
	return true

func _go_use(b: Battle, f: Fighter, look: Vector3, stand: Vector2, kind: String, c: Intent, near := 0.7) -> void:
	if f.pos.distance_to(stand) > near:
		return _walk(b, f, stand, c)
	_face(f, look, c, 14.0)
	if b.offer(f).get("kind", "") == kind:
		c.bits |= Intent.USE if kind == "pile" else 0
		if kind != "pile":
			_press(c, Intent.USE)
