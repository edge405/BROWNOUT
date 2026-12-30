class_name WatchNight
extends Node3D
## One night of the watch on screen. Steps the battle at a fixed rate, draws between the steps,
## and turns what happened into light, sound and words.

signal finished(result: Dictionary)
signal page_wanted(kind: String)     ## "charms" or "bench": choices that stop a night played alone.

const UNSEEN := Vector3(-2.5, 0.2, -12.5)      ## Behind the front wall of the hall, but in front of the eyes.

var battle: Battle
var me: Fighter
var my_id := 1
var link: WatchLink                  ## Where the truth comes from when it is shared. Null when alone.
var partner := ""                    ## What the other player is called.
var ending := false
var goal := ["", ""]
var calm_start := false

var store := Store.new()
var scape := BattleScape.new()
var eye := WatchEye.new()
var fx := WatchFx.new()
var props := BattleProps.new()
var cast := BattleCast.new()
var hud := WatchHud.new()
var coach := WatchCoach.new()

var _late := 0.0
var _stop := 0.0                     ## Seconds the world holds still on a heavy blow.
var _was := {}                       ## Fighter id to last tick's place.
var _warm := 4
var _end_in := 0.0
var _stride := 0.0
var _heat := 0.0                     ## 0..1, how much of a fight this is; drives the drums.
var _raids: Array = []               ## [place, seconds left] for the compass.
var _bench_near := false
var _beat := 0.0
var _hushed := false
var _lit := false                    ## The power is back.

func _init(b: Battle, mine := 1, shared: WatchLink = null) -> void:
	battle = b
	my_id = mine
	link = shared
	me = b.fighters[mine]
	b.set_meta("me", mine)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	store.town = true
	store.looks = TownLooks.clean(Profile.town.looks, Profile.data.achievements)
	scape.sky = TownNights.WEATHER[battle.config.get("weather", "ulan")]
	add_child(scape)
	add_child(store)
	store.generator.visible = false
	add_child(fx)
	add_child(props)
	add_child(eye)
	add_child(cast)
	hud.night = self
	add_child(hud)
	coach.night = self
	props.setup(battle)
	cast.partner = partner
	cast.setup(battle, eye.camera, fx)
	var kinds: Array = battle.config.pool.duplicate()
	kinds.append("kapre")
	for b: String in battle.config.get("bosses", [battle.config.boss]):
		kinds.append(b)
		kinds.append_array({balo = ["kalahati"], barang = ["manika", "larawan"], bakunawa = ["sigbin"]}[b])
	cast.warm(kinds, UNSEEN)
	fx.warm(UNSEEN + Vector3(0, 0.8, 0))
	eye.face(PI if me.pos.y < 0.0 else 0.0)
	scape.apply_state(scape.ready_state())
	Sfx.occluder = _walled
	hud.headline(Lang.say("NIGHT_%d" % (battle.night + 1)) if not battle.config.get("endless", false) else Lang.say("MODE_ENDLESS"), Lang.say("START_SUB" if not battle.config.get("endless", false) else "ENDLESS_START"), 4.2)
	_view(0.0)

func _process(delta: float) -> void:
	if _warm > 0:
		_warm -= 1
		if _warm == 0:
			cast.cool()
		_view(delta)
		return
	delta = minf(delta, 0.1)
	if _stop > 0.0 and not link:
		_stop -= delta
	else:
		_late += delta * (link.pace() if link else 1.0)
	while _late >= Battle.TICK:
		_was.clear()
		for f: Fighter in battle.fighters.values():
			_was[f.id] = Vector3(f.pos.x, f.y, f.pos.y)
		if link:
			if not link.step(eye.sample):
				_late = Battle.TICK          # the other side is not there yet: the next frame asks again
				break
		else:
			battle.step({my_id: eye.sample(battle, me)})
		_late -= Battle.TICK
		cast.tick()
		for e in battle.take_events():
			_on_event(e)
		if _stop > 0.0 and not link:
			_late = 0.0
			break
	if battle.over != "" and not ending:
		_finish(battle.over)          # the end itself was skipped while the two games agreed again
	_view(delta)
	if ending:
		_end_in -= delta
		if _end_in <= 0.0 and _end_in > -100.0:
			_end_in = -1000.0
			finished.emit(battle.result())

func _view(delta: float) -> void:
	var alpha := clampf(_late / Battle.TICK, 0.0, 1.0)
	var now := Vector3(me.pos.x, me.y, me.pos.y)
	var from: Vector3 = _was.get(me.id, now)
	var at := from.lerp(now, alpha) if from.distance_to(now) < 2.0 else now
	eye.follow(me, at, delta)
	cast.update(alpha, delta)
	props.update(delta)
	if eye.building != "":
		eye.build_at = eye.aim_ground(me)
		var why := battle.can_build(me, eye.building, eye.build_at, eye.yaw())
		eye.build_ok = why == ""
		props.preview(eye.building, eye.build_at, eye.yaw(), eye.build_ok)
		if not me.alive():
			eye.building = ""
	else:
		props.preview("", Vector2.ZERO, 0.0, false)
	scape.dusk = move_toward(scape.dusk, clampf(1.0 - battle.t / float(battle.config.dusk), 0.0, 1.0) if battle.phase == "dusk" else 0.0, delta * 0.30)
	scape.alarm = move_toward(scape.alarm, 1.0 if battle.boss and battle.over == "" else 0.0, delta * 0.4)
	scape.full = 1.0 if battle.config.get("moon", false) else 0.0
	scape.eaten = move_toward(scape.eaten, 1.0 if battle.moonless() and battle.over != "won" else 0.0, delta * (0.42 if battle.over == "" else 0.8))
	scape.follow(eye.position, delta)
	store.set_bulb(1.0 if _lit else scape.dusk * 0.8)
	store.set_fan(_lit or battle.phase == "dusk")
	Sfx.air(TownMap.in_store(me.pos))
	_steps(delta)
	_music(delta)
	for r: Array in _raids.duplicate():
		r[1] -= delta
		if r[1] <= 0.0: _raids.erase(r)
	goal = _goal()
	coach.update(delta)
	hud.update(me, battle, delta)

