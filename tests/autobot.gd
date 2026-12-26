extends "res://tests/bot.gd"
## Adds menu control and a clue-reading autopilot to the shared helpers.
var main: Node
func pick(action: String) -> void:
	for b in main.screens._page.find_children("*", "Button", true, false):
		if b.get_meta("action", "") == action and not b.disabled: b.pressed.emit(); break
	await frames(3)
## Plays by the clues, using the same calls the keys make; movement is covered elsewhere.
func autoplay(limit := 400.0, serve_all := false) -> void:
	await until(func() -> bool:
		night = main.night
		if night == null: return true
		if get_tree().paused: return false
		var w := night.window
		night.roof.brain.enabled = false
		if w.phase == WindowService.Phase.SHUT and w.timer <= 0.0: w._use()
		if w.phase == WindowService.Phase.WAITING and w.waited > 1.6:
			if w.visit.is_human() or serve_all:
				night.player.empty_hands(); night.player.give(w.remaining[0]); w._use()
			else: night.player.place(Night.SPAWN); w.refuse()
		return main.screens.open() or night.ending and night.failed != "" and main.night == null, limit)
	night = null
func boot() -> void:
	DirAccess.remove_absolute(Profile.path()); Profile.load_file()
	main = load("res://main.tscn").instantiate(); add_child(main); await frames(5)
func shutdown() -> void:
	Engine.time_scale = 1.0; night = null; main.free(); get_tree().paused = false
