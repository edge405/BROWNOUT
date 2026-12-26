extends Node
## Renders the barangay from the player's height. --shots=a,b picks scenes. Files: build/shot_town_<name>.png

const SPOTS := {
	counter = [0.0, 1.4, 0.0, -0.05], lane = [0.0, -4.6, 1.3, 0.0], lane_e = [3.0, -4.6, -1.3, 0.0], court = [-1.0, -21.6, 0.2, 0.0], chapel_out = [18.0, -20.5, 0.0, 0.05], chapel = [18.0, -24.2, 0.0, 0.0],
	hall = [-3.5, -9.7, 0.3, -0.05], mansion_out = [13.0, 9.6, 3.14, 0.05], mansion = [13.0, 15.0, 3.6, -0.05], balete = [-14.5, -21.5, 0.8, 0.12], well = [-1.6, 16.5, -2.4, -0.12], grove = [-10.0, 13.0, 1.9, 0.0],
	yard = [1.9, 5.7, 3.6, -0.05], alley = [6.0, 6.5, 0.1, 0.0], fuse = [-26.0, -4.6, 1.5, 0.05], eskinita = [-15.7, 5.6, 0.0, 0.0], back = [1.2, 2.6, 3.3, -0.02], east = [20.0, 9.0, -1.9, 0.0],
	f_berto = [-11.0, -5.6, 3.14, 0.03], f_nena = [11.0, -5.6, 3.14, 0.03], f_dado = [-21.2, -5.6, 3.14, 0.03], f_ising = [21.2, -5.6, 3.14, 0.03], f_tess = [-14.0, -3.0, 0.0, 0.03], f_joy = [7.0, -3.0, 0.0, 0.03], f_boyet = [17.0, -3.0, 0.0, 0.03], f_kap = [27.5, 9.0, 3.14, 0.05],
	jeep = [20.8, -5.6, -2.05, -0.03], trike = [8.6, -4.6, 0.65, -0.12], side_w = [-6.0, -0.6, 2.4, 0.0], drain = [9.5, -6.6, 1.2, -0.45], shops = [-22.0, -4.5, 0.5, 0.05], shop_e = [24.5, -4.5, -0.4, 0.05],
	far_w = [-13.0, -4.8, 1.45, 0.0], far_e = [12.0, -4.6, -1.7, 0.0], store_out = [2.5, -6.6, 2.75, 0.02], south = [-13.0, 9.0, 2.6, 0.0],
}
var tag := "x"
var sky := ""
var night: TownNight
var sim: TownSim

func _ready() -> void:
	var want: PackedStringArray = []
	var dark := false
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--shots="):
			want = a.trim_prefix("--shots=").split(",")
		elif a.begins_with("--tag="):
			tag = a.trim_prefix("--tag=")
		elif a.begins_with("--sky="):
			sky = a.trim_prefix("--sky=")
		elif a == "--dark":
			dark = true
	if want.is_empty():
		want = PackedStringArray(SPOTS.keys())
	Settings.values.quality = 1
	Settings.apply()
	var run := TownRun.begin("town", 7)
	run.night = 5
	run.upgrades = ["cctv"]
	var c := TownNights.for_run(run)
	if sky != "": c.weather = sky
	var s := LocalSession.new(run)
	sim = s.sim

	night = TownNight.new(s, run, c)
	add_child(night)
	night.eye.auto = func(_s: Dictionary) -> Cmd:
		var cmd := Cmd.new()
		cmd.yaw = night.eye._yaw
		cmd.pitch = night.eye._pitch
		return cmd
	sim.grid = not dark
	sim.grid_left = 999.0
	night.hud._card_t = 0.0
	sim.keepers[1].safe = 9999.0
	for i in 40:
		await get_tree().process_frame
	for id in want:
		if not SPOTS.has(id):
			await call("s_" + id)
			await snap(id)
			continue
		var p: Array = SPOTS[id]
		var k: Keeper = sim.keepers[1]
		k.pos = Vector2(p[0], p[1])
		k.jump += 1
		night.eye._yaw = p[2]
		night.eye._pitch = p[3]
		k.light = dark
		k.battery = 1.0
		for i in 30:
			await get_tree().process_frame
		await snap(id)
	print("PASS town_shots")
	get_tree().quit()

