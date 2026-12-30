extends Node
## Stages moments of the watch and saves what the player would see to build/watch/<name>.png.
## --shots=a,b picks some; --lang=fil; --quality=0

var night: WatchNight
var b: Battle
var f: Fighter
var want: PackedStringArray = []
var _intent := Intent.new()
var _freeze := true

func _ready() -> void:
	var lang := "en"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="): want = a.trim_prefix("--shots=").split(",")
		elif a.begins_with("--lang="): lang = a.trim_prefix("--lang=")
		elif a.begins_with("--quality="): Settings.values.quality = int(a.trim_prefix("--quality="))
	DirAccess.make_dir_recursive_absolute("res://build/watch")
	Settings.values.hints = false
	Settings.values.language = lang
	Settings.apply()
	for id in want:
		if id.begins_with("ui_"):
			await _page(id.trim_prefix("ui_"))
			await _snap(id + ("" if lang == "en" else "_" + lang))
			_ui.free()
			_stage.free()
			continue
		_begin()
		await _go(6)
		await call("s_" + id)
		await _snap(id + ("" if lang == "en" else "_" + lang))
		night.free()
	print("PASS watch_shots")
	get_tree().quit()

var _ui: Screens
var _stage: Node3D
const LOST := {won = false, how = "dark", score = 1440, factor = 1.0, rank = "-", lines = [["nests", 2, 1800], ["skill", 9, 270], ["falls", 3, -1050]], t = 401.0, lamp = 0.0, level = "tanod", night = 0, nests = 2, lesson = "LESSON_TIKBALANG"}
const WON := {won = true, how = "won", score = 7891, factor = 1.0, rank = "A", lines = [["nests", 3, 2700], ["boss", 1, 2500], ["lamp", 65, 1170], ["time", 522, 1032], ["clean", 188, 448], ["skill", 14, 391], ["falls", 1, -350]], t = 522.0, lamp = 65.0, level = "tanod", night = 0, nests = 3, lesson = ""}
func _page(id: String) -> void:
	_stage = TitleStage.new()
	add_child(_stage)
	_ui = Screens.new()
	add_child(_ui)
	var book := WatchBook.new("user://shots_none.json")
	var battle := Battle.new(0, "tanod", 100)
	battle.fighters[1].stuff = {kahoy = 6, bakal = 7, asin = 3, gas = 2}
	battle.fighters[1].bench.assign(["talas1"])
	match id:
		"title": _ui.title()
		"play": _ui.watch.play(book)
		"play2": book.won = ["una"]; book.night = 1; _ui.watch.play(book)
		"play3": book.won = ["una", "dalawa"]; book.night = 2; _ui.watch.play(book)
		"won3": _ui.watch.account(_with(WON, {last = true, night = 2, lines = [["nests", 3, 2700], ["boss_bakunawa", 1, 2500], ["lamp", 65, 1170], ["time", 522, 1032], ["clean", 188, 448], ["skill", 14, 391], ["falls", 1, -350]]}), {best = true, before = 6100}, false, true)
		"ending":
			book.best = {"una/tanod": {score = 7891, rank = "A", t = 522.0, lamp = 65}, "dalawa/madali": {score = 6212, rank = "A", t = 543.0, lamp = 76}, "huli/tanod": {score = 9120, rank = "S", t = 611.0, lamp = 80}}
			_stage.free(); _stage = TitleStage.new(true); add_child(_stage); _ui.watch.ending(book)
		"how": _ui.watch.how("watch")
		"charms": _ui.watch.charms(["ganti", "bitag", "ningas"])
		"charms2": _ui.watch.charms(["tibay", "gaan", "santelmo"])
		"bench": _ui.watch.bench(battle.fighters[1], battle)
		"pause": _ui.watch.pause(false)
		"won": _ui.watch.account(WON, {best = true, before = 6100}, false, true)
		"lost": _ui.watch.account(LOST, {best = false, before = 0}, true, false)
		"legacy": _ui.legacy()
		"lan": _ui.watch_lan.menu({"192.168.1.20": {name = "Ana", mode = "race", proto = Wire.PROTO, port = 1}, "192.168.1.31": {name = "Jun", mode = "watch", proto = 1, port = 1}}, "The connection was lost.")
		"lobby": _ui.watch_lan.lobby("watch", true, "Apo", "", "tanod", 1, ["192.168.1.20", "10.0.0.2"], true)
		"joined": _ui.watch_lan.lobby("race", false, "Ana", "Apo", "bangungot", 1, [])
		"race": _ui.watch.account(_with(WON, {shared = true, host = true, race = {won = true, who = "Ana", nests = 2, lamp = 41}}), {best = false, before = 0}, false, false)
		"raced": _ui.watch.account(_with(LOST, {shared = true, host = false, race = {won = false, who = "Apo", nests = 3, lamp = 88}}), {best = false, before = 0}, false, false)
		"boards":
			for i in 12: book.file_endless({level = "tanod" if i % 3 else "bangungot", score = 14250 - i * 811, nests = 16 - i, t = 1262.0 - i * 60})
			book.best["dalawa/madali"] = {score = 6212, rank = "A", t = 343.0, lamp = 76}
			book.best["una/tanod"] = {score = 7891, rank = "A", t = 522.0, lamp = 65}
			DirAccess.remove_absolute(ProjectSettings.globalize_path("user://shots_none.json")); _ui.watch.boards(book)
		"endless": _ui.watch.account({won = false, endless = true, how = "dark", score = 8120, factor = 1.0, rank = "-", lines = [["nests", 11, 5500], ["bosses", 2, 3000], ["skill", 21, 420], ["falls", 4, -800]], t = 801.0, lamp = 0.0, level = "tanod", night = 0, nests = 11, lesson = "LESSON_WINDED"}, {best = true, before = 6400, place = 1}, false, true)
		_: _ui.settings("title", id.to_upper())
	battle.close()
	await _go(12)

