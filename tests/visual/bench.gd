extends Node
## Frame times for the busiest scene on real hardware. Vsync off. Args: --quality=0..2
var night: Night
func _ready() -> void: go.call_deferred()
func go() -> void:
	var q := 1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="): q = int(a.trim_prefix("--quality="))
	Settings.values.vsync = false; Settings.values.quality = q; Settings.apply()
	var t0 := Time.get_ticks_msec()
	var r := RunState.begin("story", 3); r.night = 2; night = Night.new(r); add_child(night); night.window.timer = 1e9
	var built := Time.get_ticks_msec() - t0
	night.power.model.running = true; night.power.model.fuel = 50.0; night.power.model.light_on = true; night.power.model.battery = 50.0; night.power._breaks_at = -1; night.hud._card_t = 0
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	await get_tree().create_timer(1.2).timeout
	var times: Array[float] = []; var spawn: Array[float] = []; var gpu := 0.0; var cpu := 0.0; var n := 0
	for person: String in ["berto", "nena"]:
		var v := Visit.new(); v.person = person; v.order.assign(["kape"]); v.tell = "hands" if person == "nena" else ""
		night.window._clear(); night.window._call(v)
		var t := 0.0; var last := Time.get_ticks_usec()
		while t < 2.6:
			night.player._yaw = sin(t * 2.4) * 1.2
			await get_tree().process_frame
			var now := Time.get_ticks_usec(); var ms := (now - last) / 1000.0; last = now; t += ms / 1000.0
			(spawn if t < 0.35 else times).append(ms)
			if ms > 40.0: print("INFO stall %s t=%.2f %.0f ms, phase %s third %s money %s" % [person, t, ms, night.window.phase, night.window.visitor.third != null if night.window.visitor else "-", night.window.visitor.hands if night.window.visitor else "-"])
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()); cpu += RenderingServer.viewport_get_measured_render_time_cpu(get_viewport().get_viewport_rid()); n += 1
	var sum := 0.0
	for x in times: sum += x
	times.sort(); spawn.sort()
	print("INFO q%d %s | fps %.0f avg %.1f p95 %.1f p99 %.1f max %.1f ms | worst at spawn %.1f | gpu %.1f cpu %.1f | draws %d prims %dk | build %d ms" % [q, get_window().size, times.size() * 1000.0 / sum, sum / times.size(), times[int(times.size() * 0.95)], times[int(times.size() * 0.99)], times.back(), spawn.back(), gpu / n, cpu / n, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, built])
	night.free(); get_tree().quit()
