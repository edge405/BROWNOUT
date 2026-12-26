class_name NetGuest
extends RefCounted
## The visiting machine. Finds hosts, joins one, and comes back by itself when the line drops.

signal changed
signal started(brief: Dictionary)
signal over(result: Dictionary)

enum State {IDLE, DIALING, LOBBY, NIGHT, LOST, FAILED}
const GIVE_UP := 20.0

var wire: Wire
var host: ENetPacketPeer
var state := State.IDLE
var why := ""
var card := {}
var session: RefCounted     ## A ClientSession, or a WatchLink when the watch is shared.
var found := {}              ## address -> {card, at}
var rough := {}
var _ear: PacketPeerUDP
var _ear_at := "*"
var _ear_retry := 0.0
var _address := ""
var _port := Wire.PORT
var _me := {}
var _token := ""
var _since := 0.0
var _retry := 0.0
var _quick := false          ## The night has begun, so silence means the host is gone.

func listen(address := "*") -> void:
	_ear = PacketPeerUDP.new()
	_ear_at = address
	_ear.bind(Wire.BEACON, address)

func join(address: String, port: int, who: String, look: int) -> void:
	_address = address
	_port = port
	_me = {proto = Wire.PROTO, name = who, look = look}
	_token = ""
	_dial()
	state = State.DIALING if host else State.FAILED
	why = "" if host else "That address could not be read."
	_since = 0.0
	changed.emit()

func _dial() -> void:
	if wire:
		wire.close()
	wire = Wire.new()
	if not rough.is_empty():
		wire.rough = rough
	host = wire.dial(_address, _port)

func poll(delta: float) -> void:
	_hear()
	if not wire or state in [State.IDLE, State.FAILED]:
		return
	_since += delta / maxf(Engine.time_scale, 0.001)
	if state == State.DIALING and _since > 6.0:
		return _fail(Lang.t("No answer from %s.") % _address)
	if state == State.LOST:
		_retry -= delta / maxf(Engine.time_scale, 0.001)
		if _since > GIVE_UP:
			return _fail("The connection was lost.")
		if _retry <= 0.0:
			_retry = 3.0
			_dial()
	for e: Array in wire.poll():
		match e[0]:
			"in":
				var hello := _me.duplicate()
				hello.token = _token
				wire.send(host, Wire.HELLO, hello)
			"out":
				if state == State.NIGHT:
					state = State.LOST
					_since = 0.0
					_retry = 0.5
					if session is WatchLink:
						session.lost()
					changed.emit()
				elif state in [State.DIALING, State.LOBBY]:
					_fail(why if why != "" else "The host closed the game.")
			"msg":
				_from_host(e[2], e[3])
		if state in [State.IDLE, State.FAILED]:
			return

func _from_host(kind: int, d: Variant) -> void:
	if session and not _quick and kind in [Wire.CMDS, Wire.SNAP, Wire.EVENTS]:
		_quick = true
		Wire.patient(host, false)
	if session is WatchLink and kind in [Wire.CMDS, Wire.SNAP, Wire.EVENTS]:
		session.hear(kind, d)
		return
	match kind:
		Wire.WELCOME:
			if d is Dictionary and d.get("token") is String and d.get("card") is Dictionary:
				_token = d.token
				card = d.card
				if state == State.LOST and not d.get("night", false):
					return _fail("The night ended while you were away.")
				if state != State.LOST:
					state = State.LOBBY
				changed.emit()
		Wire.LOBBY:
			if d is Dictionary:
				card = d
				changed.emit()
		Wire.START:
			if d is Dictionary:
				var again := state == State.LOST and session != null
				state = State.NIGHT
				_quick = false
				if again:
					if session is WatchLink:
						session.back(d)
					else:
						session.reset_line()
					changed.emit()
				else:
					started.emit(d)
		Wire.SNAP:
			if session and d is Array and d.size() == 2 and d[0] is int and d[1] is Dictionary:
				session.take_snap(d[0], d[1])
		Wire.EVENTS:
			if session and d is Array:
				session.take_events_in(d)
		Wire.OVER:
			if d is Dictionary:
				state = State.LOBBY
				_quick = false
				Wire.patient(host, true)
				if session and not session is WatchLink:
					session.ended(d)
				over.emit(d)
		Wire.REFUSE:
			why = str(d.get("why", "")) if d is Dictionary else "Refused."
			_fail(why)

func _fail(text: String) -> void:
	why = text
	state = State.FAILED
	if session:
		session.failed = text
	if wire:
		wire.close()
		wire = null
	host = null
	changed.emit()

func _hear() -> void:
	if not _ear:
		return
	var now := Time.get_ticks_msec() / 1000.0
	if not _ear.is_bound():
		# Another copy of the game on this computer may be listening. Ask again now and then.
		if now < _ear_retry:
			return
		_ear_retry = now + 1.0
		if _ear.bind(Wire.BEACON, _ear_at) != OK:
			return
	var news := false
	while _ear.get_available_packet_count() > 0:
		var b := _ear.get_packet()
		var from := _ear.get_packet_ip()
		if b.size() > 600:
			continue
		var json := JSON.new()
		if json.parse(b.get_string_from_utf8()) != OK or not json.data is Dictionary or json.data.get("game") != "BROWNOUT":
			continue
		news = news or not found.has(from)
		found[from] = {name = TownBook.clean_name(json.data.get("name")), mode = str(json.data.get("mode", "")).left(12), proto = int(json.data.get("proto", 0)), port = clampi(int(json.data.get("port", Wire.PORT)), 1024, 65535), at = now}
	for k: String in found.keys():
		if now - float(found[k].at) > 4.0:
			found.erase(k)
			news = true
	if news and state in [State.IDLE, State.FAILED]:
		changed.emit()

func leave() -> void:
	if wire:
		if host:
			wire.send(host, Wire.LEAVE, {})
			host.peer_disconnect_later()
		wire.poll()
		wire.close()
		wire = null
	if _ear:
		_ear.close()
		_ear = null
	host = null
	state = State.IDLE