static func _with(a: Dictionary, more: Dictionary) -> Dictionary:
	var out := a.duplicate()
	out.merge(more, true)
	return out

## A second watchman who does as told.
class Puppet extends WatchLink:
	var battle: Battle
	var asks := Intent.new()
	func step(ask: Callable) -> bool:
		battle.step({1: ask.call(battle, battle.fighters[1]), 2: asks})
		return true
	func close() -> void: battle = null

var other: Fighter
var puppet: Puppet
func _pair(weapon: String, at := Vector2(1.4, -5.4), race := false) -> void:
	night.free()
	b = Battle.new(0, "tanod", 100, [1, 2])
	f = b.fighters[1]
	other = b.fighters[2]
	puppet = Puppet.new()
	puppet.battle = b
	var racing := WatchRace.new(b)
	racing.rival = {nests = 2, lamp = 63.0, hp = 80.0, boss = 0.42, over = "", t = 9.0}
	racing._ready = true
	night = WatchNight.new(b, 1, racing if race else puppet)
	night.partner = "Ana"
	night.eye.auto = func(_b: Battle) -> Intent:
		_intent.yaw = night.eye._yaw
		_intent.pitch = night.eye._pitch
		return _intent
	add_child(night)
	await _go(6)
	_dark()
	other.owned.assign(["itak", "sibat", "buntot", "sumpak", "tirador"])
	other.weapon = weapon
	other.pos = at
	puppet.asks.yaw = 0.6
	_at(-0.4, -3.4, Vector3(at.x, 1.1, at.y), true)

func s_mate() -> void: await _pair("itak"); await _run(0.8); _still()
func s_mate_spear() -> void: await _pair("sibat"); puppet.asks.yaw = 1.3; await _run(0.8); _still()
func s_mate_gun() -> void: await _pair("sumpak"); puppet.asks.yaw = 2.2; await _run(0.8); _still()
func s_mate_sling() -> void: await _pair("tirador"); puppet.asks.yaw = 2.4; await _run(0.8); _still()
func s_mate_whip() -> void: await _pair("buntot"); puppet.asks.yaw = 2.2; await _run(0.8); _still()
func s_mate_guard() -> void: await _pair("itak"); puppet.asks.yaw = 2.4; puppet.asks.bits = Intent.GUARD; await _run(0.8); _still()
func s_mate_wind() -> void: await _hits(0.10)
func s_mate_blow() -> void: await _hits(0.24)
func s_mate_through() -> void: await _hits(0.34)
func _hits(after: float) -> void:
	await _pair("itak"); puppet.asks.yaw = 2.0; await _run(0.8); puppet.asks.bits = Intent.HIT; await _run(0.05); puppet.asks.bits = 0; await _run(after); _still()
