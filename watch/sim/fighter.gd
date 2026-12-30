class_name Fighter
extends RefCounted
## One player in the battle: movement, stamina, weapons, guard, dodge and what they carry. Knows nothing of drawing.

const RADIUS := 0.29
const WALK := 3.5
const RUN := 5.7
const EYE := 1.56
const HP := 100.0
const STAMINA := 100.0
const REGEN := 32.0
const REGEN_WAIT := 0.55
const PARRY := 0.20                ## Seconds after raising the guard that turn a blow aside.
const PARRY_REST := 0.38           ## Guarding again sooner than this parries nothing.
const DODGE := {time = 0.42, safe_from = 0.03, safe_to = 0.29, speed = 8.6, cost = 20.0}
const BUFFER := 0.28               ## A press this early still counts.
const HEAVY := 0.26                ## Holding this long past the wind-up makes the blow heavy.

var battle: Battle
var id := 1
var who := "tanod"
var pos := Vector2.ZERO
var y := 0.0
var vel := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var hp := HP
var most := HP
var calling := ""                 ## One of Armory.CALLINGS, or nobody in particular.
var stamina := STAMINA
var act := ""                      ## "", wind, charge, strike, rest, guard, dodge, draw, reload, throw, drink, hurt, broken, build, search, down
var act_t := 0.0
var act_len := 0.0
var move_id := ""                  ## Which blow: "light0".. or "heavy".
var move := {}
var combo := 0
var combo_left := 0.0
var weapon := "itak"
var melee := "itak"                ## Last blade held, for quick swaps.
var owned: Array[String] = ["itak", "tirador"]
var raise := 0.0
var loaded := true
var stuff := {kahoy = 3, bakal = 1, asin = 2, gas = 1}
var flasks := Armory.MAX_FLASKS
var charms: Array[String] = []
var bench: Array[String] = []      ## Bought at the workbench.
var offer: Array = []              ## Charms to choose from now.
var torch := false
var focus := 0.0                   ## Seconds left of the clear moment after a perfect dodge.
var guard_t := 9.0
var guard_gap := 9.0
var dodge_dir := Vector2.ZERO
var shove := Vector2.ZERO
var wait := 0.0                    ## Until stamina returns.
var down := 0.0                    ## Seconds until the lamp calls this one back.
var draw := 0.0
var hit_already: Array = []
var tabako := false
var holding := ""                  ## Goods from the shelf for a customer.
var search_at := -1
var tally := {kills = 0, parries = 0, slips = 0, crits = 0, taken = 0.0, dealt = 0.0, falls = 0, traps = 0, shots = 0, hits = 0, blocks = 0, dodges = 0, swings = 0, landed = 0, sales = 0}
var last_hurt := {}                ## Who and how, for the lesson after a loss.
var _was := 0
var _queue := ""
var _queue_t := 0.0
var _regen_flash := 0.0

func facing() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))

func aim() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))

func eye() -> Vector3:
	return Vector3(pos.x, y + EYE - stoop(), pos.y)

## How far the head is down to pass under the beam, on top of the counter.
func stoop() -> float:
	return 0.8 * y if Field.on_sill(pos) else 0.0

func has(charm: String) -> bool:
	return charm in charms

## How the calling changes something: a multiplier from Armory.CALLINGS.
func kit(what: String) -> float:
	return Armory.CALLINGS[calling][what] if calling != "" else 1.0

func cups() -> int:
	return Armory.CALLINGS[calling].cups if calling != "" else Armory.MAX_FLASKS

func alive() -> bool:
	return act != "down"

func busy() -> bool:
	return act in ["wind", "charge", "strike", "throw", "hurt", "broken", "dodge", "build", "down"]

func guarding() -> bool:
	return act == "guard"

func safe() -> bool:
	return act == "dodge" and act_t >= DODGE.safe_from and act_t <= DODGE.safe_to + (0.09 if has("gaan") else 0.0)

func arms() -> Dictionary:
	return Armory.MELEE.get(weapon, {})

func step(cmd: Intent, dt: float) -> void:
	yaw = cmd.yaw
	pitch = clampf(cmd.pitch, -1.45, 1.45)
	torch = cmd.has(Intent.TORCH)
	var pressed := cmd.bits & ~_was
	_was = cmd.bits
	if act == "down":
		_downed(dt)
		return
	act_t += dt
	guard_t += dt
	guard_gap += dt
	focus = maxf(0.0, focus - dt)
	raise = maxf(0.0, raise - dt)
	combo_left = maxf(0.0, combo_left - dt)
	if combo_left == 0.0 and act == "":
		combo = 0
	_remember(pressed, dt)
	for o: Array in cmd.orders:
		battle.order(self, o)
	if cmd.weapon != "" and cmd.weapon != weapon and cmd.weapon in owned and act in ["", "guard", "rest", "draw", "reload"]:
		take(cmd.weapon)
	_act(cmd, dt)
	_move(cmd, dt)
	_breathe(cmd, dt)