func _steps(delta: float) -> void:
	var pace := me.vel.length()
	if me.act == "dodge" or not me.alive():
		return
	_stride += pace * delta
	if _stride > (2.15 if pace > 4.4 else 1.55):
		_stride = 0.0
		var inside := TownMap.in_store(me.pos) or battle.field.roofed(me.pos)
		Sfx.any("step" if inside else ("splash" if me.pos.y > -8.5 and me.pos.y < 0.0 else "mud"), 4 if inside else 3, null, -15.0 if pace < 4.4 else -11.0)

## Rain and wind always; drums when something wants you dead, gongs when it is close to having you.
func _music(delta: float) -> void:
	var near := 0.0
	for b in battle.beasts:
		if b.prey == me and not b.ally and b.state != "lie":
			near += clampf(1.4 - b.pos.distance_to(me.pos) / 14.0, 0.0, 1.0) * float(b.spec.token)
	var want := clampf(near / 2.4, 0.0, 1.0)
	if battle.boss: want = maxf(want, 0.95)
	if ending: want = 0.0
	_heat = move_toward(_heat, want, delta * (0.9 if want > _heat else 0.16))
	Sfx.loop("tambol", lerpf(-34.0, -9.0, sqrt(_heat)) if _heat > 0.04 else -60.0, null, "Music")
	Sfx.loop("kulintang", lerpf(-30.0, -10.0, (_heat - 0.5) * 2.0) if _heat > 0.5 else -60.0, null, "Music")
	var under := battle.field.roofed(me.pos)
	Sfx.loop("rain_street", -19.0 if under else -13.0)
	Sfx.loop("rain_roof", -11.0 if under else -60.0)
	Sfx.loop("wind", -22.0)
	Sfx.loop("crickets", -24.0 if battle.phase == "dusk" else -60.0)
	Sfx.loop("heart_loop", -6.0 if me.hp < 35.0 and me.alive() and not ending else -60.0)
	var fire := battle.fires[0] if not battle.fires.is_empty() else {}
	if fire.is_empty(): Sfx.loop("fire_loop", -60.0)
	else: Sfx.loop("fire_loop", 0.0, Vector3(fire.at.x, 0.4, fire.at.y))

# --- where to go

func _goal() -> Array:
	if battle.over != "":
		return ["", ""]
	if link and link.trouble() != "":
		return [Lang.say(link.trouble()), ""]
	if link and link.away():
		return [_task()[0], Lang.say("LAN_ALONE", {who = partner})]
	return _task()

func _task() -> Array:
	if battle.phase == "dusk":
		return [Lang.say("GOAL_DUSK"), Lang.say("GOAL_DUSK_SUB", {s = maxi(0, ceili(battle.config.dusk - battle.t))})]
	if battle.boss is Weaver:
		var w := battle.boss as Weaver
		var how := "LAMP" if w.state == "hinga" else ("DOLLS" if w.dolls > 0 else str(w.stage))
		return [Lang.say("GOAL_BARANG"), Lang.say("GOAL_BARANG_SUB_" + how, {n = w.dolls})]
	if battle.boss is Serpent:
		var s := battle.boss as Serpent
		var now := "SWALLOW" if s.state == "swallow" else ("LAMP" if s.state == "hover" else ("AIR" if s.up else ("MOON" if s.stage == 3 else "DOWN")))
		return [Lang.say("GOAL_BAKUNAWA"), Lang.say("GOAL_BAKUNAWA_SUB_" + now)]
	if battle.boss:
		return [Lang.say("GOAL_BOSS"), Lang.say("GOAL_BOSS_SUB_%d" % (battle.boss as Widow).stage if battle.boss is Widow else "GOAL_BOSS_SUB")]
	var dead: int = battle.nests.size() - battle.living_nests()
	if battle.config.get("endless", false):
		return [Lang.say("GOAL_ENDLESS", {n = battle.tally.nests}), Lang.say("GOAL_ENDLESS_SUB")]
	if battle.living_nests() == 0:
		return [Lang.say("GOAL_WAIT" + _called(_next_boss())), Lang.say("GOAL_WAIT_SUB")]
	return [Lang.say("GOAL_NESTS", {n = dead, of = battle.nests.size()}), Lang.say("GOAL_NESTS_SUB")]

## Texts about the widow have plain names; the others carry theirs.
static func _called(kind: String) -> String:
	return "" if kind == "balo" else "_" + kind.to_upper()

func _next_boss() -> String:
	var kinds: Array = battle.config.get("bosses", [battle.config.boss])
	return kinds[battle.tally.bosses % kinds.size()]