func s_mate_fight() -> void:
	await _pair("sibat", Vector2(1.8, -6.4)); var o := _beast("tikbalang", -0.6, -9.0); o.prey = other; puppet.asks.yaw = 0.7; puppet.asks.bits = Intent.TORCH; await _run(1.1); _still()
func s_mate_down() -> void: await _pair("itak"); await _run(0.3); other.hp = 0.0; other.begin("down"); other.down = 4.0; await _run(1.0); _still()
func s_rival() -> void: await _pair("itak", Vector2(0, 0), true); b.fighters.erase(2); _at(0.0, -2.2, Vector3(-8, 1.4, -6.0), true); night.hud.headline(Lang.say("RIVAL_PACK", {who = "Ana"}), Lang.say("RIVAL_PACK_SUB"), 9.0, Look.RED); await _run(1.0); _still()

func _begin(level := "tanod") -> void:
	b = Battle.new(0, level, 100)
	f = b.fighters[1]
	night = WatchNight.new(b)
	night.eye.auto = func(_b: Battle) -> Intent:
		_intent.yaw = night.eye._yaw
		_intent.pitch = night.eye._pitch
		var c := _intent
		_intent = Intent.new()
		_intent.bits = c.bits & Intent.TORCH
		return c
	add_child(night)

func _go(n: int) -> void:
	for i in n:
		await get_tree().process_frame

## Runs the battle on for a while.
func _run(seconds: float) -> void:
	var until := b.t + seconds
	while b.t < until and is_instance_valid(night):
		await get_tree().process_frame

func _snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/watch/%s.png" % id)

func _at(x: float, z: float, to: Vector3, torch := false) -> void:
	f.pos = Vector2(x, z)
	f.vel = Vector2.ZERO
	var d := to - Vector3(x, Fighter.EYE, z)
	night.eye.face(atan2(-d.x, -d.z), atan2(d.y, Vector2(d.x, d.z).length()))
	_intent.bits = Intent.TORCH if torch else 0

func _dark() -> void:
	b.beasts.clear()
	b.fall_dark()
	night.scape.dusk = 0.0
	b.director.battle = null
	b.director = Quiet.new()
	night._warm = 0
	b.take_events()
	night.hud._big_queue.clear()
	night.hud._big_t = 0.0

class Quiet extends Director:
	func step(_dt: float) -> void: pass
	func nest_fell() -> void: pass

func _beast(kind: String, x: float, z: float, blow := "", t := 0.0) -> Beast:
	var o := b.spawn(kind, Vector2(x, z), "hunt", -1)
	o.prey = f
	o.go("close")
	o.face = atan2(f.pos.x - x, f.pos.y - z)
	if blow != "":
		o.set_meta("blow", blow)
	return o

func _still() -> void:
	night.set_process(false)

# --- places
func s_dusk() -> void: _at(0.2, 4.9, Vector3(0, 1.0, 2.75)); await _run(1.6)
func s_dusk_street() -> void: _at(0.0, -2.2, Vector3(-8, 1.6, -6.0)); await _run(1.6)
func s_bench() -> void: _at(1.3, 7.4, Vector3(2.55, 0.8, 5.95)); await _run(1.0)
func s_night_store() -> void: _dark(); _at(1.6, 5.4, Vector3(0, 1.0, 2.75)); await _run(1.6)
func s_night_street() -> void: _dark(); _at(0.0, -2.2, Vector3(-8, 1.4, -6.0), true); await _run(1.6)
func s_site3() -> void: await _site(3)
func s_site4() -> void: await _site(4)
func s_site5() -> void: await _site(5)
func s_site6() -> void: await _site(6)
func s_site7() -> void: await _site(7)
func _site(i: int) -> void:
	_dark(); var at := b.field.near(Field.NESTS[i].at); b.nests[0].at = at; b.nests[0].woken = true; night.props.replant(0)
	var from := at
	for k in 16:
		var p := b.field.near(at + Vector2.from_angle(TAU * k / 16.0) * 5.0)
		if p.distance_to(at) > 4.0 and p.distance_to(at) < 6.0 and b.field.sight(p, at) and (from == at or p.length() < from.length()): from = p
	_at(from.x, from.y, Vector3(at.x, 0.8, at.y), true); await _run(1.0)
