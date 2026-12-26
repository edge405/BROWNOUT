class_name Night
extends Node3D
## One playable night. Built fresh every time and freed afterwards, so nothing carries over by accident.

signal finished(result: Dictionary)

const SPAWN := Vector3(0, 0, 1.55)

var run: RunState
var config: Dictionary
var clock := 0.0
var pesos_tonight := 0
var ending := false
var failed := ""
var lola_answer := ""
var watcher := LaneWatcher.new()
var tally := {served = 0, caught = 0, turned_away = 0, mistakes = 0, warded = 0, generator = false, tells = {}}

var store := Store.new()
var street := Street.new()
var player := Player.new()
var power := PowerDesk.new()
var roof := RoofWatch.new()
var window := WindowService.new()
var hud: Hud

var _finale_called := false
var _end_in := -1.0
var _score_before := 0.0
var _inbox: Array = []
var _radio_on := true
var _coached := {}

func _init(state: RunState = null) -> void:
	run = state if state else RunState.begin("story", 1)
	config = Nights.for_run(run.mode, run.night)

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_score_before = run.acc.score
	add_child(street)
	store.looks = TownLooks.clean(Profile.town.looks, Profile.data.achievements)
	Materials.ready_people()
	add_child(store)
	add_child(player)
	hud = Hud.new()
	hud.night = self
	add_child(hud)
	player.place(SPAWN, 0.0, -0.13)
	if run.has("tsinelas"):
		player.speed_scale = 1.18
		player.quiet_steps = true
	for part: Node in [power, roof, window]:
		add_child(part)
	power.setup(self)
	roof.setup(self)
	window.setup(self)
	street.set_town_power(power.model.grid)
	store.altar.set_lit(run.candles)
	add_child(watcher)
	refresh_ledger()
	_shelves()
	player.interacted.connect(func(t: Interactable) -> void: t.act.call())
	player.refused.connect(window.refuse)
	player.spend_pressed.connect(_spend)
	Interactable.create(self, "radio", store.radio_at, Vector3(0.42, 0.26, 0.2), func() -> String: return ("Patayin ang radyo|Turn the radio off" if _radio_on else "Buksan ang radyo|Turn the radio on") if power.model.bulb_lit() else "", func() -> void: _radio_on = not _radio_on; Sfx.play("click"))
	_inbox = Messages.for_run(run).duplicate()
	_ambience()
	_warm()

## Draws a neighbour, the spare arm and the thing from the roof once behind the opening card. Compiling their
## surfaces when they first appear would freeze the game at the worst moment.
func _warm() -> void:
	var v := Visitor.new()
	add_child(v)
	v.setup("ising", true)
	v.position = Vector3(0.5, 0, -1.6)
	v.grow_third("wrong")
	var t := TiktikBody.new()
	add_child(t)
	t.position = Vector3(-0.5, 0.8, -1.6)
	var timer := get_tree().create_timer(0.25)
	timer.timeout.connect(v.queue_free)
	timer.timeout.connect(t.queue_free)

func _shelves() -> void:
	for id: String in Items.ALL:
		var wall: int = Store.BAYS[id][0]
		var size := Vector3(1.24, 0.42, 0.40)
		if wall != 1:
			size = Vector3(0.40, 0.42, 1.24)
		Interactable.create(self, "shelf_" + id, store.stock.points[id], size, _shelf_prompt.bind(id), _shelf_use.bind(id))

func _shelf_prompt(id: String) -> String:
	var item: Dictionary = Items.ALL[id]
	if id in player.held:
		return "Ibalik ang %s|Put back the %s" % [item.name, item.en]
	if store.stock.left[id] <= 0:
		return "Ubos na ang %s|No %s left" % [item.name, item.en]
	if player.held.size() >= Player.CARRY:
		return "Puno na ang kamay|Your hands are full"
	return "Kunin ang %s|Take the %s" % [item.name, item.en]

func _shelf_use(id: String) -> void:
	if player.drop(id):
		store.stock.put_back(id)
		Sfx.play("putdown", -6.0)
	elif player.held.size() < Player.CARRY and store.stock.take(id):
		player.give(id)
		Sfx.play({"bottle": "glass", "can": "tin"}.get(Items.ALL[id].shape, "pack"), -6.0)
	else:
		Sfx.play("ui", -8.0, 0.7)

## R spends goods on yourself. It comes out of tonight's till.
func _spend() -> void:
	for id in player.held:
		var use: String = Items.ALL[id].get("use", "")
		if use == "battery":
			power.model.swap_battery()
			Sfx.play("click", -2.0, 0.9)
			_consume(id)
			return
		if use == "salt" and config.tiktik > 0.0:
			if roof.use_salt():
				_consume(id)
			return
	hint("Wala kang magagamit.", "Hold batteries or salt, then press R.")

func _consume(id: String) -> void:
	player.drop(id)
	earn(-Items.ALL[id].price)

func earn(amount: int) -> void:
	pesos_tonight += amount
	run.pesos = maxi(0, run.pesos + amount)

var _drip := 1.0

func closing() -> bool:
	return clock >= config.length

func refresh_ledger() -> void:
	store.write_ledger(window.served, run.lost)