## What the compass shows: where, what, which colour, and whether it is what to do now.
func marks() -> Array:
	var out: Array = [{at = Field.LAMP, kind = "lamp", color = Look.AMBER, now = battle.phase == "dusk" or battle.lamp < 30.0}]
	var near := battle.nearest_nest(me.pos)
	for i in battle.nests.size():
		if not battle.nests[i].dead:
			out.append({at = battle.nests[i].at, kind = "nest", color = Color("ff7a4a"), now = i == near and battle.phase == "night"})
	for r: Array in _raids:
		out.append({at = r[0], kind = "raid", color = Look.RED, now = true})
	if battle.boss:
		out.append({at = battle.boss.pos, kind = "boss", color = Color("ff4a36"), now = true})
		if battle.boss is Widow and (battle.boss as Widow).half and (battle.boss as Widow).half.hp > 0.0:
			out.append({at = (battle.boss as Widow).half.pos, kind = "nest", color = Color("f2efe6"), now = false})
	if battle.boss is Serpent and (battle.boss as Serpent).hears():
		for p: Dictionary in battle.pots:
			if p.rest <= 0.0:
				out.append({at = p.at, kind = "nest", color = Look.AMBER, now = false})
	for o: Beast in battle.beasts:
		if o.kind == "manika":
			out.append({at = o.pos, kind = "nest", color = Color("f2efe6"), now = false})
	for f: Fighter in battle.fighters.values():
		if f != me:
			out.append({at = f.pos, kind = "mate", color = Look.GREEN, now = not f.alive()})
	return out

# --- what happened

func _hold(seconds: float) -> void:
	_stop = maxf(_stop, seconds)