func s_nest_balete() -> void: _dark(); _at(b.nests[0].at.x + 3.5, b.nests[0].at.y + 3.0, Vector3(b.nests[0].at.x, 1.0, b.nests[0].at.y), true); await _run(1.2)
func s_nest_house() -> void: _dark(); _at(b.nests[1].at.x - 2.2, b.nests[1].at.y - 1.8, Vector3(b.nests[1].at.x, 1.0, b.nests[1].at.y), true); await _run(1.2)
func s_nest_grove() -> void: _dark(); _at(b.nests[2].at.x + 3.0, b.nests[2].at.y - 2.6, Vector3(b.nests[2].at.x, 1.0, b.nests[2].at.y), true); await _run(1.2)
func s_builds() -> void:
	_dark(); f.stuff = {kahoy = 20, bakal = 20, asin = 20, gas = 20}; _at(0.0, -6.5, Vector3(0, 0.6, -2.5), true)
	b.fighters[1].pos = Vector2(0, -5.0)
	for p: Array in [["harang", Vector2(-1.4, -2.6)], ["suyak", Vector2(1.2, -2.8)], ["guhit", Vector2(-1.2, -4.0)], ["sulo", Vector2(2.4, -4.2)]]:
		f.act = ""; b.raise_build(f, p[0], p[1], 0.0)
	_at(0.4, -8.2, Vector3(1.1, 0.0, -5.0), true); night.eye.building = "harang"; await _run(1.0)

# --- weapons
func _hold(w: String) -> void: f.owned.assign(["itak", "tirador", "sibat", "buntot", "sumpak"]); _dark(); _at(0.0, -4.6, Vector3(-9, 1.3, -4.6), true); f.take(w); await _run(0.8)
func s_itak() -> void: await _hold("itak")
func s_sibat() -> void: await _hold("sibat")
func s_buntot() -> void: await _hold("buntot")
func s_tirador() -> void: await _hold("tirador")
func s_sumpak() -> void: await _hold("sumpak")
func _swing(w: String, press: int, seconds: float, hold := false) -> void:
	await _hold(w)
	var until := b.t + seconds
	while b.t < until:
		_intent.bits |= press
		if not hold: until = minf(until, b.t + seconds); press = 0
		await get_tree().process_frame
	_still()
func s_itak_swing() -> void: await _swing("itak", Intent.HIT, 0.20)
func s_itak_heavy() -> void: await _swing("itak", Intent.HIT, 0.52, true)
func s_itak_guard() -> void: await _swing("itak", Intent.GUARD, 0.35, true)
func s_sibat_swing() -> void: await _swing("sibat", Intent.HIT, 0.24)
func s_buntot_swing() -> void: await _swing("buntot", Intent.HIT, 0.24)
func s_tirador_draw() -> void: await _swing("tirador", Intent.HIT, 0.6, true)
func s_sumpak_blast() -> void: await _swing("sumpak", Intent.HIT, 0.16)
func s_sumpak_reload() -> void: await _hold("sumpak"); f.loaded = false; await _swing("sumpak", Intent.HIT, 0.9, true)
func s_drink() -> void: await _hold("itak"); f.hp = 40; _intent.bits |= Intent.HEAL; await _run(0.55); _still()

# --- beasts, each a couple of metres off, first at rest and then winding up
func _meet(kind: String, near: float, seconds: float, lamp := true) -> void:
	_dark(); _at(0.0, -4.6, Vector3(-9, 1.2, -4.6), lamp); _beast(kind, -near, -4.6); await _run(seconds); _still()
func s_aso() -> void: await _meet("aso", 4.2, 0.35)
func s_aso2() -> void: await _meet("aso", 2.6, 1.3)
func s_tiyanak() -> void: await _meet("tiyanak", 3.4, 0.5, false)
func s_tikbalang() -> void: await _meet("tikbalang", 5.0, 0.5)
func s_multo() -> void: await _meet("multo", 4.0, 0.5, false)
func s_multo_lit() -> void: await _meet("multo", 3.4, 0.7)
func s_kapre() -> void: await _meet("kapre", 5.0, 0.6)
func s_balo() -> void: _dark(); b.call_boss(); _at(0.0, -4.6, Vector3(-6, 1.4, -4.6), true); b.boss.pos = Vector2(-4.0, -4.6); await _run(0.5); _still()
func s_balo_air() -> void:
	_dark(); b.call_boss(); _at(0.0, -4.6, Vector3(-6, 2.8, -5.6), true); b.boss.pos = Vector2(-5.0, -5.6)
	await _run(0.3); b.boss.hp = b.boss.most * 0.6; for i in 300: b.step({})
	b.take_events()
	await _run(0.2)
	var d: Vector2 = b.boss.pos - f.pos; night.eye.face(atan2(-d.x, -d.y), 0.35); await _run(0.3); _still()
