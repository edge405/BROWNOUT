extends Node
## A shared night between two real game processes on this computer. This one hosts and starts the other.
## --mode: coop, versus (the guest is the aswang), hunter (the host is), rough (co-op on a bad line, with a drop-out).
var bad := 0; var checks := 0; var main: Node; var mode := "coop"; var port := 48100; var visitor := false; var fps := 0.0
const FILE := "user://net_%s.json"
func ok(v: bool, what: String) -> void:
	checks += 1
	if not v: bad += 1; print("FAILED: ", what)
func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mode="): mode = a.trim_prefix("--mode=")
		if a == "--visitor": visitor = true
	port += ["coop", "versus", "hunter", "rough"].find(mode); go.call_deferred()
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
func go() -> void:
	main = load("res://main.tscn").instantiate(); add_child(main); main.lan.bind = "127.0.0.1"; main.lan.port = port
	if visitor: await visit()
	else: await host()
	Engine.time_scale = 1.0; main.free(); await get_tree().process_frame; get_tree().quit(1 if bad else 0)

func host() -> void:
	DirAccess.remove_absolute(FILE % mode)
	main.lan.open("versus" if mode in ["versus", "hunter"] else "coop", mode == "hunter")
	if mode != "coop": main.lan.host._beacon = null
	ok(main.lan.host != null, "the host opens"); ok(not press("lan_start"), "nobody to start with yet")
	var pid := OS.create_process(OS.get_executable_path(), ["--headless", "--max-fps", "120", "--path", ProjectSettings.globalize_path("res://"), "--log-file", OS.get_user_data_dir().path_join("net_%s.log" % mode), "--script", "tests/harness.gd", "--", "--run=net_play", "--visitor", "--mode=" + mode, "--profile=visitor_" + mode])
	ok(await until(func() -> bool: return main.lan.host.here(), 20.0), "the guest joins"); ok(main.lan.host.guest_name == "Bisita", "and gives a name")
	Engine.time_scale = 4.0; main.lan.start(77); await get_tree().process_frame
	var s: HostSession = main.lan.night.session; s.sim.config.length = 80.0; if mode == "coop": s.sim.config.omen = "prusisyon"; s.sim.omen = Omen.new(); s.sim.omen.setup(s.sim); s.sim.omen.at = 15.0
	var hunter := NetBot.new(); var bot := TownBot.new(1, "average", 4)
	main.lan.night.eye.auto = func(_x: Dictionary) -> Cmd: return hunter.think(s.now, s.own) if mode == "hunter" else Cmd.unpack(bot.think(s.sim))
	var there := {}; var frames := 0; var showed := {}; var tick := -1; var away := 0.0; var t0 := Time.get_ticks_msec()
	while main.lan.night and s.sim.ending == "" and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame; frames += 1; away = maxf(away, s.guest_away)
		if s.sim.ticks != tick:   # What the guest is allowed to see on this tick.
			var v := Snapshot.make(s.sim, 2); tick = s.sim.ticks; showed[tick] = not v.players.is_empty() or not v.beings.is_empty()
		if s.guest_away > 0.0: there.clear()   # Numbers start again after a drop-out.
		var p: Vector2 = s.sim.keepers[2].pos if s.sim.keepers.has(2) else s.sim.hunter.pos
		if not there.has(s._spent): there[s._spent] = p
	var took := (Time.get_ticks_msec() - t0) / 1000.0
	ok(s.sim.ending != "", "the night ends: clock %.1f of %.0f after %.0f s and %d frames, guest away %.1f, paused %s, focus %s" % [s.sim.t, s.sim.config.length, took, frames, s.guest_away, get_tree().paused, main.lan.night != null]); var mine := s.result()
	ok(await until(func() -> bool: return main.lan.night == null and main.screens.open(), 15.0), "the host sees the result")
	ok(await until(func() -> bool: return FileAccess.file_exists(FILE % mode), 15.0), "the guest finishes"); await get_tree().create_timer(0.4).timeout
	var g: Variant = JSON.parse_string(FileAccess.get_file_as_string(FILE % mode)) if FileAccess.file_exists(FILE % mode) else null
	if not g is Dictionary: ok(false, "guest report"); OS.kill(pid); return
	ok(g.ending == mine.ending and int(g.score) == s.sim.run.score() and int(g.candles) == s.sim.run.candles, "both agree on how it ended: %s %s" % [g.ending, mine.ending])
	ok(int(g.seed) == 0, "the guest never learns the seed"); ok(g.snaps > 200, "snapshots arrive: %d" % g.snaps)
	# The place the guest predicted for each command against the place the host gave it.
	var off: Array = []
	for k: String in g.path:
		if there.has(int(k)): off.append((there[int(k)] as Vector2).distance_to(Vector2(g.path[k][0], g.path[k][1])))
	off.sort(); ok(off.size() > 100, "positions to compare: %d" % off.size())
	if off.size() > 100: ok(off[off.size() / 2] < 0.05, "the guest sees itself where the host does: median %.3f m" % off[off.size() / 2])
	ok(g.moved > 20.0, "the guest walked %.0f m" % g.moved)
	var same := 0; var wrong := 0
	for n: String in g.saw:
		if showed.has(int(n)): same += int(g.saw[n] == showed[int(n)]); wrong += int(g.saw[n] != showed[int(n)])
	ok(same > 300 and wrong == 0, "it sees the other side exactly when the host says it can: %d ticks agree, %d do not" % [same, wrong])
	if mode in ["coop", "rough"]: ok(s.sim.run.log.any(func(e: Dictionary) -> bool: return e.k == "evidence" and int(e.get("by", 0)) == 2), "the guest found a paper, by the host's rules")
	if mode == "coop": ok(g.omens > 100 and s.sim.omen.state == "done", "the guest saw the procession too, in %d snapshots" % g.omens)
	if mode == "rough": ok(away > 0.0 and g.dropped and g.back, "dropped out and came back after %.1f s" % away); ok(s.guest_away == 0.0, "seat taken again")
	if mode in ["versus", "hunter"]: ok(mine.stats != null and (s.sim.tally.harms > 0 or s.sim.ending == "dawn"), "the hunt matters")
	print("INFO %s: %s in %.0f s real, guest received %.1f KB/s, sent %.1f KB/s (at 4x speed), offset median %.3f p95 %.3f m, largest correction %.2f m, resyncs %d, harms %d, score %d, others seen in %d of %d snapshots" % [mode, mine.ending, took, g.down, g.up, off[off.size() / 2], off[int(off.size() * 0.95)], g.corrections, g.stalls, s.sim.tally.harms, s.sim.run.score(), g.others, g.snaps])
	# Nonsense on the wire.
	if main.lan.host:
		var h: NetHost = main.lan.host; var n := 0
		for junk: PackedByteArray in [PackedByteArray(), PackedByteArray([1]), PackedByteArray([2, 0, 0, 0, 0, 0, 0, 0, 0, 0]), PackedByteArray([99, 0, 1, 2, 3, 4, 5, 6, 7, 8]), PackedByteArray([2, 1, 9, 9, 9, 9, 9, 9])]: n += int(Wire.open(junk).is_empty())
		ok(n == 5, "nonsense is not a message"); h._from_guest(Wire.CMDS, "x"); h._from_guest(Wire.CMDS, [1, PackedByteArray([1, 2, 3])]); h._from_guest(Wire.START, {}); ok(true, "and wrong shapes do no harm")
	OS.kill(pid)
	print("%s net_play: %d checks, %d failed" % ["PASS" if bad == 0 else "FAIL", checks, bad])