func take(w: String) -> void:
	weapon = w
	if Armory.MELEE.has(w):
		melee = w
	raise = Armory.RAISE
	begin("")
	combo = 0
	battle.tell("swap", pos, {who = id, what = w})

func begin(to: String, long := 0.0) -> void:
	act = to
	act_t = 0.0
	act_len = long

func _remember(pressed: int, dt: float) -> void:
	_queue_t = maxf(0.0, _queue_t - dt)
	if _queue_t == 0.0:
		_queue = ""
	for p: Array in [[Intent.HIT, "hit"], [Intent.DODGE, "dodge"], [Intent.SALT, "salt"], [Intent.FIRE, "fire"], [Intent.HEAL, "heal"], [Intent.USE, "use"]]:
		if pressed & p[0]:
			_queue = p[1]
			_queue_t = BUFFER

func _want(what: String) -> bool:
	if _queue == what:
		_queue = ""
		_queue_t = 0.0
		return true
	return false

func spend(cost: float) -> bool:
	## A blow or a dodge may take the last breath, but none can start from empty.
	if stamina < 4.0:
		if _queue_t == 0.0 or _regen_flash <= 0.0:
			battle.tell("winded", pos, {who = id})
			_regen_flash = 0.6
		return false
	stamina = maxf(0.0, stamina - cost)
	wait = REGEN_WAIT
	return true

# --- what the hands do

func _act(cmd: Intent, dt: float) -> void:
	_regen_flash = maxf(0.0, _regen_flash - dt)
	var free := act == "" or act == "guard" or act == "search"
	var loose := free or act == "rest" and act_t > act_len * 0.35 or act in ["draw", "reload", "drink"]
	# The dodge comes first: it interrupts nearly everything except a blow already falling.
	if _queue == "dodge" and (loose or act in ["wind", "charge"] and act_t < 0.5):
		_want("dodge")
		if spend(DODGE.cost * (0.55 if has("gaan") else 1.0)):
			var m := cmd.move
			if m.length() < 0.2:
				m = Vector2(0, 1)
			dodge_dir = m.normalized().rotated(-yaw)
			begin("dodge", DODGE.time)
			combo = 0
			tally.dodges += 1
			battle.memory.dodge += 1.0
			battle.memory.mash = maxf(0.0, battle.memory.mash - 5.0)
			battle.tell("dodge", pos, {who = id})
		return
	match act:
		"", "guard", "search":
			_idle(cmd)
		"wind":
			if act_t >= act_len:
				if cmd.has(Intent.HIT) and move_id.begins_with("light"):
					begin("charge", HEAVY)
				else:
					_strike()
		"charge":
			if not cmd.has(Intent.HIT) or act_t > 1.6:
				if act_t >= HEAVY:
					_begin("heavy", true)
				_strike()
		"strike":
			_sweep()
			if act_t >= act_len:
				begin("rest", move.rest)
				combo_left = move.rest + 0.45
		"rest":
			if act_t > act_len * 0.45 and _queue == "hit" and Armory.MELEE.has(weapon):
				_want("hit")
				_swing()
			elif act_t > act_len * 0.55 and cmd.has(Intent.GUARD):
				_guard()
			elif act_t >= act_len:
				begin("")
		"dodge":
			if act_t >= act_len:
				begin("")
		"draw":
			_draw(cmd, dt)
		"reload":
			if act_t >= act_len:
				loaded = true
				begin("")
			elif cmd.has(Intent.GUARD):
				_guard()
		"throw":
			if act_t >= act_len and search_at == -2:
				search_at = -1
				battle.cast(self, move_id)
				begin("rest", Armory.SALT.rest)
				move_id = "throw"
		"drink":
			if act_t >= act_len:
				flasks -= 1
				var was := hp
				hp = minf(most, hp + Armory.FLASK.heal * kit("heal"))
				battle.tell("healed", pos, {who = id, n = hp - was})
				begin("")
		"hurt", "broken", "build":
			if act_t >= act_len:
				begin("")