# --- the second night
func s_santelmo() -> void: await _meet("santelmo", 4.0, 0.5, false)
func s_santelmo_wind() -> void: await _winding("santelmo", 5.0, 0.5)
func s_fireball() -> void: await _winding("santelmo", 8.0, 0.0); night.set_process(true); _still(); night.set_process(true); await _run(1.25); _still()
func s_spill() -> void: _dark(); _at(0.0, -4.6, Vector3(-4, 0.4, -4.6)); b.spill(Vector2(-3.4, -4.6), 1.25, 6.0); await _run(1.0); _still()
func s_torch() -> void: _dark(); f.stuff = {kahoy = 20, bakal = 20, asin = 20, gas = 20}; _at(0.0, -4.6, Vector3(-9, 1.2, -4.6)); b.raise_build(f, "sulo", Vector2(-2.6, -4.2), 0.0); await _run(1.2); _still()
func s_burst() -> void: await _winding("santelmo", 2.0, 0.8)
func _winding(kind: String, near: float, into: float) -> void:
	await _second(); _at(0.0, -4.6, Vector3(-9, 1.2, -4.6)); var o := _beast(kind, -near, -4.6)
	for i in 500:
		await get_tree().process_frame
		if o.state == "wind" and o.t > into: break
	_still()
func _second(which := 1) -> void:
	night.free(); b = Battle.new(which, "tanod", 100); f = b.fighters[1]; night = WatchNight.new(b)
	night.eye.auto = func(_b: Battle) -> Intent:
		_intent.yaw = night.eye._yaw
		_intent.pitch = night.eye._pitch
		var c := _intent
		_intent = Intent.new()
		_intent.bits = c.bits & Intent.TORCH
		return c
	add_child(night); await _go(6); _dark()
func _barang(near := 4.6, torch := true) -> Weaver:
	await _second(); b.call_boss(); _at(0.0, -4.6, Vector3(-6, 1.4, -4.6), torch); b.boss.pos = Vector2(-near, -4.6); return b.boss
func s_barang() -> void: await _barang(3.4); await _run(0.5); _still()
func s_barang_dark() -> void: await _barang(6.0, false); await _run(0.5); _still()
func s_barang_blow(blow := "hukay", into := 0.5, stage := 1, near := 5.0) -> void:
	var w := await _barang(near); w.stage = stage; w.set_meta("blow", blow); w.prey = f
	if blow == "balik": await _run(0.3); w.start(blow)
	for i in 900:
		await get_tree().process_frame
		if w.state == "wind" and w.t > into and w.blow == blow: break
		if w.state in ["swarm", "travel"]: w.pos = Vector2(-near, -4.6)
	_still()
func s_barang_bugs() -> void: await s_barang_blow("kulisap", 0.55); night.set_process(true); await _run(0.7); _still()
func s_barang_staff() -> void: await s_barang_blow("tungkod", 0.4, 1, 2.2)
func s_pit() -> void:
	var w := await _barang(6.0); w.prey = f; w.attack = w.spec.attacks.hukay; await _run(0.2); b._dig_at(w); await _run(0.55)
	_at(b.pits[0].at.x + 3.2, b.pits[0].at.y, Vector3(b.pits[0].at.x, 0.1, b.pits[0].at.y), true); await _run(0.1); _still()
func s_erupt() -> void: await s_pit(); night.set_process(true); await _run(0.31); _still()
func s_erupt2() -> void: await s_pit(); night.set_process(true); await _run(0.38); _still()
func s_barang_ready() -> void: var w := await _barang(2.6); w.dolls = 0; w.rest_left = 9.0; w.go("circle"); await _run(0.6); _still()
func s_barang_back() -> void: await s_barang_blow("balik", 0.25, 1, 2.2)
func s_dolls() -> void:
	await _barang(9.0); await _run(0.3); var d: Beast
	for o: Beast in b.beasts:
		if o.kind == "manika": d = o; break
	var from := b.field.near(d.pos + Vector2(1.6, 1.6)); _at(from.x, from.y, Vector3(d.pos.x, 1.0, d.pos.y), true); await _run(0.6); _still()