func _on_event(e: Dictionary) -> void:
	var d: Dictionary = e.d
	var at := Vector2(e.x, e.z)
	var spot := Vector3(e.x, 1.1, e.z)
	var mine: bool = e.k in ["wind", "swing", "dodge", "swap", "parry", "block", "broken", "slip", "hurt", "hit", "winded", "drink", "healed", "lack", "throw", "draw", "loose", "reload", "blast", "salt", "got", "search", "fall", "recall", "cannot", "built", "forged", "charm", "charms", "bench", "brace", "picked", "wrong_item", "tabako", "returned"] and d.get("who", -1) == my_id
	var forward := Vector3(-sin(eye.yaw()), 0, -cos(eye.yaw()))
	match e.k:
		"swing":
			if d.move == "heavy": Sfx.at("swing_heavy", spot, 2.0, randf_range(0.95, 1.05))
			else: Sfx.any("swing", 3, spot, 0.0)
			if d.weapon == "buntot": Sfx.at("whip", spot, -4.0, randf_range(0.95, 1.1))
			if mine:
				match d.move:
					"light0": eye.punch(Vector2(0.012, -0.004), 0.010)
					"light1": eye.punch(Vector2(-0.012, -0.004), -0.010)
					"heavy": eye.punch(Vector2(0.0, -0.030))
					_: eye.punch(Vector2(0.0, -0.018))
		"hit":
			_on_hit(d, at)
		"passes":
			if randf() < 0.5: fx.burst("mist", spot, Vector3.UP, 0.6)
			coach.meet("ghost")
		"half_hurt": pass
		"dodge": Sfx.at("dodge", spot, 0.0)
		"slip":
			if mine:
				hud.toast(Lang.say("TOAST_SLIP"), Look.AMBER)
				Sfx.play("goal", -12.0, 1.5)
				_hold(0.05)
		"parry":
			var mid := Vector3((e.x + d.x) * 0.5, 1.35, (e.z + d.z) * 0.5)
			fx.burst("spark", mid, Vector3.UP, 1.6)
			fx.flash(mid, Color("ffe0a0"), 5.0, 5.0, 0.22)
			Sfx.at("parry", mid, 5.0, randf_range(0.97, 1.05))
			if mine:
				_hold(0.09)
				eye.jar(0.5)
				eye.hands.kick(Vector3(0, 1.4, 2.0))
				hud.draw.mark(1)
				hud.toast(Lang.say("TOAST_PARRY"), Look.AMBER)
		"brace":
			Sfx.at("parry", spot, 5.0, 0.7)
			if mine:
				_hold(0.12)
				eye.jar(1.0)
		"block":
			Sfx.at("block", spot, 2.0, randf_range(0.93, 1.07))
			if mine:
				eye.jar(0.45)
				eye.hands.kick(Vector3(randf_range(-0.5, 0.5), -0.6, 1.8))
		"broken":
			Sfx.at("guard_break", spot, 4.0)
			if mine:
				eye.jar(1.0)
				hud.toast(Lang.say("TOAST_BROKEN"), Look.RED)
				hud.hurt(Vector2(battle.fighters[my_id].last_hurt.get("x", e.x), e.z), 12.0)
		"hurt":
			Sfx.at("flesh1", spot, 0.0, 0.85)
			if mine:
				Sfx.play("grunt", -6.0, randf_range(0.92, 1.08))
				hud.hurt(Vector2(d.x, d.z), d.n)
				eye.jar(clampf(d.n / 22.0, 0.35, 1.1))
				eye.punch(Vector2(randf_range(-0.03, 0.03), 0.035), randf_range(-0.06, 0.06))
				_hold(0.05)
		"fall":
			Sfx.at("grunt", spot, 2.0, 0.75)
			if mine:
				Sfx.play("lose", -8.0)
				hud.headline(Lang.say("DOWN"), Lang.say("DOWN_SUB", {n = int(d.get("cost", 0)), who = Lang.say("BEAST_" + String(d.by).to_upper())}), 3.4, Look.RED)
				eye.building = ""
			else:
				hud.toast(Lang.say("TOAST_MATE_DOWN"), Look.RED)
		"recall":
			props.flare = 1.4
			Sfx.at("charm", spot, 0.0)
			if mine:
				eye.face(0.0)
				hud.healed()
			else:
				hud.toast(Lang.say("TOAST_MATE_UP", {who = partner}), Look.GREEN)
		"winded":
			if mine:
				Sfx.play("pant", -10.0)
				hud.draw.winded()
				coach.meet("winded")
		"drink":
			if mine: Sfx.play("gulp", -8.0)
		"healed":
			if mine: hud.healed()
		"lack":
			if mine:
				Sfx.play("click", -8.0, 0.7)
				hud.toast(Lang.say("LACK_" + String(d.what).to_upper()), Look.RED)
		"throw":
			if mine: Sfx.play("cloth", -10.0)
		"draw": if mine: Sfx.play("stretch", -13.0)
		"loose": Sfx.at("twang", spot, 0.0, randf_range(0.95, 1.06))
		"reload": Sfx.at("reload", spot, 0.0)
		"blast":
			Sfx.at("blast", spot, 8.0, randf_range(0.96, 1.04))
			var muzzle := spot + forward * 0.9 + Vector3(0, 0.25, 0)
			fx.burst("smoke", muzzle, forward)
			fx.burst("spark", muzzle, forward, 0.8)
			fx.flash(muzzle, Color("ffb45a"), 9.0, 9.0, 0.12)
			if mine:
				eye.hands.recoil(1.0)
				eye.jar(0.8)
				eye.punch(Vector2(randf_range(-0.01, 0.01), 0.055))
		"salt":
			Sfx.at("salt", spot, 5.0)
			fx.burst("salt", eye.camera.global_position + forward * 0.4 if mine else spot, forward + Vector3(0, 0.12, 0))
		"fire":
			Sfx.at("fire_burst", Vector3(e.x, 0.3, e.z), 7.0)
			fx.flash(Vector3(e.x, 1.0, e.z), Color("ff8a3a"), 10.0, 11.0, 0.5)
			fx.burst("embers", Vector3(e.x, 0.4, e.z), Vector3.UP, 1.4)
			if at.distance_to(me.pos) < 9.0: eye.jar(0.4)
		"land":
			if d.kind == "bala": Sfx.at("pebble", Vector3(e.x, d.y, e.z), -6.0)
			elif d.kind == "tubig":
				Sfx.at("splash1", Vector3(e.x, d.y, e.z), 5.0, 0.8)
				fx.burst("splash", Vector3(e.x, d.y, e.z), Vector3.UP, 2.5)
			elif d.kind == "bato":
				Sfx.at("thud", Vector3(e.x, d.y, e.z), 4.0)
				fx.burst("chips", Vector3(e.x, d.y, e.z))
			fx.burst("dust", Vector3(e.x, d.y, e.z), Vector3.UP, 0.4)
		"windup":
			if at.distance_to(me.pos) < 18.0 and d.at == my_id:
				Sfx.at("warn_red" if d.red else "warn", spot, (3.0 if d.red else -3.0) + (4.0 if d.unseen else 0.0))
				coach.meet("red" if d.red else "white")
				coach.meet(d.kind)
			_cry(d, spot)
		"strike":
			match d.blow:
				"bagsak":
					Sfx.at("thud", spot, 8.0, 0.55)
					fx.burst("dust", Vector3(e.x, 0.2, e.z), Vector3.UP, 2.5)
					if at.distance_to(me.pos) < 10.0: eye.jar(0.9)
				"hampas", "sipa", "kalmot", "kalmot2", "huli": Sfx.at("swing_heavy", spot, 4.0, 0.8)
				"pagaspas": Sfx.at("wing", spot, 8.0, 0.8)
				"sisid": Sfx.at("swoop", spot, 8.0, 1.0 if d.get("kind", "") != "bakunawa" else 0.6)
				"buga": Sfx.at("gush", spot, 8.0)
				"tuka", "tuka2": Sfx.at("swing_heavy", spot, 6.0, 0.7)
				"hambalos": Sfx.at("whip", spot, 8.0, 0.5)
				"hagupit": Sfx.at("whip", spot, 5.0, 0.9)
				"daluhong": Sfx.at("drag", spot, 8.0, 1.2)
				"tili": Sfx.at("shriek", spot, 8.0)
				"hiyaw": Sfx.at("scream_far", spot, 5.0, 1.2)
				_: Sfx.any("swing", 3, spot, 0.0)
		"stagger":
			if d.parried or at.distance_to(me.pos) < 10.0: coach.meet("open")
		"crash":
			Sfx.at("splinter", spot, 7.0, 0.8)
			Sfx.at("thud", spot, 7.0, 0.7)
			fx.burst("chips", spot, Vector3.UP, 1.4)
			fx.burst("dust", spot, Vector3.UP, 2.0)
			if at.distance_to(me.pos) < 12.0:
				eye.jar(0.7)
				hud.toast(Lang.say("TOAST_CRASH"), Look.AMBER)
		"cower":
			Sfx.at("screech", spot, -4.0, 1.4)
			coach.done("ghost_light")
		"flees": Sfx.at("bark", spot, -4.0, 1.3)
		"ambush":
			Sfx.at("sting", spot, 0.0)
			if at.distance_to(me.pos) < 9.0: eye.jar(0.3)
		"slain": _on_slain(d, at)
		"nest_wakes":
			hud.headline(Lang.say("NEST_WAKES"), Lang.say("NEST_WAKES_SUB"), 3.0, Look.RED)
			Sfx.at("nest_die", spot, -4.0, 1.4)
			coach.meet("nest")
		"brood":
			hud.toast(Lang.say("TOAST_BROOD"), Look.RED)
			Sfx.at("nest_hit1", spot, 6.0, 0.6)
			fx.burst("ichor", spot, Vector3.UP, 1.5)
		"nest_hit":
			for i in battle.nests.size():
				if battle.nests[i].id == d.id: props.nest_hurt(i)
			Sfx.any("nest_hit", 2, spot, 4.0)
			fx.burst("ichor", Vector3(e.x, 0.95, e.z), Vector3.UP, 0.5)
			hud.draw.mark(0)
			_hold(0.03)
		"nest_dead":
			Sfx.at("nest_die", spot, 9.0)
			fx.burst("ichor", spot, Vector3.UP, 4.0)
			fx.burst("embers", spot, Vector3.UP, 3.0)
			fx.flash(spot, Color("ffb060"), 12.0, 16.0, 1.2)
			eye.jar(1.0)
			_hold(0.12)
			Sfx.play("win", -10.0, 1.25)
			hud.headline(Lang.say("NEST_DEAD"), Lang.say("NEST_DEAD_ENDLESS") if battle.config.get("endless", false) else Lang.say("NEST_DEAD_SUB", {n = d.left}) if d.left > 0 else Lang.say("NEST_LAST_SUB"), 3.4, Look.AMBER)
			props.flare = 1.0
		"nest_new":
			props.replant(d.i)
			Sfx.play("howl", -12.0, 0.75)
			hud.toast(Lang.say("TOAST_NEST_NEW"), Look.RED)
		"boss_dead":
			Sfx.play("win", -4.0)
			hud.headline(Lang.say("BOSS_DEAD"), Lang.say("BOSS_DEAD_SUB"), 4.0, Look.AMBER)
			props.flare = 1.4
		"charms": if mine and not eye.auto.is_valid(): page_wanted.emit("charms")
		"charm":
			if mine:
				Sfx.play("charm", -4.0)
				hud.toast(Lang.say("CHARM_" + String(d.what).to_upper()), Look.AMBER)
		"bench": if mine: page_wanted.emit("bench")
		"forged":
			Sfx.at("hammer", spot, 2.0)
			if mine: hud.toast(Lang.say("TOAST_FORGED", {what = Lang.say("BENCH_" + String(d.what).to_upper())}), Look.AMBER)
		"built":
			Sfx.at("salt" if d.kind == "guhit" else "hammer", Vector3(e.x, 0.5, e.z), 0.0)
			fx.burst("dust", Vector3(e.x, 0.2, e.z), Vector3.UP, 0.6)
		"mended": Sfx.at("hammer", spot, 0.0, 1.1)
		"cannot":
			if mine:
				Sfx.play("click", -8.0, 0.7)
				hud.toast(Lang.say("CANNOT_POOR" if d.why == "poor" else "CANNOT_PLACE"), Look.RED)
		"batter":
			Sfx.any("pound", 3, spot, 0.0)
			fx.burst("chips", spot, Vector3.UP, 0.4)
		"wrecked":
			Sfx.at("splinter", spot, 5.0)
			fx.burst("chips", spot, Vector3.UP, 2.0)
			hud.toast(Lang.say("TOAST_WRECKED"), Look.RED)
		"spent": Sfx.at("splinter", spot, -8.0, 1.4)
		"trap":
			Sfx.at("salt" if d.kind == "guhit" else "flesh2", spot, 2.0)
			fx.burst("salt" if d.kind == "guhit" else "blood", Vector3(e.x, 0.4, e.z), Vector3.UP, 0.7)
		"dim":
			Sfx.at("snuff", Vector3(Field.LAMP.x, 1, Field.LAMP.y), 2.0)
			if not _hushed:
				_hushed = true
				hud.headline(Lang.say("LAMP_ATTACKED"), Lang.say("LAMP_ATTACKED_SUB"), 2.8, Look.RED)
				get_tree().create_timer(14.0).timeout.connect(func() -> void: _hushed = false)
		"oil":
			props.flare = 1.0
			Sfx.at("charm", spot, -6.0, 0.8)
			hud.toast(Lang.say("TOAST_OIL", {n = int(Battle.GAS_LIGHT)}), Look.AMBER)
		"got":
			if mine:
				Sfx.play("pickup", -7.0, randf_range(0.95, 1.08))
				for k: String in d.what:
					hud.toast("+%d %s" % [d.what[k], Lang.say("STUFF_" + k.to_upper())])
		"search": if mine: Sfx.play("rustle", -8.0)
		"dark":
			scape.set_town_power(false)
			scape.apply_state({doors = scape.ready_state().doors, cams = scape.ready_state().cams, grid = false})
			Sfx.play("power_out", -2.0)
			scape.lightning(1.0)
			hud.headline(Lang.say("DARK"), Lang.say("DARK_SUB"), 4.4, Look.AMBER)
		"raid":
			_raids.append([at, 16.0])
			Sfx.at("howl", eye.position + Vector3(e.x - eye.position.x, 1.0, e.z - eye.position.z).limit_length(16.0), 5.0, randf_range(0.9, 1.05))
			hud.headline(Lang.say("RAID"), Lang.say("RAID_SUB_" + String(d.plan).to_upper()), 3.0, Look.RED)
		"learned": hud.headline(Lang.say("LEARNED"), Lang.say("LEARNED_" + String(d.what).to_upper()), 4.0, Look.RED)
		"boss_soon":
			var who := "BOSS_SOON" + _called(_next_boss())
			hud.headline(Lang.say(who), Lang.say(who + "_SUB"), 4.0, Look.RED)
			Sfx.play({balo = "howl", barang = "kulisap", bakunawa = "serpent"}[_next_boss()], -8.0, 0.6)
		"bell":
			Sfx.at("church_bell", spot, 12.0)
			Sfx.play("church_bell", -8.0)
			hud.headline(Lang.say("BELL"), Lang.say("BELL_SUB"), 3.4, Look.AMBER)
		"boss":
			Sfx.play("boss_in", -1.0)
			scape.lightning(1.2)
			hud.headline(Lang.say("BEAST_" + String(d.kind).to_upper()), Lang.say("BOSS_SUB" if d.kind != "bakunawa" else "BOSS_SUB_BAKUNAWA"), 4.6, Look.RED)
			if d.kind == "barang":
				coach.meet("dolls")
			elif d.kind == "bakunawa":
				coach.meet("pots")
		"swarm":
			Sfx.at("kulisap", spot, 5.0, 1.2)
			fx.burst("smoke", spot, Vector3.UP, 0.5)
		"lands": Sfx.at("kulisap", spot, 3.0, 0.8)
		"splits": Sfx.at("whisper", spot, 6.0, 0.7)
		"images":
			Sfx.at("shriek", spot, 5.0, 0.6)
			scape.lightning(0.8)
			hud.headline(Lang.say("BOSS_IMAGES"), Lang.say("BOSS_IMAGES_SUB"), 4.6, Look.RED)
			coach.meet("lies")
		"devoured":
			Sfx.at("shriek", spot, 8.0, 0.5)
			hud.headline(Lang.say("BOSS_DEVOURED"), Lang.say("BOSS_DEVOURED_SUB"), 4.6, Look.RED)
		"drinks":
			Sfx.play("gasp", -6.0, 0.6)
			_raids.append([at, 8.0])
			hud.toast(Lang.say("TOAST_DRINKS"), Look.RED)
		"choked":
			Sfx.at("guard_break", spot, 6.0, 0.8)
			hud.toast(Lang.say("TOAST_CHOKED"), Look.AMBER)
		"doll":
			Sfx.at("splinter", spot, 7.0)
			fx.burst("chips", spot, Vector3.UP, 2.0)
			if d.left > 0: hud.toast(Lang.say("TOAST_DOLL", {n = d.left}), Look.AMBER)
		"bare":
			Sfx.at("screech", spot, 6.0, 0.6)
			eye.jar(0.5)
			hud.toast(Lang.say("TOAST_BARE"), Look.AMBER)
		"scatter":
			Sfx.at("kulisap", spot, 5.0, 1.3)
			fx.burst("smoke", spot, Vector3.UP, 1.0)
			hud.toast(Lang.say("TOAST_SCATTER"), Look.DIM)
		"dig":
			Sfx.at("pebble", spot, 3.0, 0.5)
			if at.distance_to(me.pos) < 3.0: coach.meet("pit")
		"erupt":
			Sfx.at("thud", spot, 8.0, 0.8)
			fx.burst("plume", Vector3(e.x, 0.1, e.z))
			fx.burst("clods", Vector3(e.x, 0.1, e.z))
			if battle.boss is Serpent: fx.burst("splash", Vector3(e.x, 0.2, e.z), Vector3.UP, 6.0)
			else: fx.burst("bugs", Vector3(e.x, 0.2, e.z))
			Sfx.at("splash2", spot, 4.0, 0.6)
			if at.distance_to(me.pos) < 6.0: eye.jar(0.4)
		"staff":
			Sfx.at("block", spot, 4.0, 1.25)
			fx.burst("chips", Vector3(e.x, 1.25, e.z), Vector3.UP, 0.35)
			coach.meet("staff")
		"swat":
			Sfx.at("pebble", spot, 0.0, 1.6)
			fx.burst("ichor", Vector3(e.x, d.y, e.z), Vector3.UP, 0.4)
		"returned": if mine: hud.toast(Lang.say("TOAST_RETURNED"), Look.AMBER)
		"tear":
			Sfx.at("screech", spot, 9.0, 0.7)
			scape.lightning(0.8)
		"apart":
			fx.burst("ichor", spot, Vector3.UP, 4.0)
			Sfx.at("nest_die", spot, 9.0, 1.2)
			hud.headline(Lang.say("BOSS_TEARS"), Lang.say("BOSS_TEARS_SUB"), 4.6, Look.RED)
			coach.meet("half")
		"felled":
			Sfx.at("thud", spot, 9.0, 0.6)
			fx.burst("dust", Vector3(e.x, 0.2, e.z), Vector3.UP, 2.5)
			hud.toast(Lang.say("TOAST_DOWN" if battle.boss is Serpent else "TOAST_FELLED"), Look.AMBER)
			if battle.boss is Serpent:
				Sfx.at("splash2", spot, 6.0, 0.5)
				fx.burst("splash", Vector3(e.x, 0.2, e.z), Vector3.UP, 5.0)
				coach.meet("belly")
			eye.jar(0.5)
		"clang":
			props.clang(d.i)
			Sfx.at("clang", spot, 8.0, randf_range(0.95, 1.06))
			fx.burst("spark", Vector3(e.x, 0.95, e.z), Vector3.UP, 0.5)
			if mine: eye.jar(0.25)
			if battle.boss is Serpent and (battle.boss as Serpent).hears(): hud.toast(Lang.say("TOAST_CLANG"), Look.AMBER)
		"grounded":
			Sfx.at("serpent", spot, 9.0, 0.8)
			hud.headline(Lang.say("BOSS_GROUNDED"), Lang.say("BOSS_GROUNDED_SUB"), 4.2, Look.RED)
			coach.meet("belly")
		"moon":
			Sfx.at("serpent", spot, 10.0, 0.6)
			scape.lightning(1.0)
			hud.headline(Lang.say("BOSS_MOON"), Lang.say("BOSS_MOON_SUB"), 4.0, Look.RED)
		"moon_gone":
			Sfx.play("moon_out", 0.0)
			scape.lightning(1.2)
			eye.jar(0.8)
			hud.headline(Lang.say("BOSS_MOON_GONE"), Lang.say("BOSS_MOON_GONE_SUB"), 4.2, Look.RED)
		"lamon":
			Sfx.at("serpent", Vector3(Field.LAMP.x, 3.0, Field.LAMP.y - 3.0), 9.0, 0.9)
			_raids.append([Field.LAMP, 8.0])
			hud.headline(Lang.say("BOSS_LAMON"), Lang.say("BOSS_LAMON_SUB"), 3.6, Look.RED)
		"rises":
			Sfx.at("wing", spot, 8.0, 0.6)
			fx.burst("dust", Vector3(e.x, 0.2, e.z), Vector3.UP, 1.5)
			hud.toast(Lang.say("TOAST_RISES"), Look.RED)
		"cough":
			props.flare = 1.4
			Sfx.at("gush", spot, 6.0, 0.7)
			Sfx.at("charm", spot, 4.0, 0.9)
			fx.burst("embers", Vector3(e.x, 0.9, e.z), Vector3.UP, 3.0)
			fx.flash(Vector3(e.x, 1.0, e.z), Color("ffb45a"), 9.0, 10.0, 0.6)
			hud.toast(Lang.say("TOAST_COUGH"), Look.AMBER)
		"scales":
			Sfx.at("block", spot, 3.0, 1.35)
			fx.burst("spark", spot, Vector3.UP, 0.5)
			if d.by == my_id:
				hud.toast(Lang.say("TOAST_SCALES"), Look.DIM)
				coach.meet("belly")
		"sapped":
			if d.get("who", -1) == my_id:
				Sfx.play("pant", -8.0, 0.9)
				hud.draw.winded()
				hud.toast(Lang.say("TOAST_SAPPED"), Look.RED)
		"rejoin": hud.toast(Lang.say("TOAST_REJOIN"), Look.RED)
		"last":
			Sfx.at("shriek", spot, 9.0, 0.8)
			hud.headline(Lang.say("BOSS_LAST_ORPHAN" if d.orphaned else "BOSS_LAST"), Lang.say("BOSS_LAST_SUB"), 3.6, Look.RED)
		"summon":
			Sfx.at("bata", spot, 6.0, 0.8)
			hud.toast(Lang.say("TOAST_SUMMON" if d.kind == "tiyanak" else "TOAST_SUMMON_SIGBIN"), Look.RED)
		"tabako": hud.toast(Lang.say("TOAST_TABAKO"), Look.AMBER)
		"friend":
			Sfx.play("kapre_laugh", -2.0)
			hud.headline(Lang.say("FRIEND"), Lang.say("FRIEND_SUB"), 4.4, Look.GREEN)
		"wants":
			hud.say(People.get_person(d.who).name, Lang.say("GUEST_WANTS", {item = Lang.say("ITEM_" + String(d.item).to_upper()), pay = WatchHud.things(d.pays)}), 7.0)
			Sfx.at("tabi", spot, 0.0)
		"picked": if mine: Sfx.play("rustle", -10.0, 1.2)
		"wrong_item": hud.say("", Lang.say("GUEST_WRONG"), 3.0)
		"sold":
			Sfx.at("coins", spot, 2.0)
			hud.say(People.get_person(d.who).name, Lang.say("GUEST_THANKS"), 2.6)
		"guest_gone": if d.scared: hud.toast(Lang.say("TOAST_GUEST_RUNS"), Look.DIM)
		"rival_pack":
			Sfx.at("howl", spot, 6.0, 0.9)
			_raids.append([at, 9.0])
			hud.headline(Lang.say("RIVAL_PACK", {who = partner}), Lang.say("RIVAL_PACK_SUB"), 3.2, Look.RED)
		"arrive": if d.who != my_id: hud.toast(Lang.say("LAN_RETURNED", {who = partner}), Look.GREEN)
		"end": _finish(d.how)
	coach.saw(e, mine)