func visit() -> void:
	Profile.town.who = "Bisita"
	main.lan.chosen("lan", null)
	if mode != "coop": main.lan.guest._ear.close(); main.lan.guest._ear = null   # One listener per computer; only this mode tests finding.
	if mode == "rough": main.lan.guest.rough = {delay = 0.012, jitter = 0.006, loss = 0.06}   # Times four, as the game runs at 4x.
	if mode == "coop":
		if not await until(func() -> bool: return main.lan.guest.found.has("127.0.0.1"), 8.0): bad += 1
		var f: Dictionary = main.lan.guest.found.get("127.0.0.1", {port = 0}); main.lan.chosen("lan_join", ["127.0.0.1", f.port])
	else: main.lan.chosen("lan_join", ["127.0.0.1", port])
	if not await until(func() -> bool: return main.lan.night != null, 25.0): return
	Engine.time_scale = 4.0
	var n: TownNight = main.lan.night; var s: ClientSession = n.session; var bot := NetBot.new(); var out := {path = {}, snaps = 0, moved = 0.0, others = 0, omens = 0, saw = {}, dropped = false, back = false, seed = n.run.run_seed}
	n.eye.auto = func(x: Dictionary) -> Cmd: return bot.think(x, s._pos)
	var last := -1; var was := s.own; var t0 := Time.get_ticks_msec(); var wire0 := main.lan.guest.wire as Wire; var peak := [0, 0]
	while main.lan.night and s._result.is_empty() and Time.get_ticks_msec() - t0 < 60000:
		await get_tree().process_frame
		if int(s._newest.n) != last: last = s._newest.n; out.snaps += 1; out.saw[str(last)] = not s._newest.players.is_empty() or not s._newest.beings.is_empty(); out.omens += int(not s._newest.omen.is_empty()); out.others += int(not s._newest.players.is_empty() or not s._newest.beings.is_empty())
		if not main.lan.night: break
		out.path[str(s._seq)] = [s._pos.x, s._pos.y]; out.moved += minf(1.0, was.distance_to(s.own)); was = s.own
		if mode == "rough" and not out.dropped and s._newest.t > 25.0: out.dropped = true; main.lan.guest.host.peer_disconnect_now(); main.lan.guest.state = NetGuest.State.LOST; main.lan.guest._since = 0.0; out.path.clear()
		if out.dropped and not out.back and main.lan.guest.state == NetGuest.State.NIGHT: out.back = true; out.path.clear()
		if main.lan.guest and main.lan.guest.wire: wire0 = main.lan.guest.wire
	var real := (Time.get_ticks_msec() - t0) / 1000.0
	out.merge({ending = s._result.get("ending", ""), score = s._result.get("score", -1), candles = s._result.get("candles", -1), corrections = s.corrections, stalls = s.stalls, down = wire0.received / 1024.0 / real, up = wire0.sent / 1024.0 / real})
	await until(func() -> bool: return main.lan.night == null, 10.0)
	# Renamed into place, so the host can never read half a report.
	var part := FILE % mode + ".part"; var f := FileAccess.open(part, FileAccess.WRITE); f.store_string(JSON.stringify(out)); f.close(); DirAccess.rename_absolute(part, FILE % mode)
	await until(func() -> bool: return false, 2.0)