func snap(id: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://build/town_%s/%s.png" % [tag, id])

func at(x: float, z: float, to: Vector3, lamp := true, frames := 40) -> void:
	var k: Keeper = sim.keepers[1]
	k.hide = -1
	k.watching = -1
	k.pos = Vector2(x, z)
	k.jump += 1
	k.battery = 1.0
	k.light = lamp
	var d := to - Vector3(x, 1.56, z)
	night.eye._yaw = atan2(-d.x, -d.z)
	night.eye._pitch = atan2(d.y, Vector2(d.x, d.z).length())
	await frames_pass(frames)

func frames_pass(n: int) -> void:
	for i in n:
		await get_tree().process_frame

var _all: Array = []
func being(kind: String) -> Being:
	if _all.is_empty():
		_all = sim.beings.duplicate()
	for b: Being in _all:
		if b.kind == kind:
			return b
	return null

## Holds a creature still in one state for its portrait.
func pose(kind: String, x: float, z: float, state: String, h := 0.0, moving := 0.0) -> Being:
	var b := being(kind)
	sim.beings.assign([PoseBeing.of(b, Vector2(x, z), state, h, moving)])
	return b

func call_guest(person: String, tell := "", style := "wrong", order: Array = ["kape"]) -> void:
	var v := Visit.new()
	v.person = person
	v.tell = tell
	v.style = style
	v.order.assign(order)
	v.patience = 40.0
	sim.counter._quiet(99.0)
	for f in sim.folk:
		if f.state == "window":
			f.state = "gone"
	var g := sim.counter.seat(v)
	g.pos = Vector2(0.0, -1.4)

func s_guest() -> void:
	call_guest("berto")
	await at(0, 1.5, Vector3(0, 1.3, -0.5), false, 130)
func s_third() -> void:
	sim.grid = false
	call_guest("nena", "hands")
	await at(0, 1.3, Vector3(0, 1.2, -0.5), true, 130)
func s_walkers() -> void:
	for i in 4:
		var f := sim.folk[i]
		f.pos = Vector2(-3.0 - i * 1.6, -5.4 + i * 0.7)
		f.state = "staying"
		f.timer = 99.0
	await at(1.5, -4.4, Vector3(-6, 1.2, -4.4), false)
func s_kapre() -> void:
	var b := being("kapre") as KapreBeing
	sim.beings.assign([b])
	b.tree = 0
	b._sit()
	sim.keepers[1].polite = 99.0
	await at(-18.6, -19.8, Vector3(-19.8, 3.6, -25.0), false, 120)
func s_kapre_lit() -> void:
	await at(-19.0, -21.2, Vector3(-19.8, 4.0, -25.0), true, 60)
func s_white() -> void:
	sim.grid = false
	pose("white", -1.0, -25.5, "drift")
	await at(-1.0, -23.0, Vector3(-1.0, 1.3, -25.5), false, 90)
func s_dog() -> void:
	sim.grid = false
	pose("aswang", -6.0, -4.6, "chase", 0.0, 5.0)
	await at(-1.2, -4.6, Vector3(-6, 0.7, -4.6), true, 60)
func s_stalk() -> void:
	pose("aswang", -6.4, -4.6, "stalk", 0.0, 0.0)
	await at(0.6, -4.6, Vector3(-6, 1.2, -4.6), false, 70)
func s_bolt() -> void:
	night.scape.storm.strike = Vector2(-0.8, -0.6)
	await at(0.0, -4.6, Vector3(-8, 3.4, -10), false, 20)
	night.scape.lightning(1.0)
	night.scape.storm.strike = Vector2(-0.8, -0.6)
	await frames_pass(3)
func s_watcher() -> void:
	var kept := sim.beings.duplicate()
	sim.beings.clear()
	await at(0.0, -4.6, Vector3(-6, 1.3, -6.0), false, 20)
	night.haunts._place(Vector2(0.0, -4.6), night.eye)
	night.haunts._left = 99.0
	var w := night.haunts._watcher.position
	await at(0.0, -4.6, Vector3(w.x, 1.3, w.z), false, 60)
	sim.beings.assign(kept)
func s_tikbalang() -> void:
	sim.grid = false
	pose("tikbalang", -2.6, 11.5, "lead")
	await at(-6.2, 11.0, Vector3(-2.6, 1.7, 11.5), true, 60)
func s_manananggal() -> void:
	pose("manananggal", -4.0, -5.0, "circle", 3.4, 5.0)
	await at(0.6, -4.8, Vector3(-4, 3.6, -5.0), true, 60)
func s_half() -> void:
	sim.grid = false
	var m := being("manananggal") as ManananggalBeing
	sim.beings.assign([m])
	m.gone = false
	m.legs = 0
	m.state = "rest"
	m.timer = 99.0
	await at(-25.4, 15.0, Vector3(-27.5, 0.9, 16.0), true, 60)
func s_tiktik() -> void:
	pose("tiktik", -3.0, -5.0, "over", 4.2)
	await at(-0.5, -4.4, Vector3(-3, 4.2, -5.0), true, 60)
func s_hide() -> void:
	await at(-6.0, -13.0, Vector3(-3, 1.2, -10), false, 5)
	sim.keepers[1].hide = 5
	sim.keepers[1].pos = TownMap.HIDES[5].at
	sim.keepers[1].jump += 1
	await frames_pass(40)
func s_cctv() -> void:
	var f := sim.folk[1]
	f.pos = Vector2(-8.0, -4.4)
	f.state = "staying"
	f.timer = 99.0
	await at(-1.6, 1.0, Vector3(-2.5, 1.3, 0.4), false, 5)
	sim.keepers[1].watching = 0
	await frames_pass(40)
func s_monitor() -> void:
	await at(-1.5, 1.4, Vector3(-2.55, 1.32, 0.42), false)
func s_pegs() -> void:
	sim.keepers[1].bag = [["pagi", 3], ["asin", 1], ["tabla", 1]]
	await at(1.6, 3.7, Vector3(2.62, 1.3, 4.9), false)
func s_map() -> void:
	sim.delivery = {who = "tess", home = 4, item = "kape", left = 60.0}
	await at(1.5, -4.4, Vector3(-6, 1.2, -4.4), false)
	Input.action_press("notes")
	await frames_pass(4)

class PoseBeing extends Being:
	var row: Array
	static func of(b: Being, p: Vector2, s: String, height: float, speed: float) -> PoseBeing:
		var o := PoseBeing.new()
		o.kind = b.kind
		o.pos = p
		o.state = s
		o.h = height
		o.moving = speed
		return o
	func tick(sim: TownSim, _dt: float) -> void:
		var k: Keeper = sim.keepers[1]
		face(k.pos, 0.2)
	func view(_s: TownSim, _k: Keeper) -> Array:
		return [kind, pos.x, pos.y, h, yaw, state, moving] + ([1.0, 0.0, 1] if kind == "white" else [0.0, 0])

func s_prusisyon() -> void:
	await omen("prusisyon", Vector2(4.0, Omen.LANE))
	await at(0.0, 1.0, Vector3(-1.0, 1.2, -4.6), false, 30)
func s_prusisyon_near() -> void:
	await omen("prusisyon", Vector2(3.0, Omen.LANE))
	await at(-1.2, -1.7, Vector3(-3.6, 1.2, -4.6), false, 30)
func s_prusisyon_stare() -> void:
	await omen("prusisyon", Vector2(3.0, Omen.LANE))
	await at(-1.2, -1.7, Vector3(-3.0, 1.2, -4.6), true, 75)
func s_santelmo() -> void:
	await omen("santelmo", Vector2(-1, -25))
	await at(2.5, -20.5, Vector3(-1, 1.2, -25), false, 50)
func omen(kind: String, where: Vector2) -> void:
	sim.omen = Omen.new(); sim.config.omen = kind; sim.omen.setup(sim); sim.omen.side = 1.0; sim.omen.state = "here"; sim.omen.pos = where; sim.omen.left = 60.0; sim.omen.goal = where + Vector2(12, 0); sim.omen._walker.pos = where

## Everything the HUD can say at once, then the held map.
func s_hud() -> void:
	call_guest("berto", "", "wrong", ["kape", "suka"])
	var k: Keeper = sim.keepers[1]
	k.bag.assign([["kape", 1], ["pagi", 3], ["tabako", 1]])
	await at(0, 1.4, Vector3(0, 1.0, -0.2), true, 130)
	k.battery = 0.55
	night.hud.speak("Mang Berto", "Magandang gabi. Pabili nga ng kape at suka.", "Good evening. Coffee and vinegar, please.", 60.0)
	night.hud.text_message("Lola Lina", "Apo, magsara ka nang maaga. May umiikot daw sa inyo.", "Close early, child. They say something is going around.")
	night.hud.hint("Hawakan ang Q para isara ang bintana.", "Hold Q to shut the window.")
	night.hud.points(320, "SALAMAT")
	await frames_pass(30)
func s_mapa() -> void:
	Input.action_press("notes")
	await frames_pass(20)
func s_boyet() -> void:
	sim.grid = false
	call_guest("boyet")
	await at(0, 1.3, Vector3(0, 1.25, -0.8), true, 130)
	night.hud._t.hint = 0.0
