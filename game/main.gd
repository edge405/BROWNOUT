extends Node
## Flow between title, nights, results and endings. Owns the run; builds one Night at a time.

var run: RunState
var night: Night
var screens := Screens.new()
var town := TownFlow.new()
var lan := LanFlow.new()
var watch := WatchFlow.new()
var _stage: Node3D
var _snapshot := {}
var _pending := {}
var _official := false

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(screens)
	screens.chosen.connect(_on_chosen)
	town.ui = screens
	add_child(town)
	lan.ui = screens
	add_child(lan)
	watch.ui = screens
	add_child(watch)
	screens.loading(Lang.say("LOADING_FIRST") if Settings.fresh else "")
	to_title()
	# `-- --play=story|daily|endless` skips the menu, for smoke tests of packaged builds.
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--play=") and a.trim_prefix("--play=") in ["story", "daily", "endless"]:
			begin(a.trim_prefix("--play="), [])
		elif a == "--play=town":
			town.begin("town", [])
		elif a == "--play=watch":
			watch.begin(0, watch.book.level)

## Whichever night is on screen.
func current() -> Node:
	if watch.night:
		return watch.night
	return night if night else (town.night if town.night else lan.night)

## Whether the night on screen is shared with others, and so cannot be stopped by one of them.
func _live() -> bool:
	return lan.night != null or (watch.night != null and watch.night.link != null)

func _input(event: InputEvent) -> void:
	if event.is_action_pressed("pause") and not event.is_echo() and current() and not current().ending and watch.choosing == "":
		if town.watching:
			town.stop_watching()
			get_viewport().set_input_as_handled()
			return
		if screens.open():
			_resume()
		else:
			_pause()
		get_viewport().set_input_as_handled()

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_inside_tree() and current() and not _live() and not current().ending and not get_tree().paused and DisplayServer.get_name() != "headless" and Settings.profile == "":
		_pause()

func _pause() -> void:
	get_tree().paused = not _live()
	if _live():
		current().eye.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_pause_page()

func _pause_page() -> void:
	if watch.night:
		screens.watch.pause(_live())
	else:
		screens.pause(_live())

func _resume() -> void:
	screens.clear()
	get_tree().paused = false
	if _live():
		current().eye.active = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func to_title() -> void:
	_drop_night()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	show_stage()
	screens.title()

func show_stage() -> void:
	if not _stage:
		_stage = TitleStage.new()
		add_child(_stage)

func show_morning() -> void:
	clear_stage()
	_stage = TitleStage.new(true)
	add_child(_stage)

func clear_stage() -> void:
	if _stage:
		_stage.free()
		_stage = null

func refresh_stage() -> void:
	clear_stage()
	show_stage()

func _drop_night() -> void:
	if night:
		night.free()
		night = null
	town.forget()
	lan.leave()
	watch.drop()
	Sfx.hush()

func begin(mode: String, mods: Array, seed_value := 0) -> void:
	if seed_value == 0:
		seed_value = RunState.daily_seed() if mode == "daily" else randi_range(1, 0x3fffffff)
	run = RunState.begin(mode, seed_value, mods)
	_official = mode == "daily" and Profile.start_daily(seed_value, run.mods)
	start_night()

func start_night() -> void:
	screens.loading()
	_drop_night()
	clear_stage()
	_snapshot = run.to_dict().duplicate(true)
	if run.mode == "story":
		Profile.checkpoint(run, true)
	screens.clear()
	get_tree().paused = false
	night = Night.new(run)
	night.finished.connect(_on_finished, CONNECT_DEFERRED)
	add_child(night)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_finished(r: Dictionary) -> void:
	_pending = r
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_achieve(r)
	var last := _is_last()
	if r.failed != "" or run.mode == "daily" or (last and run.mode == "story"):
		_close_run(r)
	else:
		if run.mode == "story":
			Profile.checkpoint(run, false, true)
		screens.results(r, run, last)

