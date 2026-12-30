class_name Director
extends RefCounted
## Sends the night against the store. Nothing appears from nowhere: every raid walks out of a living nest, is announced,
## and has a plan. It favours the side of the store you defend least, and it does not repeat itself.

var battle: Battle
var next := 14.0
var raids := 0
var sent := 0                        ## Packs a rival has sent over, still to come.
var _last_nest := -1
var _last_plan := ""

func begin(b: Battle) -> void:
	battle = b

func nest_fell() -> void:
	next = maxf(next, 16.0)
	if battle.config.get("endless", false):
		for n: Dictionary in battle.nests:
			if n.dead and not n.has("rest"):
				n.rest = WatchNights.REST
		if battle.tally.nests % WatchNights.EVERY == 0 and not battle.boss and _boss_in < 0.0:
			_boss_in = 14.0
			battle.tell("boss_soon", Field.PLAZA)
		return
	if battle.living_nests() == 0 and not battle.boss:
		_boss_in = 14.0
		battle.tell("boss_soon", Field.PLAZA)

var _boss_in := -1.0

func step(dt: float) -> void:
	if battle.phase == "dusk" or battle.over != "":
		return
	if battle.habit("guard") > 0.5 and battle.memory.guard > 9.0: battle.learn("guard")
	if battle.habit("dodge") > 0.5 and battle.memory.dodge > 11.0: battle.learn("dodge")
	if battle.habit("ranged") > 0.45 and battle.memory.ranged > 12.0: battle.learn("ranged")
	if battle.habit("mash") >= 1.0: battle.learn("mash")
	if _boss_in > 0.0:
		_boss_in -= dt
		if _boss_in <= 0.0:
			battle.call_boss()
	elif not battle.boss and battle.t > battle.config.boss_at:
		battle.call_boss()
	for i in battle.nests.size():
		var n: Dictionary = battle.nests[i]
		if n.dead and n.has("rest"):
			n.rest -= dt
			if n.rest <= 0.0:
				battle.root(i)
		elif not n.dead:
			n.stock = minf(n.stock + dt / 28.0, 14.0)
	if sent > 0:
		next = minf(next, 1.5)
	next -= dt
	if next <= 0.0:
		launch()

func roaming() -> int:
	var n := 0
	for b: Beast in battle.beasts:
		if b.role in ["hunt", "siege"] and not b.ally and b.kind != "balo":
			n += 1
	return n

func launch() -> void:
	next = battle.rng.randf_range(battle.config.gap[0], battle.config.gap[1]) * (1.7 if battle.boss else 1.0)
	var most: int = battle.config.most + 2 * (battle.fighters.size() - 1)
	var room: int = most - roaming()
	var from := _pick_nest()
	if from < 0 or room < 2:
		next = minf(next, 12.0)
		return
	var n: Dictionary = battle.nests[from]
	# Strength grows with the hour and with every nest you break.
	var strength: float = (4.0 + battle.t / 130.0 + (0.6 if battle.config.get("endless", false) else 1.2) * battle.tally.nests) * (1.0 + 0.5 * (battle.fighters.size() - 1))
	if battle.boss:
		strength *= 0.6
	if sent > 0:
		sent -= 1
		strength += 4.0
		n.stock += 4.0
		battle.tell("rival_pack", n.at)
	strength = minf(strength, n.stock)
	var pack := compose(strength, room)
	if pack.is_empty():
		next = 15.0
		return
	raids += 1
	_last_nest = from
	var plan := _plan()
	_last_plan = plan
	battle.tell("raid", n.at, {id = n.id, plan = plan, pack = pack})
	for i in pack.size():
		n.stock -= WatchNights.PRICE[pack[i]]
		var at := battle.field.near(n.at + Vector2.from_angle(TAU * i / pack.size()) * 1.8)
		var role := "hunt" if plan == "hunt" or pack[i] in ["tiyanak"] else ("siege" if i % 2 == 0 or pack[i] == "multo" else "hunt")
		var b := battle.spawn(pack[i], at, role, from)
		b.go("travel")
		if plan == "split" and i % 2:
			b.side = -b.side

func _pick_nest() -> int:
	var bag: Array = []
	for i in battle.nests.size():
		if not battle.nests[i].dead and battle.nests[i].stock >= 2.0:
			for k in (1 if i == _last_nest else 4):
				bag.append(i)
	return bag[battle.rng.randi() % bag.size()] if not bag.is_empty() else -1

func _plan() -> String:
	var bag := ["siege", "hunt", "split", "siege"]
	bag.erase(_last_plan)
	return bag[battle.rng.randi() % bag.size()]

## A mixed party rather than a crowd: at most one heavy, at most one ghost.
func compose(strength: float, room: int) -> Array:
	var pool: Array = battle.config.pool
	var out: Array = []
	var left := strength
	if raids >= 2 and "tikbalang" in pool and left >= 7.0 and battle.rng.randf() < 0.6:
		out.append("tikbalang"); left -= 4.0
	if raids >= 1 and "multo" in pool and left >= 5.0 and battle.rng.randf() < 0.5:
		out.append("multo"); left -= 3.0
	if "santelmo" in pool and left >= 4.0 and battle.rng.randf() < 0.60:
		out.append("santelmo"); left -= 2.0
	if "sigbin" in pool and left >= 4.0 and battle.rng.randf() < 0.65:
		out.append("sigbin"); left -= 2.0
	while left >= 1.0 and out.size() < room:
		var k: String = "aso" if left >= 2.0 and battle.rng.randf() < 0.62 else "tiyanak"
		if not k in pool:
			k = pool[0]
		out.append(k)
		left -= WatchNights.PRICE[k]
	return out