func _idle(cmd: Intent) -> void:
	if act == "search":
		if not cmd.has(Intent.USE) or not battle.searching(self):
			begin("")
		return
	if cmd.has(Intent.GUARD) and raise <= 0.0:
		if act != "guard":
			_guard()
	elif act == "guard":
		begin("")
		guard_gap = 0.0
	if _want("salt"):
		if int(stuff.asin) > 0:
			_throw("asin", Armory.SALT.wind)
		else:
			battle.tell("lack", pos, {who = id, what = "asin"})
	elif _want("fire"):
		if int(stuff.gas) > 0:
			_throw("gas", Armory.FIRE.wind)
		else:
			battle.tell("lack", pos, {who = id, what = "gas"})
	elif _want("heal"):
		if flasks > 0 and hp < most - 1.0:
			begin("drink", Armory.FLASK.time)
			battle.tell("drink", pos, {who = id})
		elif flasks <= 0:
			battle.tell("lack", pos, {who = id, what = "flask"})
	elif _queue == "use":
		if battle.use(self):
			_want("use")
	elif raise <= 0.0 and (_queue == "hit" or cmd.has(Intent.HIT) and Armory.RANGED.has(weapon)):
		_want("hit")
		if Armory.MELEE.has(weapon):
			_swing()
		elif weapon == "sumpak":
			if loaded:
				_fire_gun()
			elif int(stuff.bakal) >= Armory.RANGED.sumpak.scrap:
				stuff.bakal -= Armory.RANGED.sumpak.scrap
				begin("reload", Armory.RANGED.sumpak.reload)
				battle.tell("reload", pos, {who = id})
			elif _regen_flash <= 0.0:
				_regen_flash = 0.8
				battle.tell("lack", pos, {who = id, what = "bakal"})
		elif stamina > 4.0:
			begin("draw")
			draw = 0.0
			battle.tell("draw", pos, {who = id})

func _throw(what: String, wind: float) -> void:
	stuff[what] -= 1
	move_id = what
	search_at = -2
	begin("throw", wind)
	battle.tell("throw", pos, {who = id, what = what})

func _guard() -> void:
	# A guard flapped up and down is only a guard.
	guard_t = 0.0 if guard_gap >= PARRY_REST else PARRY + 1.0
	guard_gap = 0.0
	begin("guard")

func _swing() -> void:
	var chain: Array = arms().light
	if combo >= chain.size():
		combo = 0
	if not spend(chain[combo].cost):
		return
	_begin("light%d" % combo)
	begin("wind", move.wind * (0.0 if focus > 0.0 and has("ganti") else 1.0))
	battle.tell("wind", pos, {who = id, move = move_id, weapon = weapon})

func _begin(which: String, pay := false) -> void:
	move_id = which
	move = arms().heavy if which == "heavy" else arms().light[int(which.trim_prefix("light"))]
	if pay:
		stamina = maxf(0.0, stamina - maxf(0.0, move.cost * (kit("heavy") if which == "heavy" else 1.0) - 9.0))
		wait = REGEN_WAIT

func _strike() -> void:
	hit_already.clear()
	begin("strike", move.live)
	tally.swings += 1
	battle.memory.melee += 1.0
	battle.memory.mash = minf(20.0, battle.memory.mash + (1.0 if battle.foe_near(pos, 5.0) else 0.0))
	combo = 0 if move_id == "heavy" else combo + 1
	battle.tell("swing", pos, {who = id, move = move_id, weapon = weapon})

func _sweep() -> void:
	battle.blow(self)

func _draw(cmd: Intent, dt: float) -> void:
	var r: Dictionary = Armory.RANGED.tirador
	draw = minf(1.0, draw + dt / (r.draw * (0.62 if has("lawin") else 1.0)))
	if cmd.has(Intent.GUARD):
		_guard()
	elif not cmd.has(Intent.HIT):
		if draw > 0.16:
			spend(r.cost)
			tally.shots += 1
			battle.memory.ranged += 1.0
			battle.loose(self, draw)
		draw = 0.0
		begin("rest", 0.16)

func _fire_gun() -> void:
	loaded = false
	tally.shots += 1
	battle.memory.ranged += 1.5
	battle.blast(self)
	shove -= facing() * 2.4
	begin("rest", 0.42)

# --- legs and lungs