func s_images() -> void:
	var w := await _barang(5.5, false); await _run(0.2); w.dolls = 0; w.hp = w.most * 0.5; w.stage = 2; w._multiply(); w.go("circle"); w.pos = Vector2(-5.5, -4.6); var k := 0
	for o: Beast in b.beasts:
		if o.kind == "larawan": o.pos = Vector2(-5.0, -6.8 + 4.2 * k); k += 1
	await _run(0.25); _still()
func s_swarm_man() -> void: var w := await _barang(3.6); w.stage = 3; w.dolls = 0; await _run(0.6); _still()
# --- the last night
## The serpent, already as far as `stage`, `near` metres down the lane with its body out behind it.
func _serpent(near := 5.0, stage := 2, torch := true) -> Serpent:
	await _second(2); b.call_boss(); var s: Serpent = b.boss; s.stage = stage; s._hungry = 1.0e9; s.rest_left = 1.0e9
	s.prey = f; s.hp = s.most * [1.0, 0.6, 0.3][stage - 1]; _at(0.0, -4.6, Vector3(-6, 1.3, -4.6), torch)
	s.up = stage == 1; _lie(s, near); return s
func _lie(s: Serpent, near: float) -> void:
	s.pos = Vector2(-near, -4.6); s.face = atan2(-1.0, 0.0); s.y = Serpent.HIGH if s.up else 0.0
	for i in s.coil.size(): s.coil[i] = Vector3(-near - Serpent.GAP * (i + 1) * 0.92, s.y, -4.6 + 0.9 * sin(i * 0.7))
func s_ser() -> void: var s := await _serpent(4.4); s.go("circle"); await _run(0.5); _lie(s, 4.4); await _run(0.05); _still()
func s_ser_dark() -> void: var s := await _serpent(6.5, 2, false); s.go("circle"); await _run(0.5); _lie(s, 6.5); await _run(0.05); _still()
func s_ser_side() -> void:
	var s := await _serpent(5.0); s.go("circle"); await _run(0.4); _lie(s, 3.0); _at(-6.5, -8.3, Vector3(-6.5, 0.6, -4.6), true); await _run(0.05); _still()
func s_ser_air() -> void:
	var s := await _serpent(8.0, 1, false); s.go("circle"); await _run(0.3); _lie(s, 7.0); _at(0.0, -4.6, Vector3(-9, 5.0, -4.6)); await _run(0.05); _still()
func _ser_blow(blow: String, state: String, into: float, near: float, stage := 2) -> void:
	var s := await _serpent(near, stage); s.go("circle"); await _run(0.5); _lie(s, near); s.rest_left = 0.0; s.start(blow); f.hp = 9999.0
	if state == "strike": s.t = s.span - 0.02
	for i in 300:
		await get_tree().process_frame
		if s.state == state and s.t >= into: break
	_still()
func s_ser_tuka() -> void: await _ser_blow("tuka", "wind", 0.45, 2.6)
func s_ser_tuka2() -> void: await _ser_blow("tuka", "strike", 0.08, 2.9)
func s_ser_tail() -> void: await _ser_blow("hambalos", "wind", 0.8, 3.0)
func s_ser_tail2() -> void: await _ser_blow("hambalos", "strike", 0.12, 3.4)
func s_ser_rush() -> void: await _ser_blow("daluhong", "wind", 0.8, 6.0)
func s_ser_hukay() -> void: await _ser_blow("hukay", "wind", 0.6, 5.0, 3)
func s_ser_spit() -> void: await _ser_blow("buga", "wind", 0.8, 7.0, 1)
func s_ser_shot() -> void: await _ser_blow("buga", "wind", 0.85, 9.0, 1); night.set_process(true); await _run(0.5); _still()
func s_ser_dive() -> void: await _ser_blow("sisid", "strike", 0.35, 9.0, 1)
func s_ser_stun() -> void: var s := await _serpent(2.6); s.stun(3.0, false); _lie(s, 2.6); await _run(0.8); _still()
func s_ser_belly() -> void:
	var s := await _serpent(3.0); s.stun(3.0, false); _lie(s, 3.0); await _run(0.5); var at := s.belly.pos; _at(at.x, at.y - 2.3, Vector3(at.x, 0.3, at.y), true); await _run(0.1); _still()
