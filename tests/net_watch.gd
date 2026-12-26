extends Node
## The watch shared by two real game processes on this computer. This one hosts and starts the other.
## --mode: watch (one battle together), rough (the same on a bad line, with a drop-out), race (a village each).
var bad := 0; var checks := 0; var main: Node; var mode := "watch"; var port := 48120; var visitor := false
const FILE := "user://netw_%s.json"
func ok(v: bool, what: String) -> void:
	checks += 1
	if not v: bad += 1; print("FAILED: ", what)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="): mode = a.trim_prefix("--mode=")
		if a == "--visitor": visitor = true
	port += ["watch", "rough", "race"].find(mode); go.call_deferred()
func until(c: Callable, seconds: float) -> bool:
	var end := Time.get_ticks_msec() + int(seconds * 1000.0)
	while Time.get_ticks_msec() < end:
		if c.call(): return true
		await get_tree().process_frame
	return false
func press(action: String) -> bool:
	for b in main.screens._page.find_children("*", "Button", true, false):
		if b.get_meta("action", "") == action and not b.disabled: b.pressed.emit(); return true
	return false
func says(text: String) -> bool:
	return main.screens._page != null and main.screens._page.find_children("*", "Label", true, false).any(func(l: Label) -> bool: return text in l.text)
func night() -> WatchNight: return main.watch.night
func play(id: int, seed_: int) -> void:
	var bot := WatchBot.new(id, "average", seed_); night().eye.auto = func(b: Battle) -> Intent: return bot.think(b)
func go() -> void:
	main = load("res://main.tscn").instantiate(); add_child(main); main.lan.bind = "127.0.0.1"; main.lan.port = port
	if visitor: await visit()
	else: await host()
	Engine.time_scale = 1.0; main.free(); Field.drop(); await get_tree().process_frame; get_tree().quit(1 if bad else 0)
func report() -> Dictionary:
	var g: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE % mode)) if FileAccess.file_exists(FILE % mode) else null
	return g if g is Dictionary else {}

func host() -> void:
	DirAccess.remove_absolute(FILE % mode); var kind := "race" if mode == "race" else "watch"
	main.screens.title(); main.watch.book.level = "madali"; main.watch.chosen("watch", null); ok(press("lan"), "the watch offers a local network"); ok(main.lan.watching and says(Lang.say("LAN_JOIN")), "which opens its own menu")
	main.lan.open(kind, false); main.lan.host._beacon = null; ok(main.lan.host != null and says(Lang.say("LAN_NOBODY")) and not press("lan_start"), "hosting waits for somebody")
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--max-fps", "120", "--path", ProjectSettings.globalize_path("res://"), "--log-file", OS.get_user_data_dir().path_join("netw_%s.log" % mode), "--script", "tests/harness.gd", "--", "--run=net_watch", "--visitor", "--mode=" + mode, "--profile=visitorw_" + mode])
	ok(await until(func() -> bool: return main.lan.host.here(), 20.0), "the guest joins"); ok(says("Bisita"), "and is named in the lobby")
	ok(not press("lan_night"), "a night nobody has opened is not offered")
	if mode == "rough": main.watch.book.won = ["una"]; main.lan._lobby(); ok(press("lan_night") and main.lan.which == 1, "the host chooses the second night, once it is open")
	press("lan_level"); ok(main.lan.level == "tanod", "the host chooses the level"); Engine.time_scale = 3.0; ok(press("lan_start"), "and starts"); await get_tree().process_frame
	var n := night(); ok(n != null and n.partner == "Bisita" and n.link != null, "a shared night"); if not n: OS.kill(pid); return
	play(1, 3); var b := n.battle; var link := n.link; var seed_ := b.rng.seed; var away := false; var back := false; var fell := 0.0; var walked := 0.0; var was := Vector2.ZERO; var forced := false; var held := 0; var frames := 0
	main._pause(); ok(not get_tree().paused and not says(Lang.say("RESTART_NIGHT")), "a shared night cannot be stopped or restarted alone"); main._resume()
	while is_instance_valid(n) and not n.ending and n.battle.t < 170.0:
		await get_tree().process_frame; frames += 1
		if mode == "race": b.lamp = maxf(b.lamp, 40.0)       # A bot on a random night may lose first; here the guest must.
		if link is WatchPeer:
			held += int(link.stalled > 0.0); away = away or link.alone; back = back or away and not link.alone
			if b.fighters.has(2): walked += minf(1.0, was.distance_to(b.fighters[2].pos)); was = b.fighters[2].pos
			if not forced and b.t > 60.0 and mode == "watch": forced = true; b.lamp -= 7.0; fell = b.lamp       # The guest's battle now differs.
	ok(b.t >= 170.0 or b.over != "", "the night goes on: %.0f" % b.t)
	if link is WatchPeer:
		ok(walked > 60.0, "the guest walks about in the host's night: %.0f m" % walked)
		if mode == "watch": ok(link.resyncs > 0 and link.resyncs < 8, "a difference is noticed and mended: %d" % link.resyncs)
		if mode == "rough": ok(away and back, "the guest dropped out and came back")
		ok(n.cast._mates.size() == 1, "the partner is there to see"); b.dim(500.0, null)
	else:
		ok(link.rival.lamp > 0.0 and link.rival.t > 100.0, "news of the other village: %s" % link.rival); ok(n.hud._other.text.begins_with("Bisita"), "and it is on screen")
		await until(func() -> bool:
			if b.over == "": b.lamp = maxf(b.lamp, 40.0)
			return b.over != "", 30.0)
	var over := await until(func() -> bool: return b.over != "", 12.0); ok(over, "it ends"); var score := 0; if is_instance_valid(n) and n.battle: score = int(n.battle.result().score)
	var how := b.over; ok(await until(func() -> bool: return night() == null and main.screens.open(), 20.0), "the host reads the account"); ok(says(Lang.say("LAN_NO_RECORD")) and main.watch.book.top(0, "tanod").is_empty(), "which is no record")
	if mode == "race": ok(how == "ahead" and says(Lang.say("RACE_WON")) and says("Bisita"), "whoever keeps the lamp wins the race: " + how)
	ok(await until(func() -> bool: return FileAccess.file_exists(FILE % mode), 15.0), "the guest reads it too"); await get_tree().create_timer(0.5).timeout; var g := report()
	if g.is_empty(): ok(false, "guest report"); OS.kill(pid); return
	ok(int(g.seed) == seed_ if mode != "race" else g.level == "tanod", "the same night for both"); ok(int(g.which) == (1 if mode == "rough" else 0) and b.night == int(g.which), "and the one that was chosen"); ok(g.waits and not g.again, "the guest cannot choose what comes next")
	if mode == "race": ok(g.over == "dark" and g.lost, "and the other one has lost: %s" % g.over)
	else: ok(g.over == how and int(g.score) == score, "both agree on the end: %s %s, %s %d" % [g.over, g.score, how, score])
	# Once more, and this time somebody walks out.
	await until(func() -> bool: return not main.screens.holding(), 3.0); ok(press("lan_again"), "again"); await get_tree().process_frame; ok(night() != null and night().battle.t < 1.0 and night().battle != b, "a new night: %s %s" % [night(), night().battle.t if night() else -1.0]); play(1, 9); n = night(); link = n.link
	var gone := await until(func() -> bool: return is_instance_valid(n) and (link is WatchPeer and link.alone or link is WatchRace and not link.here), 25.0); ok(gone, "the guest leaves the second night")
	if mode == "race": ok(await until(func() -> bool: return night() == null, 30.0) and says(Lang.say("RACE_WON")), "and forfeits")
	else: var t := n.battle.t; await until(func() -> bool: return n.battle.t > t + 5.0, 10.0); ok(n.battle.t > t + 5.0 and n.battle.fighters.size() == 1, "the host watches on alone")
	print("INFO %s: %s, waited in %d of %d frames, resyncs %s, guest %.1f KB/s down, %.1f KB/s up at 3x speed" % [mode, how, held, frames, link.get("resyncs"), g.down, g.up])
	main.to_title(); ok(night() == null and main.lan.host == null, "and back to the title"); OS.kill(pid)
	print("%s net_watch: %d checks, %d failed" % ["PASS" if bad == 0 else "FAIL", checks, bad])

