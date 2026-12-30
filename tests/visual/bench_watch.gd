extends Node
## Frame times in the watch while a bot fights. Vsync off. Args: --quality=0..2 --night=0..2 --boss
func _ready() -> void: go.call_deferred()
func go() -> void:
	var q := 1; var which := 0; var boss := "--boss" in OS.get_cmdline_user_args()
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--quality="): q = int(a.trim_prefix("--quality="))
		if a.begins_with("--night="): which = int(a.trim_prefix("--night="))
	Settings.values.vsync = false; Settings.values.quality = q; Settings.apply()
	var b := Battle.new(which, "tanod", 3); var bot := WatchBot.new(1, "expert", 4)
	while b.over == "" and (b.phase != "boss" if boss else b.t < 80.0): b.step({1: bot.think(b)}); b.events.clear()
	if not boss:   # A crowd at the store, wherever the bot got to.
		for k: String in (["aso", "aso", "tikbalang", "multo", "tiyanak", "tiyanak"] if which == 0 else (["santelmo", "santelmo", "santelmo", "multo", "aso", "tikbalang"] if which == 1 else ["sigbin", "sigbin", "sigbin", "santelmo", "aso", "tikbalang"])): b.spawn(k, b.field.near(b.fighters[1].pos + Vector2(randf_range(-5, 5), randf_range(-5, 5))), "hunt", -1)
	var t0 := Time.get_ticks_msec(); var night := WatchNight.new(b); add_child(night); var built := Time.get_ticks_msec() - t0
	night.eye.auto = func(at: Battle) -> Intent: return bot.think(at)
	var vp := get_viewport().get_viewport_rid(); RenderingServer.viewport_set_measure_render_time(vp, true)
	await get_tree().create_timer(1.0).timeout
	var all: Array[float] = []; var gpu := 0.0; var cpu := 0.0; var sum := 0.0; var draws := 0
	var last := Time.get_ticks_usec()
	while sum < 9000.0:
		await get_tree().process_frame
		var now := Time.get_ticks_usec(); var ms := (now - last) / 1000.0; last = now; all.append(ms); sum += ms
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp); cpu += RenderingServer.viewport_get_measured_render_time_cpu(vp); draws = maxi(draws, int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)))
	var spikes := all.filter(func(x: float) -> bool: return x > 33.4).size(); all.sort()
	print("INFO watch %d %s q%d %s | fps %.0f avg %.1f p95 %.1f p99 %.1f max %.1f ms, %d over 33 | gpu %.1f cpu %.1f | draws %d | build %d ms | %s" % [which + 1, "boss" if boss else "crowd", q, get_window().size, all.size() * 1000.0 / sum, sum / all.size(), all[int(all.size() * 0.95)], all[int(all.size() * 0.99)], all[-1], spikes, gpu / all.size(), cpu / all.size(), draws, built, RenderingServer.get_video_adapter_name()])
	night.free(); get_tree().quit()
