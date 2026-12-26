extends "res://tests/bot.gd"
## Preferences: saving, bad files, and their effect.
func run() -> void:
	Settings.reset(); Settings.put("sensitivity", 0.9); Settings.put("master", 0.0); Settings.put("quality", 0); await frames(3); Settings.values.clear(); Settings.load_file(); ok(is_equal_approx(Settings.values.sensitivity, 0.9) and Settings.values.quality == 0, "saved and loaded"); ok(AudioServer.is_bus_mute(0), "zero volume mutes")
	Settings.put("fov", 500.0); ok(Settings.values.fov == 95.0, "clamped"); Settings.put("quality", 99); ok(Settings.values.quality == 2, "quality clamped"); Settings.put("fov", "wide"); ok(Settings.values.fov == 72.0, "wrong type falls back")
	var f := FileAccess.open(Settings.path(), FileAccess.WRITE); f.store_string("[settings]\nfov=\"abc\"\nmaster=nan\nquality=-4\n%%%garbage"); f.close(); Settings.load_file(); ok(Settings.values.fov == 72.0 and Settings.values.master >= 0.0 and Settings.values.quality >= 0, "damaged settings survive")
	Settings.reset(); ok(not AudioServer.is_bus_mute(0), "reset restores sound")
	f = FileAccess.open(Profile.path(), FileAccess.WRITE); f.store_string("{broken"); f.close(); Profile.load_file(); ok(Profile.data.best.is_empty(), "damaged profile starts fresh")
	var r := RunState.begin("story", 5); r.clock = 9.0; r.add("served", {i = 0, who = "berto", q = 0.5}); ok(Profile.submit(r.record("x")).new_best, "record accepted"); var bad := r.record("x"); bad.score = 999999; ok(not Profile.submit(bad).new_best, "forged record refused"); Profile.data.best.story.score = 5; Profile.save_file(); Profile.load_file(); ok(Profile.best_score("story") == 0, "edited save dropped")
	await start(1); Input.mouse_mode = Input.MOUSE_MODE_CAPTURED; var yaw := night.player._yaw; night.player._yaw = 0.0; Settings.put("invert_y", true); Settings.put("fov", 90.0); ok(night.player.camera.fov == 90.0, "fov applies live")
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var e := InputEventMouseMotion.new(); e.relative = Vector2(100, 50); e.screen_relative = Vector2(100, 50); night.player._unhandled_input(e); ok(night.player._yaw < 0.0 and night.player._pitch > 0.0, "mouse look, inverted")
	Settings.reset(); Settings.save_file()
