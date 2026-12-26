extends Node
## Mouse movement travels through the whole window, past every layer of interface, and still reaches the player.

class Probe extends Node:
	var heard := 0
	func _unhandled_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			heard += 1

var bad := 0
var checks := 0
var probe := Probe.new()

func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)

func sweep(when: String) -> void:
	for at: Vector2 in [Vector2(640, 360), Vector2.ZERO, Vector2(640, 545), Vector2(470, 545), Vector2(640, 90), Vector2(1100, 280), Vector2(60, 60), Vector2(1200, 660)]:
		probe.heard = 0
		var e := InputEventMouseMotion.new()
		e.position = at
		e.global_position = at
		e.relative = Vector2(5, 0)
		e.screen_relative = Vector2(5, 0)
		get_viewport().push_input(e, true)
		await get_tree().process_frame
		var over := get_viewport().gui_get_hovered_control()
		ok(probe.heard == 1, "%s: the mouse gets through at %s (stopped by %s)" % [when, at, over.get_path() if over else "nothing"])

func _ready() -> void:
	add_child(probe)
	var main: Node = load("res://main.tscn").instantiate()
	add_child(main)
	move_child(probe, 0)      # Asked last, after anything that could swallow it.
	await get_tree().create_timer(0.5).timeout
	for start: Array in [["town_start", "town"], ["start", "story"]]:
		main.screens.chosen.emit(start[0], start[1])
		await get_tree().create_timer(1.0).timeout
		await sweep(start[1] + ", opening card")
		await get_tree().create_timer(4.5).timeout
		var hud: HudBase = main.current().hud
		hud.speak("Aling Nena", "Pabili ng kape.", "Coffee, please.", 9.0)
		hud.hint("Tumapat sa bubong.", "Stand below the gap.")
		hud.lesson("Umuulan.", "It is raining.")
		hud.text_message("Lola Lina", "Mag-ingat ka.", "Be careful.")
		await get_tree().process_frame
		await sweep(start[1] + ", everything on screen")
		main.screens.pause()
		await get_tree().process_frame
		main.screens.clear()
		await get_tree().process_frame
		await sweep(start[1] + ", after a pause")
	main.free()
	print("%s flow_mouse: %d checks, %d failed" % ["PASS" if bad == 0 else "FAIL", checks, bad])
	get_tree().quit(1 if bad else 0)
