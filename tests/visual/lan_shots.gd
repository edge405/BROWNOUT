extends Node
## Shared nights as each side sees them, and their menus. Args as pages.gd.
var tag := "lan"; var night: TownNight; var ses: LocalSession; var hold := Cmd.new()
func _ready() -> void: go.call_deferred()
func snap(n: String) -> void:
	await get_tree().create_timer(0.8).timeout; await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build/town_" + tag); get_tree().root.get_texture().get_image().save_png("res://build/town_%s/%s.png" % [tag, n])
func open(mode: String, hunter: int, who: int) -> void:
	if night: night.free()
	var r := TownRun.begin(mode, 5); var ids: Array = [1, 2].filter(func(i: int) -> bool: return i != hunter); ses = LocalSession.new(r, ids, hunter, who); ses.sim.auto_guests_off = true
	for i: int in ses.sim.keepers: ses.sim.keepers[i].name = ["", "Ana", "Jun"][i]; ses.sim.keepers[i].look = i
	hold = Cmd.new(); night = TownNight.new(ses, r, ses.sim.config, hunter == who); night.eye.auto = func(_s: Dictionary) -> Cmd: return hold
	add_child(night); night.hud._card_t = 0.0; night._texts = []
func look(from: Vector3, to: Vector3) -> void:
	var d := (to - from).normalized(); hold.yaw = atan2(-d.x, -d.z); hold.pitch = asin(d.y)
func go() -> void:
	var want: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="): tag = a.trim_prefix("--tag=")
		if a.begins_with("--shots="): want = Array(a.trim_prefix("--shots=").split(","))
	for n: String in want: await call("s_" + n); await snap(n)
	get_tree().quit()
func s_mate() -> void:
	open("coop", 0, 1); var k: Keeper = ses.sim.keepers[1]; var m: Keeper = ses.sim.keepers[2]; k.pos = Vector2(-1, -4.5); m.pos = Vector2(1.6, -6.0); m.light = true; m.yaw = 1.2; k.jump += 1; look(Vector3(-1, 1.56, -4.5), Vector3(1.6, 1.2, -6.0)); hold.buttons = Cmd.LIGHT; await get_tree().create_timer(0.1).timeout; hold.buttons = 0
func s_fallen() -> void:
	open("coop", 0, 1); var k: Keeper = ses.sim.keepers[1]; var m: Keeper = ses.sim.keepers[2]; k.pos = Vector2(-1, -4.5); m.pos = Vector2(0.6, -5.6); m.down = 9.0; k.jump += 1; look(Vector3(-1, 1.56, -4.5), Vector3(0.6, 0.4, -5.6)); hold.buttons = Cmd.LIGHT; await get_tree().create_timer(0.1).timeout; hold.buttons = 0
func hunt(form: String, at: Vector2, keeper: Vector2) -> void:
	open("versus", 2, 2); var h := ses.sim.hunter; h.pos = at; h.jump += 1; h.lakas = 100.0; var k: Keeper = ses.sim.keepers[1]; k.pos = keeper; k.light = true; k.yaw = 1.0; look(Vector3(at.x, 1.4, at.y), Vector3(keeper.x, 1.0, keeper.y))
	if form != "anino": hold.slot = AswangPlayer.FORMS.find(form); hold.buttons = Cmd.FORM; await get_tree().create_timer(0.05).timeout; hold.buttons = 0
func s_shadow() -> void: await hunt("anino", Vector2(-7, -8), Vector2(-1, -5))
func s_hound() -> void: await hunt("aso", Vector2(-4.5, -6.5), Vector2(-1, -5))
func s_face() -> void: await hunt("tao", Vector2(0.2, -2.0), Vector2(0, 1.2)); hold.buttons = 0
func s_rules() -> void: await hunt("anino", Vector2(-7, -8), Vector2(-1, -5)); Input.action_press("notes")
func s_seen() -> void:
	Input.action_release("notes"); open("versus", 2, 1); var h := ses.sim.hunter; h.pos = Vector2(1.5, -7.2); h.form = "aso"; var k: Keeper = ses.sim.keepers[1]; k.pos = Vector2(-1, -4.5); k.jump += 1; look(Vector3(-1, 1.56, -4.5), Vector3(1.5, 0.7, -7.2)); hold.buttons = Cmd.LIGHT; await get_tree().create_timer(0.1).timeout; hold.buttons = 0
var ui: Screens
func menus() -> void:
	if not ui: night = null; var m: Node = load("res://main.tscn").instantiate(); add_child(m); ui = m.screens
func s_menu() -> void: menus(); ui.lan.menu({"192.168.1.20": {name = "Ana", mode = "coop", proto = Wire.PROTO, port = 47985}})
func s_lobby() -> void: menus(); ui.lan.lobby("versus", true, "Apo", "Ana", false, ["192.168.1.20"], 0)
func s_waiting() -> void: menus(); ui.lan.lobby("coop", true, "Apo", "", false, ["192.168.1.20"], 0)
func s_won() -> void: menus(); ui.lan.result({ending = "dawn", earned = 180, quota = 130, score = 5400, candles = 2, length = 300.0, trails = []}, "versus", false, true, false)