func visit() -> void:
	Profile.town.who = "Bisita"; main.lan.chosen("lan", "watch"); if main.lan.guest._ear: main.lan.guest._ear.close(); main.lan.guest._ear = null
	if mode == "rough": main.lan.guest.rough = {delay = 0.012, jitter = 0.006, loss = 0.08}
	main.lan.chosen("lan_join", ["127.0.0.1", port])
	if not await until(func() -> bool: return night() != null, 25.0): print("NO NIGHT ", main.lan.guest.state, " ", main.lan.guest.why, " ", main.lan.mode); return
	Engine.time_scale = 3.0; var n := night(); play(2 if mode != "race" else 1, 5); var b := n.battle; var out := {seed = b.rng.seed, which = b.night, level = b.level, over = "", score = -1}
	var wire: Wire = main.lan.guest.wire; var t0 := Time.get_ticks_msec(); var dropped := false
	while is_instance_valid(n) and not n.ending:
		await get_tree().process_frame
		if mode == "rough" and not dropped and is_instance_valid(n) and n.battle.t > 40.0: dropped = true; main.lan.guest.host.peer_disconnect_now(); main.lan.guest.state = NetGuest.State.LOST; main.lan.guest._since = 0.0; main.lan.guest._retry = 1.0
		if mode == "race" and is_instance_valid(n) and n.battle.t > 180.0 and n.battle.over == "": n.battle.dim(500.0, null)
	var real := (Time.get_ticks_msec() - t0) / 1000.0
	if is_instance_valid(n) and n.battle: out.over = n.battle.over; out.score = n.battle.result().score
	out.down = wire.received / 1024.0 / real; out.up = wire.sent / 1024.0 / real
	await until(func() -> bool: return night() == null and main.screens.open(), 15.0)
	out.waits = says(Lang.say("LAN_HOST_NEXT")); out.again = press("lan_again"); out.lost = says(Lang.say("RACE_LOST"))
	var part := FILE % mode + ".part"; var f := FileAccess.open(part, FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); DirAccess.rename_absolute(part, FILE % mode)
	if not await until(func() -> bool: return night() != null, 25.0): print("NO NIGHT ", main.lan.guest.state, " ", main.lan.guest.why, " ", main.lan.mode); return
	play(2 if mode != "race" else 1, 6); await until(func() -> bool: return night().battle.t > 8.0, 15.0); main.to_title(); await until(func() -> bool: return false, 1.0)
