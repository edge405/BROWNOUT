extends SceneTree
# Run with the editor binary and --headless --fixed-fps 60 --script tests/check.gd.
# Exercise the game's input event path. This does not replace a physical playtest.
var failed := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failed += 1
		push_error(message)

func tap(key: Key) -> void:
	for pressed in [true, false]:
		var event := InputEventKey.new()
		event.keycode = key
		event.pressed = pressed
		Input.parse_input_event(event)
	Input.flush_buffered_events()
	await process_frame

func run() -> void:
	var shift = load("res://shift.tscn").instantiate()
	root.add_child(shift)
	await process_frame
	check(shift.state == "inspect" and shift.bulb.visible, "Expected a lit first visitor")
	check(shift.pattern.size() == 5 and not shift.pattern[0] and shift.pattern[1], "Intro order")
	check(shift.pattern.count(true) == 3, "Expected three mimics per shift")
	var opening: String = shift.note.text
	shift.camera.position.z = 4.0
	await tap(KEY_E)
	check(shift.state == "inspect", "Customer out of reach")
	shift.camera.position = Vector3(2.23, 1.56, 2.79)
	shift.camera.look_at(Vector3(0, 1.35, -0.45))
	await tap(KEY_Q)
	check(shift.state == "inspect", "Sideways distance must count")
	shift.camera.position = Vector3(0, 1.56, 2.44)
	shift.camera.rotation.y = PI
	await tap(KEY_Q)
	check(shift.state == "inspect", "Cannot decide while facing away")
	shift.camera.rotation.y = 0
	await process_frame
	await process_frame
	check(shift.note.text == opening, "Order should return in reach")
	await tap(KEY_Q)
	check(shift.state == "end" and shift.note.text.contains("only two"), "Rejecting a human should lose")
	await tap(KEY_R)
	check(shift.state == "inspect" and shift.round_id == 0, "Loss restart")
	await tap(KEY_E)
	check(shift.state == "closing", "Serving a human should start transition")
	await tap(KEY_ESCAPE)
	var saved_y: float = shift.curtain.position.y
	await tap(KEY_F)
	await tap(KEY_Q)
	await create_timer(1.48).timeout
	check(shift.pause_screen and shift.curtain.position.y == saved_y and not shift.beam.visible, "Pause should freeze gameplay")
	await tap(KEY_ESCAPE)
	await create_timer(0.09).timeout
	check(shift.state == "closing" and shift.round_id == 0, "Pause must preserve remaining time")
	await create_timer(1.31).timeout
	check(shift.round_id == 1 and not shift.bulb.visible, "Power goes out for visitor two")
	await tap(KEY_F)
	check(shift.beam.visible and not shift.note.text.contains("Press F"), "Flashlight hint")
	await tap(KEY_E)
	check(shift.state == "end" and shift.note.text.contains("third hand"), "Serving a mimic should lose")
	await tap(KEY_R)
	for i in range(5):
		check(shift.round_id == i and shift.state == "inspect", "Visitor order %d" % i)
		await tap(KEY_Q if shift.pattern[i] else KEY_E)
		if i != 4:
			check(shift.state == "closing", "Expected single transition")
			await tap(KEY_E)
			await tap(KEY_Q)
			await create_timer(1.38).timeout
	check(shift.state == "end" and shift.bulb.visible and shift.note.text.contains("made it"), "Dawn ending")
	await tap(KEY_R)
	check(shift.round_id == 0 and shift.state == "inspect" and not shift.beam.visible, "Win restart")
	shift.queue_free()
	await process_frame
	if failed == 0:
		print("PASS: %d checks, input, range, pause, blackout, both losses, dawn and restart." % checks)
	else:
		print("FAIL: %d of %d checks failed." % [failed,checks])
	quit(1 if failed else 0)