func _move(cmd: Intent, dt: float) -> void:
	var want := cmd.move.limit_length(1.0).rotated(-yaw)
	var top := WALK
	var running := cmd.has(Intent.RUN) and cmd.move.y < -0.3 and act == "" and stamina > 2.0
	if running:
		top = RUN
	match act:
		"guard": top = 2.1
		"wind", "charge", "strike", "rest": top = 2.3
		"draw", "reload": top = 2.7
		"drink": top = 1.9
		"throw": top = 2.6
		"hurt", "broken", "build", "search": top = 0.7
	if Field.on_sill(pos):
		top = minf(top, 2.4)
	var push := want * top
	if act == "strike":
		push += facing() * float(move.step)
	if act == "dodge":
		push = dodge_dir * float(DODGE.speed) * (1.0 - 0.72 * smoothstep(0.45, 1.0, act_t / act_len))
	vel = vel.lerp(push, 1.0 - exp(-(26.0 if act == "dodge" else 16.0) * dt))
	shove *= exp(-7.0 * dt)
	var slow := 1.0
	for r: Rect2 in battle.field.blocking():
		if r.grow(0.1).has_point(pos):
			slow = 0.45
	pos = battle.field.slide(pos, (vel * slow + shove) * dt, RADIUS)
	for b in battle.beasts:
		if b.solid():
			var d := pos - b.pos
			var l := d.length()
			var gap: float = b.radius * 1.25 + 0.36
			if l < gap and l > 0.001 and act != "dodge":
				pos = battle.field.slide(pos, d / l * (gap - l) * 0.5, RADIUS)
	var rise := 0.0
	if Field.on_sill(pos):
		rise = 0.95
	elif slow < 1.0:
		rise = 0.75
	y = lerpf(y, rise, 1.0 - exp(-11.0 * dt))
	if running and vel.length() > 4.0:
		stamina = maxf(0.0, stamina - 11.0 * dt)
		wait = maxf(wait, 0.25)

func _breathe(_cmd: Intent, dt: float) -> void:
	wait = maxf(0.0, wait - dt)
	if wait == 0.0 and act != "charge":
		stamina = minf(STAMINA, stamina + REGEN * (0.42 if act == "guard" else 1.0) * dt)

func _downed(dt: float) -> void:
	vel = Vector2.ZERO
	down -= dt
	if down <= 0.0:
		battle.recall(self)

# --- being hit

## Answers one blow. Returns what became of it: slip, parry, block, break, hurt or down.
func receive(from: Beast, blow: Dictionary, dir: Vector2) -> String:
	if act == "down" or battle.over != "":
		return "miss"
	if safe():
		if not from in hit_already:
			hit_already.append(from)
			stamina = minf(STAMINA, stamina + 18.0)
			focus = 1.6
			tally.slips += 1
			battle.tell("slip", pos, {who = id})
		return "slip"
	var ahead := facing().dot(-dir) > 0.25
	var dmg: float = blow.dmg * battle.hurt_scale
	if act == "guard" and ahead and not blow.red:
		if guard_t <= PARRY:
			tally.parries += 1
			battle.memory.guard += 1.5
			battle.memory.mash = maxf(0.0, battle.memory.mash - 7.0)
			stamina = minf(STAMINA, stamina + 22.0)
			if has("ganti"):
				hp = minf(most, hp + 7.0)
				focus = maxf(focus, 1.2)
			battle.tell("parry", pos, {who = id, x = from.pos.x, z = from.pos.y})
			return "parry"
		tally.blocks += 1
		battle.memory.guard += 1.0
		battle.memory.mash = maxf(0.0, battle.memory.mash - 5.0)
		var cost: float = dmg * 1.25 / float(arms().get("guard", 0.7)) * (0.6 if has("tibay") else 1.0)
		stamina -= cost
		wait = REGEN_WAIT + 0.15
		shove += dir * (2.2 + float(blow.get("shove", 0.0)))
		if stamina > 0.0:
			_wound(from, dmg * 0.12)
			battle.tell("block", pos, {who = id})
			return "block" if act != "down" else "down"
		stamina = 0.0
		begin("broken", 0.85)
		_wound(from, dmg * 0.35)
		battle.tell("broken", pos, {who = id})
		return "break"
	shove += dir * (3.2 + float(blow.get("shove", 0.0)))
	_wound(from, dmg)
	if act != "down":
		if act != "strike" or dmg > 20.0:
			begin("hurt", 0.26 if dmg < 20.0 else 0.42)
		combo = 0
		battle.tell("hurt", pos, {who = id, n = dmg, x = from.pos.x, z = from.pos.y, red = blow.red})
	return "hurt"

func _wound(from: Beast, dmg: float) -> void:
	hp -= dmg
	tally.taken += dmg
	last_hurt = {kind = from.kind, blow = from.blow, red = from.attack.get("red", false), guard = act == "guard", winded = stamina < 10.0}
	if hp <= 0.0:
		hp = 0.0
		tally.falls += 1
		begin("down")
		down = battle.recall_time
		torch = false
		battle.tell("fall", pos, {who = id, by = from.kind, cost = int(battle.recall_cost(self, tally.falls - 1))})
		battle.fallen(self)