func _is_last() -> bool:
	return run.mode == "daily" or (run.mode == "story" and run.night >= Nights.STORY.size() - 1)

func _close_run(r: Dictionary) -> void:
	var ending: String = r.failed
	if ending == "" and run.mode == "story":
		ending = r.lola
	if Screens.ENDINGS.has(ending):
		Profile.add_ending(ending)
	Profile.checkpoint(null)
	var filed := Profile.submit(run.record(ending if ending != "" else "dawn"), _official, run.practice)
	_drop_night()
	show_stage()
	screens.game_over(ending, r, run, filed)

func _achieve(r: Dictionary) -> void:
	if run.acc.best_streak >= 10:
		Profile.unlock("sunod_sunod")
	var seen := {}
	for e: Dictionary in run.log:
		if e.k == "caught_out":
			seen[e.get("tell", "")] = true
	if seen.has_all(["hands", "dry", "again", "leaf"]):
		Profile.unlock("apat_na_bilin")
	if r.failed != "":
		return
	Profile.unlock("unang_umaga")
	if r.tally.mistakes == 0:
		Profile.unlock("malinis")
	if not r.tally.generator and night.config.generator:
		Profile.unlock("madilim")
	if run.mode == "daily":
		Profile.unlock("hamon")
	if run.mode == "endless" and run.night >= 4:
		Profile.unlock("lampas")
	if run.mode == "story" and _is_last():
		Profile.unlock("limang_gabi")
		if run.lost.is_empty() and r.lola != "refused":
			Profile.unlock("walang_iniwan")

func _on_chosen(action: String, data: Variant) -> void:
	if action.begins_with("town_"):
		return town.chosen(action, data)
	if action.begins_with("watch"):
		return watch.chosen(action, data)
	if action.begins_with("lan"):
		return lan.chosen(action, data)
	match action:
		"legacy":
			screens.legacy()
		"challenges":
			screens.town.challenges()
		"title":
			to_title()
		"title_confirm":
			to_title()
		"setup":
			screens.setup(data)
		"start":
			begin(data, screens.mods())
		"continue":
			if Profile.data.run != null:
				var saved: Dictionary = (Profile.data.run as Dictionary).duplicate(true)
				run = RunState.from_dict(saved)
				if saved.get("shop", false):
					_visit_shop()
				else:
					start_night()
		"records":
			screens.records()
		"settings":
			screens.settings(data)
		"settings_reset":
			Settings.reset()
			screens.settings(data)
		"settings_back":
			if data == "pause":
				_pause_page()
			else:
				screens.title()
		"resume":
			_resume()
		"restart":
			if watch.night:
				watch.restart()
			elif town.night:
				town.restart()
			else:
				restart_night()
		"after_results":
			_visit_shop()
		"buy":
			_buy(data)
		"again":
			begin(run.mode, run.mods, run.run_seed if run.mode == "daily" else 0)
		"quit":
			get_tree().quit()

func _visit_shop() -> void:
	screens.boons(run)
	run.night += 1

## Replays the same night from its opening state. The run becomes practice, unless nobody had come yet.
## A daily stays eligible for a personal best, but only its first start is official.
func restart_night() -> void:
	var untouched := night != null and night.window.index == 0
	run = RunState.from_dict(_snapshot.duplicate(true))
	if not untouched:
		_official = false
		run.practice = run.practice or run.mode != "daily"
	start_night()

func _buy(id: String) -> void:
	if id != "" and Boons.ALL.has(id) and run.pesos >= int(Boons.ALL[id].cost):
		run.pesos -= int(Boons.ALL[id].cost)
		if id == "dasal":
			run.candles = mini(run.candles + 1, run.max_candles())
		else:
			run.boons.append(id)
		Sfx.play("coins", -4.0)
	start_night()

func _exit_tree() -> void:
	Materials.release()
	ItemMesh.release()
	Look.release()
	GearMesh.release()
	Puff.release()
	TownMap.release()
	WatchFx.release()
	Field.drop()
