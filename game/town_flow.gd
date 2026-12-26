class_name TownFlow
extends Node
## Runs in the barangay from first night to last: nights, mornings, the evening shop, records and replays.
## `main` hands over every menu choice that starts with "town_".

signal closed                ## Back to the title.

var ui: Screens
var run: TownRun
var night: TownNight
var watching := false
var _nights: Array = []      ## Finished nights of this run, for the record.
var _buys: Array = []
var _last := {}
var _over := ""
var _opening := {}
var _check: TownTape.Check
var _check_for := ""         ## "file", "import" or "watch".
var _checking := {}
var _queue: Array = []
var _brought: Array = []
var _label: Label
var _watch_back := ""
var _speed := 1.0

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func drop() -> void:
	if night:
		night.free()
		night = null
	Engine.time_scale = 1.0
	watching = false

func forget() -> void:
	drop()
	_check = null if _check_for != "file" else _check
	_queue.clear()

func chosen(action: String, data: Variant) -> void:
	match action:
		"town_setup":
			ui.town.setup(data)
		"town_preset":
			ui.town.custom = (data as Dictionary).duplicate()
			ui.town.setup("nightmare")
		"town_start":
			begin(data, ui.mods(), ui.town.custom if data == "nightmare" else {})
		"town_continue":
			resume()
		"town_again":
			begin(run.mode, run.mods, run.custom)
		"town_guided":
			begin(run.mode, run.mods + (["may_gabay"] if not "may_gabay" in run.mods else []))
		"town_retry":
			run = TownRun.from_dict(_opening)
			run.practice = true
			_nights.pop_back()
			_over = ""
			start_night()
		"town_evening":
			if run and _over == "" and not night:
				ui.town.evening(run)
		"town_buy":
			if run and run.buy(data):
				_buys.append(data)
				Sfx.play("coins", -4.0)
				Profile.town.checkpoint(run, _nights, _buys, true)
			ui.town.evening(run, data)
		"town_restock":
			for id: String in Items.ALL:
				if run.price(id) > 0 and run.buy(id):
					_buys.append(id)
			Sfx.play("coins", -4.0)
			Profile.town.checkpoint(run, _nights, _buys, true)
			ui.town.evening(run)
		"town_night":
			start_night()
		"town_over":
			ui.town.finale(_over, run, run.practice)
			_report()
		"town_review":
			ui.town.morning(_last, run, _over)
		"town_journal":
			ui.town.journal(run if data == "evening" else null, data)
		"town_looks":
			ui.town.looks()
		"town_wear":
			Profile.town.looks[data[0]] = data[1]
			Profile.town.save()
			get_parent().refresh_stage()
			ui.town.looks()
		"town_boards":
			_check = null
			ui.town.boards(data if data else "")
		"town_export":
			var where := Profile.town.export_record(Profile.town.boards[data[0]][data[1]])
			ui.town.boards(data[0], Lang.t("Saved to %s") % where if where != "" else "Could not write the file.")
		"town_folder":
			DirAccess.make_dir_recursive_absolute(TownBook.EXCHANGE)
			OS.shell_open(ProjectSettings.globalize_path(TownBook.EXCHANGE))
		"town_import":
			_import()
		"town_replay":
			_find(Profile.town.boards[data[0]][data[1]], data[0])
		"town_watch":
			watch(_opening, _last.tape, "review")

# --- a run

func begin(mode: String, mods: Array, custom := {}, seed_value := 0) -> void:
	if seed_value == 0:
		seed_value = TownBook.week_seed() if mode == "seeded" else randi_range(1, 0x3fffffff)
	run = TownRun.begin(mode, seed_value, mods, custom)
	_nights = []
	_buys = []
	_over = ""
	start_night()

func resume() -> void:
	var saved: Dictionary = (Profile.town.run as Dictionary).duplicate(true)
	run = TownRun.from_dict(saved.state)
	_nights = saved.nights
	_buys = saved.buys
	if int(saved.get("rules", 2)) != TownScore.VERSION:
		run.practice = true   # Its first nights were played by other rules, so the tape cannot prove it.
	_over = ""
	if saved.get("shop", false):
		ui.town.evening(run)
	else:
		start_night()

func start_night() -> void:
	drop()
	run = run.settled()
	_opening = run.to_dict().duplicate(true)
	if run.mode == "town":
		Profile.town.checkpoint(run, _nights, _buys, false)
	_open(LocalSession.new(run))

func _open(session: LocalSession) -> void:
	ui.loading()
	get_parent().clear_stage()
	ui.clear()
	get_tree().paused = false
	night = TownNight.new(session, session.sim.run, session.sim.config)
	night.finished.connect(_on_finished, CONNECT_DEFERRED)
	add_child(night)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

## The same night from its opening. From then on the run is practice.
func restart() -> void:
	if watching:
		return watch(_opening, _last.tape, _watch_back)
	var fresh: bool = (night.session as LocalSession).sim.counter.visit == null and night.session.now.t < 6.0
	run = TownRun.from_dict(_opening)
	run.practice = run.practice or not fresh
	start_night()

