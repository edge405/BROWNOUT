extends Node
## Renders game moments. Use tests/visual/shoot.py.
var night: Night
func _ready() -> void: run.call_deferred()
func wait(s: float) -> void: await get_tree().create_timer(s).timeout
func snap(n: String) -> void:
	await RenderingServer.frame_post_draw
	get_tree().root.get_texture().get_image().save_png("res://build/shot_%s.png" % n)
func begin(n: int, mode := "story", s := 11) -> void:
	if night: night.free()
	var r := RunState.begin(mode, s); r.night = n
	night = Night.new(r); add_child(night); night.hud._card_t = 0.0; night._inbox = []; night.window.timer = 99.0
func bring(person: String, tell := "", style := "wrong", order := ["kape"]) -> void:
	var v := Visit.new(); v.person = person; v.tell = tell; v.style = style; v.order.assign(order)
	night.window._call(v); night.window.visitor.stand_now()
func look(at: Vector3, to: Vector3) -> void:
	night.player.place(at); night.player.look_toward(to)
func run() -> void:
	await get_tree().process_frame
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--"): continue
		await call("s_" + a)
	get_tree().quit()
func s_title() -> void:
	var m: Node = load("res://main.tscn").instantiate(); add_child(m); await wait(2.5); await snap("title"); m.screens.setup("daily"); await wait(0.3); await snap("setup"); m.screens.settings("title"); await wait(0.3); await snap("settings"); m.screens.records(); await wait(0.3); await snap("records"); m.free()
func s_lit() -> void:
	begin(0); bring("berto"); look(Vector3(0, 0, 1.55), Vector3(0, 1.3, -0.5)); await wait(2.5); await snap("lit")
	look(Vector3(0.2, 0, 1.2), Vector3(-3, 1.0, 3.2)); await wait(0.5); await snap("shelf"); look(Vector3(2.4, 0, 0.9), Vector3(-1.5, 1.2, 4.6)); await wait(0.5); await snap("room")
func s_home() -> void:
	begin(0); for v: Array in [["home1", Vector3(1.5, 0, 1.5), Vector3(2.2, 1.35, 0)], ["home2", Vector3(1.9, 0, 3.2), Vector3(2.85, 1.35, 5)], ["home3", Vector3(-1.5, 0, 1.7), Vector3(-2.2, 1.35, 0)], ["home4", Vector3(-1.2, 0, 2.6), Vector3(-2.9, 0.9, 5)], ["home5", Vector3(1.0, 0, 2.6), Vector3(3.0, 1.3, 2.6)], ["home6", Vector3(-1.4, 0, 1.9), Vector3(-3.1, 1.6, 1.0)]]:
		look(v[1], v[2]); await wait(0.5); await snap(v[0])
func s_dark() -> void:
	begin(1); bring("nena", "hands"); look(Vector3(0, 0, 1.55), Vector3(0, 1.3, -0.5)); await wait(2.5); await snap("dark")
	night.power.model.light_on = true; await wait(0.5); await snap("beam"); look(Vector3(-0.1, 0, 1.1), Vector3(0, 1.02, -0.1)); await wait(1.0); await snap("hands")
func s_wetdry() -> void:
	begin(1); night.power.model.light_on = true; bring("joy"); look(Vector3(0, 0, 1.35), Vector3(0, 1.3, -0.5)); await wait(3.0); await snap("wet"); night.window._clear(); bring("joy", "dry"); await wait(2.5); await snap("dry")
func s_leaf() -> void:
	begin(3); night.power.model.light_on = true; bring("tess", "leaf"); look(Vector3(0.2, 0, 1.2), Vector3(0.0, 1.3, -0.5)); await wait(1.5); await snap("bill"); look(Vector3(0.2, 0, 1.1), night.window.MONEY_AT); await wait(1.0); await snap("leaf")