func s_ser_swallow() -> void:
	var s := await _serpent(6.0, 3, false); s.up = true; s.y = 6.0; s.go("swallow", 3.4); _at(4.0, -2.4, Vector3(0.0, 11.0, -12.0)); await _run(1.7); _still()
func s_ser_die() -> void:
	var s := await _serpent(4.4); await _run(0.3); _lie(s, 4.4); await _run(0.1); s.harm(99999.0, "talim", 0.0, f.pos, f); await _run(0.42); _still()
func _words(head: String, lesson: String, keys: Array, toasts: Array) -> void:
	night.hud._big_queue.clear(); night.hud._big_t = 0.0; night.hud.headline(Lang.say(head), Lang.say(head + "_SUB"), 9.0, Look.RED); night.coach._lessons.clear()
	for t: String in toasts: night.hud.toast(Lang.say(t), Look.AMBER)
	Settings.values.hints = true; await _run(0.4); _still(); night.hud.coach(lesson, keys, {}); await _go(3); Settings.values.hints = false
func s_word_pots() -> void: var s := await _serpent(8.0, 1, false); s.go("circle"); s.noise = 0.7; var p: Vector2 = b.pots[0].at; _at(p.x + 1.0, p.y - 0.8, Vector3(p.x, 0.9, p.y)); await _words("BOSS_SOON_BAKUNAWA", "COACH_POTS", ["act"], ["TOAST_CLANG", "TOAST_RISES"])
func s_word_belly() -> void: var s := await _serpent(5.0, 3); s.go("circle"); await _words("BOSS_GROUNDED", "COACH_BELLY", ["hit"], ["TOAST_COUGH", "TOAST_SCALES"])
func s_word_sig() -> void: await _sig(3.0, "circle"); night.set_process(true); await _words("BOSS_MOON_GONE", "COACH_SIGBIN", ["guard"], ["TOAST_SAPPED", "TOAST_SUMMON_SIGBIN"])
func s_word_lamp() -> void: var s := await _serpent(8.0, 1, false); s.y = 4.4; s.go("hover", 11.0); _at(WatchNights.BELL.x, WatchNights.BELL.y + 1.2, Vector3(WatchNights.BELL.x, 1.4, WatchNights.BELL.y)); await _words("BOSS_LAMON", "COACH_POTS", ["act"], ["TOAST_DOWN"])
func s_word_won() -> void: await _second(2); _at(0.0, -4.6, Vector3(-9, 3.0, -9)); b.over = "won"; await _run(0.05); await _go(330)
func s_ser_lamp() -> void:
	var s := await _serpent(6.0, 1, false); s.pos = Field.FRONT; s.y = 4.4; s.go("hover", 11.0); _at(1.5, -8.0, Vector3(0, 3.4, -1.0)); await _run(2.4); _still()
func s_moon() -> void: await _second(2); _at(5.6, -4.8, Vector3(-3.0, 8.5, -12.0)); await _run(1.0); _still()
func s_moon_half() -> void: await _second(2); _at(5.6, -4.8, Vector3(-3.0, 8.5, -12.0)); await _run(0.5); night.scape.eaten = 0.55; night.scape.follow(night.eye.position, 0.01); night.set_process(false); await _go(3)
func s_moon_gone() -> void: await _serpent(30.0, 3, false); _at(5.6, -4.8, Vector3(-3.0, 8.5, -12.0)); await _run(3.0); _still()
func s_pot() -> void: await _second(2); var p: Vector2 = b.pots[1].at; _at(p.x - 1.3, p.y - 1.5, Vector3(p.x, 0.9, p.y), true); await _run(0.8); _still()
func s_pot_dark() -> void: await _serpent(9.0, 1, false); var p: Vector2 = b.pots[0].at; _at(p.x + 2.4, p.y - 2.2, Vector3(p.x, 1.0, p.y)); await _run(0.8); _still()
func _sig(near: float, state: String, blow := "", into := 0.3, torch := true) -> void:
	await _second(2); _at(0.0, -4.6, Vector3(-6, 0.7, -4.6), torch); var o := _beast("sigbin", -near, -4.6); await _run(0.2); o.pos = Vector2(-near, -4.6); o.face = atan2(-1.0, 0.0)
	if blow != "":
		o.start(blow)
		for i in 200:
			await get_tree().process_frame
			if o.state == state and o.t >= into: break
	else: o.go(state); o.rest_left = 99.0; await _run(0.7)
	_still()