func _cry(d: Dictionary, spot: Vector3) -> void:
	match d.kind:
		"aso": Sfx.any("growl", 2, spot, 3.0)
		"tiyanak": Sfx.at("screech", spot, -6.0, 1.5)
		"tikbalang": Sfx.at("howl" if d.blow == "arangkada" else "growl1", spot, 6.0, 0.7)
		"kapre": Sfx.at("kapre_rumble", spot, 6.0, 1.2)
		"santelmo": Sfx.at("santelmo", spot, 5.0, 1.4)
		"barang", "larawan": Sfx.at("whisper" if d.blow != "sakmal" else "kulisap", spot, 6.0, 0.8)
		"multo": Sfx.at("whisper", spot, 4.0)
		"balo": Sfx.at("hiss" if d.blow != "tili" else "breath", spot, 7.0)
		"sigbin": Sfx.at("clap_ears", spot, 5.0, 1.2)
		"bakunawa": Sfx.at("serpent", spot, 7.0, {"tuka": 1.3, "tuka2": 1.5, "buga": 1.1}.get(d.blow, 0.9))

func _on_hit(d: Dictionary, at: Vector2) -> void:
	var spot := Vector3(at.x, d.y, at.y)
	var from := Vector3(me.pos.x, spot.y, me.pos.y)
	var dir := (from - spot).normalized()
	if d.type != "asin":
		fx.burst("blood" if d.kind != "multo" else "mist", spot + dir * 0.25, dir + Vector3(0, 0.5, 0), 1.7 if d.heavy or d.crit > 1.4 else 1.0)
	cast.hit(d.on, from, 1.2 if d.heavy else 0.6)
	if d.type in ["talim", "tusok", "latigo", "bala"]:
		if d.heavy: Sfx.at("flesh_heavy", spot, 5.0, randf_range(0.95, 1.05))
		else: Sfx.any("flesh", 3, spot, 2.0)
	elif d.type == "bato":
		Sfx.at("pebble", spot, 6.0, 0.8)
		Sfx.any("flesh", 3, spot, -3.0)
	if d.who != my_id:
		return
	hud.draw.show_beast(d.on)
	hud.draw.mark(2 if d.dead else (1 if d.crit > 1.4 else 0))
	var note := ""
	if d.weak > 1.3: note = Lang.say("NOTE_WEAK")
	elif d.weak < 0.75: note = Lang.say("NOTE_STRONG")
	hud.draw.number(spot + Vector3(0, 0.35, 0), d.n, d.crit > 1.4, note)
	if d.type in ["talim", "tusok", "latigo"]:
		_hold(0.085 if d.heavy or d.crit >= 1.9 else 0.038)
		eye.jar(0.45 if d.heavy else 0.18)
		eye.hands.kick(Vector3(0, 0.2, 0.9))
	if d.crit > 1.4:
		Sfx.at("crit", spot, 0.0)