func _ambience() -> void:
	Sfx.loop("drone", -21.0, null, "Music")
	Sfx.loop("frogs", -22.0, Vector3(5, 0, -9))

func _process(delta: float) -> void:
	if ending:
		_finish(delta)
		return
	clock += delta
	run.clock += delta
	window.hold = roof.busy()
	var inside := player.global_position.z < Store.ROOM_Z
	Sfx.air(inside)
	_drip -= delta
	if _drip <= 0.0:
		_drip = randf_range(0.5, 2.6)
		if inside:
			Sfx.any("drip", 3, Neighbours.LEAKS[randi() % 3], -15.0)
	Sfx.loop("rain_roof", 0.0 if inside else -4.0)
	Sfx.loop("rain_street", -9.0 if inside else -1.0)
	Sfx.loop("radio", -10.0 if power.model.bulb_lit() and _radio_on else -60.0, store.radio_at, "Music")
	watcher.update(player, window.index, window.idle() and not roof.busy(), run.night, delta)
	_mail()
	_coach()
	if power.model.grid and window.index >= 1 and window.idle() and window.timer < config.gap - 1.2:
		power.brownout()
		hint("F para sa flashlight.", "The power is out. Press F for your flashlight.")
	if closing() and window.idle() and not roof.busy():
		if config.get("lola", false) and not _finale_called:
			_finale_called = true
			window.call_finale()
		elif window.timer < config.gap - 0.5:
			_close_up()

func _coach() -> void:
	if run.mode != "story" or run.night > 0:
		return
	var id := ""
	if window.phase == WindowService.Phase.WAITING:
		id = "fetch" if window.index == 1 else ("hands" if window.index == 2 else ("rules" if window.index == 3 else ""))
	elif window.phase == WindowService.Phase.SHUT and window.timer <= 0.0:
		id = "raise"
	if id != "" and not _coached.has(id):
		_coached[id] = true
		hint(Messages.COACH[id][0], Messages.COACH[id][1])

func _mail() -> void:
	if not _inbox.is_empty() and window.index >= _inbox[0][0] and window.idle() and (window.index > 0 or clock > 1.0):
		var m: Array = _inbox.pop_front()
		Sfx.play("sms", -8.0)
		hud.text_message(m[1], m[2], m[3])

func _close_up() -> void:
	var met := pesos_tonight >= int(config.quota)
	if not met:
		harm("quota", "Kulang ang benta: P%d ng P%d." % [pesos_tonight, config.quota], "You missed tonight's quota. A closed window is not a safe one.")
	if ending:
		return
	# A night that decides the run must have been a night's work.
	if run.mode == "daily" and not met or run.mode == "story" and run.night >= Nights.STORY.size() - 1 and pesos_tonight * 2 < int(config.quota):
		return fail("quota")
	run.end_night(power.model.battery, tally.mistakes == 0, met)
	ending = true
	_end_in = 6.0
	player.empty_hands()
	power.model.light_on = false
	street.dawn()
	Sfx.loop("radio", -60.0)
	Sfx.loop("rain_roof", -16.0)
	Sfx.loop("rain_street", -18.0)
	Sfx.at("rooster", Vector3(-6, 1, -8), 4.0)
	hud.dawn(config.title)

func _finish(delta: float) -> void:
	_end_in -= delta
	if _end_in <= 0.0 and _end_in > -100.0:
		_end_in = -1000.0
		finished.emit(result())

func result() -> Dictionary:
	var pts: float = run.acc.score - _score_before
	return {failed = failed, points = int(round(pts)), rank = Scoring.rank(pts, config), pesos = pesos_tonight, quota = config.quota, tally = tally, title = config.title, lola = lola_answer}

# --- consequences

func points(amount: int, why: String) -> void:
	hud.points(amount, why)

func harm(how: String, rule: String, en: String, extra := {}, tell := "") -> void:
	tally.mistakes += 1
	var blocked := run.has("anting")
	var over := run.harm(how, extra)
	if tell != "":
		tally.last_tell = tell
	player.shake = 1.0
	if blocked:
		Sfx.play("bell", 0.0, 0.6)
		lesson("Naputol ang anting-anting.", "The charm broke instead of you. " + en)
		return
	Sfx.play("snuff", 2.0)
	Sfx.play("heart", 0.0)
	store.altar.set_lit(run.candles)
	hud.hurt()
	lesson(rule, en)
	if over:
		fail("tiktik" if how == "tiktik" else ("quota" if how == "quota" else "taken"))

func fail(cause: String) -> void:
	if ending:
		return
	failed = cause
	ending = true
	_end_in = 3.4
	player.active = false
	power.knock_out()
	power.model.light_on = false
	Sfx.loop("radio", -60.0)
	hud.blackout()

# --- talking to the player

func say(who: String, line: String, en: String) -> void:
	hud.speak(People.get_person(who).name, line, en)

func hint(line: String, en: String) -> void:
	hud.hint(line, en)

func lesson(line: String, en: String) -> void:
	hud.lesson(line, en)

func alert(line: String, en: String, seconds: float) -> void:
	hud.alert(line, en, seconds)
