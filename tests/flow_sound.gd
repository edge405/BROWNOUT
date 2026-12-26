extends Node
## What the player hears depends on where they stand, and neighbours fall silent when something hunts.

var bad := 0
var checks := 0

func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)

func wants(id: String) -> float:
	return Sfx._loops[id].want if Sfx._loops.has(id) else -60.0

func last_bus(id: String, where: Vector3) -> String:
	Sfx.hush()
	Sfx.at(id, where)
	for p: AudioStreamPlayer3D in Sfx._placed:
		if p.playing:
			return p.bus
	return ""

func _ready() -> void:
	var run := TownRun.begin("town", 7)
	run.night = 2
	var s := LocalSession.new(run)
	var night := TownNight.new(s, run, s.sim.config)
	add_child(night)
	night.set_process(false)
	await get_tree().process_frame
	ok(AudioServer.get_bus_send(AudioServer.get_bus_index("Air")) == &"Sfx", "placed sounds still obey the sound volume")
	ok(AudioServer.get_bus_send(AudioServer.get_bus_index("Muffled")) == &"Air", "muffled ones too")

	s.own = Vector2(0, 2.5)
	ok(last_bus("knock", Vector3(-9, 1, -6)) == "Muffled", "the road is muffled from inside the store")
	ok(last_bus("knock", Vector3(1, 1, 2)) == "Air", "the same room is not")
	s.own = Vector2(-6, -5)
	ok(last_bus("knock", Vector3(-9, 1, -5)) == "Air", "nor is the open road from the road")

	var n := night.neighbours
	n.update(true, 0.1, 0.0, s.own, false, 0.1)
	ok(wants("videoke") > -30.0 and wants("tv") > -30.0, "neighbours sing and watch while there is power")
	n.update(false, 0.1, 0.0, s.own, false, 0.1)
	ok(wants("videoke") <= -55.0 and wants("tv") <= -55.0, "a brownout takes both")
	n.update(true, 0.1, 0.9, s.own, false, 0.1)
	ok(wants("videoke") <= -55.0, "they stop when something hunts")
	n.update(true, 0.1, 0.0, s.own, false, 5.0)
	ok(wants("videoke") <= -55.0, "and wait before starting again")
	n.update(true, 0.1, 0.0, s.own, false, 30.0)
	ok(wants("videoke") > -30.0, "then they do")
	n.update(true, 0.6, 0.0, s.own, false, 0.1)
	ok(wants("videoke") <= -55.0 and wants("tv") > -30.0, "singing ends before the television")

	# Camera weight follows the comfort switch.
	var eye := night.eye
	Settings.values.bob = false
	eye.tension = 1.0
	eye.velocity = Vector3(4, 0, 0)
	for i in 60:
		eye._update_camera(0.05)
	ok(is_equal_approx(eye.camera.rotation.z, 0.0) and absf(eye.camera.fov - Settings.values.fov) < 0.02 and is_equal_approx(eye.camera.position.x, 0.0), "no lean, sway or lens change with head bob off")
	Settings.values.bob = true
	for i in 60:
		eye._update_camera(0.05)
	ok(absf(eye.camera.rotation.z) > 0.002 and absf(eye.camera.rotation.z) < 0.05, "a little lean with it on")

	night.free()
	ok(not Sfx.occluder.is_valid(), "the wall check leaves with the night")
	ok(last_bus("knock", Vector3(3, 1, 3)) == "Air", "and nothing stays muffled after it")
	Sfx.hush()
	print("%s flow_sound: %d checks, %d failed" % ["PASS" if bad == 0 else "FAIL", checks, bad])
	get_tree().quit(1 if bad else 0)