func _on_slain(d: Dictionary, at: Vector2) -> void:
	cast.bury(d.who, d.kind != "kalahati" or true)
	var spot := Vector3(at.x, d.y + 0.8, at.y)
	fx.burst("ichor" if d.kind != "multo" else "mist", spot, Vector3.UP, 1.4)
	fx.burst("embers", spot, Vector3.UP, 1.2)
	Sfx.at("die", spot, 4.0, {"tiyanak": 1.5, "aso": 1.1, "tikbalang": 0.7, "kapre": 0.5, "balo": 0.65, "barang": 0.6, "santelmo": 1.8, "sigbin": 1.2, "bakunawa": 0.4, "manika": 1.4, "multo": 1.3}.get(d.kind, 1.0))
	if d.by == my_id:
		_hold(0.06)
	if d.kind == battle.config.boss:
		_hold(0.45)
		eye.jar(1.2)
		fx.flash(spot, Color("ffd0a0"), 16.0, 24.0, 1.8)

func _finish(how: String) -> void:
	if ending:
		return
	ending = true
	eye.building = ""
	if how == "won" and link is WatchRace and not (link as WatchRace).won():
		how = "behind"
	if how == "behind":
		_end_in = 4.6
		eye.active = false
		hud.headline(Lang.say("RACE_LOST"), Lang.say("RACE_LOST_SUB"), 5.0, Look.RED)
		Sfx.play("lose", 0.0)
	elif how == "ahead":
		_end_in = 5.0
		scape.dawn()
		hud.headline(Lang.say("RACE_WON"), Lang.say("RACE_WON_SUB"), 5.0, Look.AMBER)
		Sfx.play("win", 0.0)
	elif how == "won":
		_end_in = 6.5
		var last: bool = battle.config.get("last", false)
		if last:
			_lights_back()
		else:
			scape.dawn()
			hud.headline(Lang.say("WON"), Lang.say("WON_SUB" + _called(battle.config.boss)), 6.0, Look.AMBER)
		Sfx.play("win", 0.0)
		get_tree().create_timer(2.4, false).timeout.connect(func() -> void: if is_inside_tree(): Sfx.play("rooster", -6.0))
	else:
		_end_in = 3.4
		eye.active = false
		hud.headline(Lang.say("LOST"), Lang.say("LOST_SUB"), 4.0, Look.RED)
		Sfx.play("lose", 0.0)

