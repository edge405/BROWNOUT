extends Node
## Frame times in the barangay while a bot walks a real night. Vsync off. Args: --quality=0..2 --night=N --omen (the procession, watched from the counter)
func _ready() -> void: go.call_deferred()
func go() -> void:
	var q := 1; var n := 5
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="): q = int(a.trim_prefix("--quality="))
		if a.begins_with("--night="): n = int(a.trim_prefix("--night="))
	Settings.values.vsync = false; Settings.values.quality = q; Settings.apply()
	var t0 := Time.get_ticks_msec()
	var run := TownRun.begin("town", 5); run.night = n; run.upgrades = ["cctv", "trangka"]
	var s := LocalSession.new(run); var night := TownNight.new(s, run, s.sim.config); add_child(night)
	var built := Time.get_ticks_msec() - t0
	var bot := TownBot.new(1, "expert", 9)
	night.eye.auto = func(_s: Dictionary) -> Cmd: return Cmd.unpack(bot.think(s.sim))
	if "--omen" in OS.get_cmdline_user_args():
		night.eye.auto = Callable(); s.sim.keepers[1].pos = Vector2(0, 1.0); s.sim.omen = Omen.new(); s.sim.config.omen = "prusisyon"; s.sim.omen.setup(s.sim); s.sim.omen.side = 1.0; s.sim.omen.state = "here"; s.sim.omen.pos = Vector2(-1, Omen.LANE)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	await get_tree().create_timer(1.5).timeout
	var all: Array[float] = []; var gpu := 0.0; var cpu := 0.0; var sum := 0.0
	var slow: Array[String] = []; var heard: Array[String] = []
	var last := Time.get_ticks_usec()
	while sum < 7000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec(); var ms := (now - last) / 1000.0; last = now
		all.append(ms); sum += ms
		if ms > 24.0: slow.append("%.1fs %.0f ms (bodies %d, heard %s)" % [s.sim.t, ms, night.cast.get_child_count(), ",".join(PackedStringArray(heard))])
		heard.clear()
		for e in s.events: heard.append(e.k)
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp); cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp)
	all.sort()
	print("INFO town n%d q%d %s | fps %.0f avg %.1f p95 %.1f p99 %.1f max %.1f ms | gpu %.1f cpu %.1f | draws %d prims %dk | build %d ms" % [n, q, get_window().size, all.size() * 1000.0 / sum, sum / all.size(), all[int(all.size() * 0.95)], all[int(all.size() * 0.99)], all.back(), gpu / all.size(), cpu / all.size(), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME) / 1000, built])
	if not slow.is_empty(): print("INFO slow frames: ", slow)
	night.free(); GearMesh.release(); Puff.release(); get_tree().quit()
