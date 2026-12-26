class_name LanFlow
extends Node
## Shared nights: hosting, joining, starting and what follows. The host is always player 1, the guest player 2.

const COOP_NIGHTS := TownRun.COOP_NIGHTS

var ui: Screens
var host: NetHost
var guest: NetGuest
var night: TownNight
var run: TownRun
var mode := "coop"
var hunts := false            ## This player is the aswang.
var bind := "*"               ## Tests stay on the loopback address.
var port := Wire.PORT
var _result := {}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS

func leave() -> void:
	_drop()
	if host:
		host.close()
		host = null
	if guest:
		guest.leave()
		guest = null
	run = null

func _drop() -> void:
	if night:
		night.free()
		night = null

func chosen(action: String, data: Variant) -> void:
	match action:
		"lan":
			leave()
			guest = NetGuest.new()
			guest.changed.connect(_guest_changed)
			guest.started.connect(_guest_started)
			guest.listen(bind)
			ui.lan.menu(guest.found)
		"lan_host":
			open(data[0], data[1])
		"lan_join":
			join(data[0], data[1])
		"lan_join_typed":
			var bits := ui.lan.address.strip_edges().split(":")
			Profile.town.host = ui.lan.address.strip_edges()
			Profile.town.save()
			join(bits[0], clampi(int(bits[1]), 1024, 65535) if bits.size() == 2 and bits[1].is_valid_int() else port)
		"lan_swap":
			hunts = not hunts
			host.set_card(_card())
			_lobby()
		"lan_swap_play":
			hunts = not hunts
			host.set_card(_card())
			run = null
			start()
		"lan_start":
			start()
		"lan_again":
			run = null
			start()
		"lan_next":
			start()

func _look() -> int:
	return int(TownLooks.clean(Profile.town.looks, Profile.data.achievements).coat)

func _card() -> Dictionary:
	return {name = Profile.town.who, mode = mode, guest_hunts = mode == "versus" and not hunts}

# --- hosting

func open(what: String, as_hunter: bool) -> void:
	leave()
	mode = what
	hunts = as_hunter
	host = NetHost.new()
	var bad := host.open(_card(), bind, port)
	if bad != "":
		host = null
		chosen("lan", null)
		ui.lan.menu(guest.found, bad)
		return
	host.changed.connect(_lobby)
	_lobby()

func _lobby() -> void:
	if host and not night and _result.is_empty():
		ui.lan.lobby(mode, true, Profile.town.who, host.guest_name if host.here() else "", hunts, _addresses(), run.night if run else 0)

static func _addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		if a.begins_with("192.168.") or a.begins_with("10.") or a.begins_with("172."):
			out.append(a)
	return out.slice(0, 3)

func start(seed_value := 0) -> void:
	if not host or not host.here():
		_result = {}
		return _lobby()
	if not run:
		run = TownRun.begin(mode, seed_value if seed_value else randi_range(1, 0x3fffffff))
	var hunter := 0 if mode == "coop" else (1 if hunts else 2)
	var players: Array = [1, 2].filter(func(i: int) -> bool: return i != hunter)
	var session := HostSession.new(run, players, hunter, 1, {1: Profile.town.who, 2: host.guest_name}, {1: _look(), 2: host.guest_look})
	var c := session.sim.config
	# The guest is told the rules of the night, never its seed.
	host.start(session, {mode = mode, night = run.night, upgrades = run.upgrades, lost = run.lost, hunter = hunter == 2, first = Snapshot.make(session.sim, 2),
		config = {title = c.title, quota = c.quota, length = c.length, tells = c.tells, beings = c.beings, par = c.par, weather = c.weather}})
	_play(TownNight.new(session, run, c, hunts))

func _play(n: TownNight) -> void:
	ui.loading()
	_drop()
	_result = {}
	get_parent().clear_stage()
	ui.clear()
	get_tree().paused = false
	night = n
	night.finished.connect(_on_finished, CONNECT_DEFERRED)
	add_child(night)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _on_finished(r: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var broken := night.session.failed
	_drop()
	Sfx.hush()
	get_parent().show_stage()
	_result = r if not r.is_empty() else {ending = ""}
	if broken != "" and guest:
		chosen("lan", null)
		ui.lan.menu(guest.found, broken)
		return
	var more := false
	if host:
		host.session = null
		_result.score = run.score()
		_result.candles = run.candles
		if mode == "coop" and r.ending == "dawn" and run.night + 1 < COOP_NIGHTS:
			more = true
			run.night += 1
			for id: String in run.stock:
				run.stock[id] = maxi(run.stock[id], 4)
	if _result.ending == "dawn" and mode == "coop":
		Profile.unlock("magkasama")
	if hunts and _result.ending != "" and not LanPages.keeper_won(_result):
		Profile.unlock("gutom")
	ui.lan.result(_result, mode, hunts, host != null, more)

# --- joining

func join(address: String, to_port: int) -> void:
	if not guest:
		return
	ui.lan.dialing(address)
	guest.join(address, to_port, Profile.town.who, _look())

func _guest_changed() -> void:
	if night or not guest:
		return
	match guest.state:
		NetGuest.State.IDLE:
			if not _typing():
				ui.lan.menu(guest.found)
		NetGuest.State.FAILED:
			ui.lan.menu(guest.found, guest.why)
		NetGuest.State.LOBBY:
			mode = str(guest.card.get("mode", "coop"))
			if not LanPages.MODES.has(mode):
				mode = "coop"
			hunts = mode == "versus" and bool(guest.card.get("guest_hunts", true))
			if _result.is_empty():
				ui.lan.lobby(mode, false, Profile.town.who, TownBook.clean_name(guest.card.get("name")), hunts, [], 0)

## A host appearing in the list must not take the address out from under someone's fingers.
func _typing() -> bool:
	return get_viewport().gui_get_focus_owner() is LineEdit

func _guest_started(b: Dictionary) -> void:
	if not b.has_all(["mode", "night", "upgrades", "lost", "hunter", "first", "config"]) or not b.first is Dictionary or not b.config is Dictionary:
		return guest._fail("The host sent a night this game cannot read.")
	mode = b.mode
	hunts = b.hunter
	run = TownRun.begin(mode, 0)
	run.night = b.night
	run.upgrades = b.upgrades
	run.lost = b.lost
	var session := ClientSession.new(guest, b.first, 2)
	guest.session = session
	_play(TownNight.new(session, run, b.config, hunts))

func _process(delta: float) -> void:
	if host:
		host.poll(delta)
	elif guest and (not night or night.ending):
		guest.poll(delta)