func s_sig() -> void: await _sig(2.6, "circle")
func s_sig_near() -> void: await _sig(1.7, "circle"); b.beasts[-1].pos = Vector2(-2.0, -4.6); _at(-0.2, -4.6, Vector3(-2.0, 0.4, -4.6), true); night.set_process(true); await _run(0.05); _still()
func _low(from: Vector3, to: Vector3) -> void: night.set_process(false); night.eye.set_process(false); night.eye.camera.global_position = from; night.eye.camera.look_at(to); night.eye.hands.visible = false; await _go(2)
func s_sig_low() -> void: await _sig(2.6, "circle"); var at: Vector2 = b.beasts[-1].pos; await _low(Vector3(at.x + 1.5, 0.5, at.y), Vector3(at.x, 0.45, at.y))
func s_sig_low2() -> void: await _sig(2.6, "circle"); var at: Vector2 = b.beasts[-1].pos; await _low(Vector3(at.x, 0.6, at.y + 1.7), Vector3(at.x, 0.45, at.y))
func s_sig_dark() -> void: await _sig(4.0, "circle", "", 0.0, false)
func s_sig_grab() -> void: await _sig(3.2, "wind", "dakma", 0.45)
func s_sig_whip() -> void: await _sig(2.3, "strike", "hagupit", 0.07)
func s_drinks() -> void:
	var w := await _barang(3.6); w.dolls = 0; w.stage = 3; await _run(0.2); w._then = "hinga"; w._to = b.field.near(Field.FRONT + Vector2(0, -0.6)); w._land()
	_at(1.2, -4.8, Vector3(w.pos.x, 1.3, w.pos.y)); await _run(1.2); _still()
func s_pack() -> void:
	_dark(); _at(0.0, -4.6, Vector3(-9, 1.0, -4.6), true)
	_beast("aso", -4.0, -5.8); _beast("aso", -5.2, -3.6); _beast("tiyanak", -3.6, -4.4); _beast("tikbalang", -8.0, -5.0); await _run(0.7); _still()
func s_warn_red() -> void:
	_dark(); _at(0.0, -4.6, Vector3(-9, 1.2, -4.6), true); var o := _beast("tikbalang", -5.0, -4.6)
	for i in 400:
		await get_tree().process_frame
		if o.state == "wind" and o.t > 0.5: break
	_still()
func s_hurt() -> void: await _meet("aso", 2.2, 0.3); night.set_process(true); f.hp = 26; night.hud.hurt(Vector2(-3, -3), 20); night.hud.toast("+2 scrap"); night.hud.toast(Lang.say("TOAST_PARRY"), Look.AMBER); night.hud.headline(Lang.say("RAID"), Lang.say("RAID_SUB_SIEGE"), 3.0, Look.RED); Settings.values.hints = true; night.hud.coach("COACH_GUARD", ["guard"]); await _run(0.25); _still()
## Climbing out past a neighbour, seen by the one who climbs: at the counter, on it, and just outside.
func _climb(z: float) -> void:
	b._next_guest = 0.0; _at(0.0, 1.3, Vector3(0, 1.5, -5)); await _run(5.5); var left := 240
	while f.pos.y > z and left > 0: left -= 1; _intent.move = Vector2(0, -1); await get_tree().process_frame
	_still()
func s_climb_a() -> void: await _climb(1.25)
func s_climb_b() -> void: await _climb(-0.15)
func s_climb_c() -> void: await _climb(-1.0)
func s_loot_far() -> void: _at(0.5, -4.4, Vector3(7.6, 0.6, -3.6)); await _run(0.6); _still()
func s_loot_near() -> void: _at(-1.4, -13.0, Vector3(-1.4, 0.4, -14.6)); await _run(0.6); _still()
func s_loot_dark() -> void: _dark(); _at(-3.0, -4.6, Vector3(7.6, 0.6, -3.6)); await _run(0.8); _still()
func s_loot_dusk() -> void: _at(5.4, -4.2, Vector3(7.6, 0.5, -3.6)); await _run(0.6); _still()