func _on_finished(r: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if watching:
		return stop_watching()
	r.before = TownRun.from_dict(_opening).score()
	_last = r
	_nights.append({buys = _buys, tape = TownTape.squeeze(r.tape)})
	_buys = []
	var played := run.night
	var over := run.morning(r.ending)
	_over = TownStory.ending_id(over) if over != "" else ""
	for id: String in run.notes:
		Profile.town.found(id)
	_achieve(r, played)
	drop()
	get_parent().show_stage()
	if _over == "":
		Profile.town.checkpoint(run, _nights, [], true)
	else:
		Profile.town.see_ending(_over)
		if run.mode == "town":
			Profile.town.checkpoint(null, [], [], false)
		else:
			Profile.town.save()
		if not run.practice:
			_checking = TownTape.record(run, _nights, _over, Profile.town.who)
			_check = TownTape.Check.new(_checking)
			_check_for = "file"
			_verdict = ""
	ui.town.morning(r, run, _over)

var _verdict := ""
var _verdict_good := false

func _report() -> void:
	if _verdict != "":
		ui.town.verdict(_verdict, _verdict_good)

func _achieve(r: Dictionary, played: int) -> void:
	var n := {}
	for e: Dictionary in run.log:
		n[e.k] = int(n.get(e.k, 0)) + 1
		if e.k == "warded" and e.get("how", "") == "titig":
			Profile.unlock("kaharap")
		if e.k == "faced" and e.get("how", "") == "tindig":
			Profile.unlock("hindi_tumakbo")
	if n.get("delivered", 0) >= 5: Profile.unlock("tagahatid")
	if n.get("legs", 0) > 0: Profile.unlock("nagtapon")
	if n.get("offered", 0) > 0: Profile.unlock("kumpare")
	if TownStory.PROOFS.all(func(id: String) -> bool: return id in Profile.town.papers): Profile.unlock("imbestigador")
	if r.ending != "dawn":
		return
	if run.mode == "seeded": Profile.unlock("linggo")
	if run.mode == "nightmare" and TownNights.threat(run.custom) >= 20: Profile.unlock("bangungot")
	if run.mode != "town":
		return
	Profile.unlock("baryo_1")
	if played == TownNights.STORY.size() - 1:
		Profile.unlock("baryo_6")
		if run.lost.is_empty(): Profile.unlock("ligtas")
		if _over == "liwayway": Profile.unlock("liwayway")

# --- proof, a few milliseconds at a time

func _process(_delta: float) -> void:
	if not _check:
		return
	var ended := _check.work(9.0)
	if is_instance_valid(_label) and _check_for != "file":
		_label.text = "%s   %d%%" % [Lang.t("Playing it again" if _check_for == "import" else "Winding the tape"), int(_check.progress() * 100.0)]
	if not ended:
		return
	var c := _check
	_check = null
	match _check_for:
		"file":
			if c.reason == "":
				var old := Profile.town.best(TownBook.key_of(_checking))
				var place := Profile.town.file(_checking)
				_verdict_good = place > 0
				_verdict = Lang.t("Verified. New best%s!") % ("" if old == 0 else Lang.t(", by %d") % (int(_checking.score) - old)) if place == 1 else (Lang.t("Verified. Number %d on your board.") % place if place > 0 else Lang.t("Verified. Best so far: %d") % old)
			else:
				_verdict_good = false
				_verdict = Lang.t("Not filed: %s.") % Lang.t(c.reason)
				push_warning("A finished run did not verify: " + c.reason)
			_report()
		"import":
			if c.reason == "":
				var place := Profile.town.file(_checking)
				_brought.append((Lang.t("%s, %d: number %d") % [_checking.who, int(_checking.score), place]) if place > 0 else (Lang.t("%s, %d: already here, or below the top ten") % [_checking.who, int(_checking.score)]))
			else:
				_brought.append(Lang.t("%s refused: %s") % [_checking.who, Lang.t(c.reason)])
			_next_import()
		"watch":
			if c.reason != "" or not c.run:
				ui.town.boards("", Lang.t("That tape could not be read: %s.") % Lang.t(c.reason))
			else:
				_opening = c.run.to_dict().duplicate(true)
				_last = {tape = TownTape.unsqueeze(_checking.nights.back().tape)}
				watch(_opening, _last.tape, "boards")

func _import() -> void:
	_queue = Profile.town.waiting()
	_brought = []
	if _queue.is_empty():
		ui.town.boards("", "Nothing to bring in. Put .brownout files in the folder first.")
		return
	_label = ui.town.working("Playing it again")
	_next_import()

func _next_import() -> void:
	while not _queue.is_empty():
		var next: Array = _queue.pop_front()
		if next[1] is String:
			_brought.append(Lang.t("%s refused: %s") % [next[0], Lang.t(next[1])])
			continue
		_checking = next[1]
		_check_for = "import"
		_check = TownTape.Check.new(_checking)
		return
	ui.town.boards("", "\n".join(PackedStringArray(_brought.slice(0, 6))))

# --- watching

func _find(record: Dictionary, _key: String) -> void:
	_checking = record
	_check_for = "watch"
	_check = TownTape.Check.new(record, record.nights.size() - 1)
	_label = ui.town.working("Winding the tape")

func watch(opening: Dictionary, tape: PackedByteArray, back: String) -> void:
	drop()
	_watch_back = back
	var session := LocalSession.new(TownRun.from_dict(opening))
	watching = true
	_open(session)
	watching = true
	night.eye.replaying = true
	night.hud.watching = true
	var at := [0]
	night.eye.auto = func(_s: Dictionary) -> Cmd:
		var c := Cmd.unpack(tape.slice(at[0], at[0] + Cmd.SIZE))
		at[0] += Cmd.SIZE
		return c if c else Cmd.new()
	_speed = 1.0

func speed_up() -> void:
	_speed = {1.0: 2.0, 2.0: 4.0, 4.0: 1.0}[_speed]
	Engine.time_scale = _speed
	night.hud.watch_speed = _speed

func stop_watching() -> void:
	drop()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Sfx.hush()
	get_parent().show_stage()
	if _watch_back == "boards":
		ui.town.boards()
	else:
		ui.town.morning(_last, run, _over)

func _unhandled_input(event: InputEvent) -> void:
	if watching and night and event.is_action_pressed("use") and not event.is_echo():
		speed_up()