func s_roof() -> void:
	begin(2); night.power.model.light_on = true; night.store.gaps[2].appear(true); look(Vector3(0.5, 0, 1.9), Store.GAPS[2]); await wait(2.0); await snap("gap")
	night.roof._event("dropped"); night.roof.brain.state = 3; night.roof.brain.timer = 10.0; look(Vector3(-0.2, 0, 1.0), Vector3(2.0, 0.5, 2.45)); await wait(1.2); await snap("dropped")
	Input.action_press("crouch"); await wait(0.4); night.player.position = Vector3(0, 0, 0.45); night.player._yaw = PI; night.player._pitch = 0.05; night.roof.brain.timer = 6.0; night.power.model.light_on = false; await wait(2.2); await snap("hide"); Input.action_release("crouch")
func s_lane() -> void:
	begin(3); night.watcher._rolled = 5; night.watcher._here = true; night.window.index = 5; night.window.timer = 1e9; night.watcher._come = 0.72; look(Vector3(0, 0, 1.4), Vector3(0.6, 1.3, -2.5)); await wait(2.4); await snap("lane")
func s_creature() -> void:
	begin(2); night.power.model.grid = true; var b := TiktikBody.new(); night.add_child(b); b.drop_at(Vector3(0.6, 0, 3.4)); b.goal = Vector3(-0.4, 0, 1.9); b.speed = 1.1; b.look_at_node = night.player.camera; look(Vector3(0.3, 0, 1.0), Vector3(0.1, 0.5, 2.6)); await wait(1.6); await snap("creature")
	look(b.global_position + Vector3(0.2, -0.9, -1.0) * Vector3(1, 0, 1), b.global_position + Vector3(0, 0.55, 0)); await wait(0.5); await snap("creature2"); b.free()
	bring("dado"); look(Vector3(0, 0, 0.9), Vector3(0, 1.38, -0.5)); await wait(2.2); await snap("close")
func s_yard() -> void:
	begin(1); night.power.model.light_on = true; look(Vector3(1.9, 0, 6.3), Vector3(2.5, 0.5, 7.6)); night.power.model.work_cord(); await wait(0.6); await snap("yard"); night.power.model.running = true; night.power.model.pull = -1.0; await wait(0.8); await snap("yard_on")
	look(Vector3(0, 0, 1.6), Vector3(0, 1.3, -0.5)); bring("kap"); await wait(2.0); await snap("genlit")
func s_dawn() -> void:
	begin(4); night.window.served = ["berto", "joy"]; night.refresh_ledger(); bring("lina"); look(Vector3(0, 0, 1.55), Vector3(0, 1.3, -0.5)); await wait(1.5); night.power.model.light_on = true; await wait(1.0); await snap("lola"); night.window._clear(); night.window.phase = 0; night.pesos_tonight = 500; night._close_up(); await wait(5.0); await snap("dawn")
	look(Vector3(1.6, 0, 1.2), Vector3(2.2, 1.6, 0)); await wait(0.4); await snap("notes")
func s_pages() -> void:
	begin(2); var sc := Screens.new(); add_child(sc); night.run.pesos = 95; night.tally.served = 6; night.tally.caught = 5; night.run.acc.score = 18450.0; await wait(0.8)
	sc.results(night.result(), night.run, false); await wait(0.3); await snap("results"); sc.boons(night.run); await wait(0.3); await snap("boons"); night.tally.last_tell = "dry"; night.failed = "taken"
	sc.game_over("taken", night.result(), night.run, {new_best = false, previous = 21000, official = false}); await wait(0.3); await snap("over"); sc.pause(); await wait(0.3); await snap("pause"); sc.clear(); night.failed = ""; night._inbox = [[0, "Lola Lina", "Isang beses lang sila bumibili sa isang gabi. Nasa listahan ang mga tapos na.", "They only come once a night. The listahan shows who is done."]]; night.lesson("Umuulan. Ang tao, basa.", "It was dry. Nobody walks here dry tonight."); night.hint("Tumapat sa butas ng bubong.", "Stand below a hole in the roof to lay salt."); night.points(320, "SALAMAT"); night.run.acc.streak = 4; bring("ising", "", "wrong", ["kape", "suka"]); look(Vector3(0, 0, 1.4), Vector3(0, 1.25, -0.4)); night.power.model.light_on = true; night.player.give("kape"); night.player.give("suka"); await wait(1.5); await snap("busy"); Input.action_press("notes"); await wait(0.3); await snap("rules"); sc.free()