## The end of the last night: the moon first, then every window in the village, and only then the sun.
func _lights_back() -> void:
	_end_in = 10.5
	hud.headline(Lang.say("WON_LAST"), Lang.say("WON_LAST_SUB"), 8.0, Look.AMBER)
	var at := battle.boss.pos if battle.boss else Field.PLAZA
	fx.burst("embers", Vector3(at.x, 1.0, at.y), Vector3.UP, 8.0)
	var later := func(seconds: float, what: Callable) -> void:
		get_tree().create_timer(seconds, false).timeout.connect(func() -> void: if is_inside_tree(): what.call())
	later.call(2.2, func() -> void:
		scape.set_town_power(true)
		scape.apply_state(scape.ready_state())
		store.set_fan(true)
		_lit = true
		props.flare = 1.4
		Sfx.play("charm", -2.0, 0.7)
		Sfx.play("hum", -12.0))
	later.call(4.0, func() -> void: Sfx.play("radio", -12.0))
	later.call(5.0, scape.dawn)

func _walled(from: Vector3) -> bool:
	var at := Vector2(from.x, from.z)
	if from.y > 2.6 or at.distance_to(me.pos) < 1.2:
		return false
	return battle.field.roofed(at) != battle.field.roofed(me.pos) and not battle.field.sight(me.pos, at)

func _exit_tree() -> void:
	if Sfx.occluder.get_object() == self:
		Sfx.occluder = Callable()
	if link:
		link.close()
	battle.close()
