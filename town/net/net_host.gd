class_name NetHost
extends RefCounted
## The machine that keeps the truth. One seat for a guest, who may drop out and come back with their token.

signal changed               ## Somebody came, left or became ready.

const STRIKES := 12

var wire := Wire.new()
var guest: ENetPacketPeer
var guest_name := ""
var guest_look := 1
var session: RefCounted      ## A HostSession, or a WatchLink when the watch is shared.
var note := ""
var _token := ""
var _strikes := 0
var _beacon: PacketPeerUDP
var _beacon_in := 0.0
var _card := {}
var _brief := {}
var _quick := false          ## The guest is playing, so silence means they are gone.

func open(card: Dictionary, address := "*", port := Wire.PORT) -> String:
	if wire.listen(address, port, 4) != OK:
		return Lang.t("Could not open port %d. Is another game already hosting here?") % port
	_token = Crypto.new().generate_random_bytes(12).hex_encode()
	_card = {game = "BROWNOUT", proto = Wire.PROTO, port = port}
	_card.merge(card)
	_beacon = PacketPeerUDP.new()
	_beacon.set_broadcast_enabled(true)
	if address != "*":
		_beacon.bind(0, address)
	_beacon.set_dest_address("127.0.0.1" if address != "*" else "255.255.255.255", Wire.BEACON)
	return ""

func here() -> bool:
	return guest != null

func set_card(card: Dictionary) -> void:
	_card.merge(card, true)
	if guest:
		wire.send(guest, Wire.LOBBY, _card)

func start(with: RefCounted, brief: Dictionary) -> void:
	session = with
	if session is WatchLink:
		session.send = func(kind: int, data: Variant) -> void: wire.send(guest, kind, data)
	else:
		session.net = self
	_brief = brief
	_quick = false
	wire.send(guest, Wire.START, brief)
	wire.conn.flush()          # before this machine is busy loading

func over(result: Dictionary) -> void:
	wire.send(guest, Wire.OVER, result)
	_quick = false
	Wire.patient(guest, true)
	session = null

func poll(delta: float) -> void:
	_beacon_in -= delta
	if _beacon_in <= 0.0 and _beacon and not guest and not session:
		_beacon_in = 1.0
		_beacon.put_packet(JSON.stringify(_card).to_utf8_buffer())
	for e: Array in wire.poll():
		var p: ENetPacketPeer = e[1]
		match e[0]:
			"out":
				if p == guest:
					_lost()
			"bad":
				_strike(p)
			"msg":
				if p == guest:
					_from_guest(e[2], e[3])
				elif e[2] == Wire.HELLO:
					_greet(p, e[3])

func _strike(p: ENetPacketPeer) -> void:
	if p != guest:
		p.peer_disconnect_later()
		return
	_strikes += 1
	if _strikes >= STRIKES:
		guest.peer_disconnect_later()
		_lost()

func _greet(p: ENetPacketPeer, d: Variant) -> void:
	var why := ""
	if not d is Dictionary or not d.get("proto") is int or not d.get("name") is String or not d.get("look") is int:
		why = "That was not a BROWNOUT greeting."
	elif d.proto != Wire.PROTO:
		why = "The two games are different versions."
	elif guest:
		why = "Somebody is already playing there."
	elif session and str(d.get("token", "")) != _token:
		why = "A night is under way. Wait for the morning."
	if why != "":
		wire.send(p, Wire.REFUSE, {why = why})
		p.peer_disconnect_later()
		return
	guest = p
	_quick = false
	_strikes = 0
	guest_name = TownBook.clean_name(d.name)
	guest_look = clampi(d.look, 0, MateBody.COATS.size() - 1)
	wire.send(guest, Wire.WELCOME, {token = _token, card = _card, night = session != null})
	if session:
		var fresh: Variant = session.guest_back()
		if fresh is Dictionary:
			_brief.merge(fresh, true)
		wire.send(guest, Wire.START, _brief)
	changed.emit()

func _from_guest(kind: int, d: Variant) -> void:
	if not session and kind in [Wire.CMDS, Wire.SNAP, Wire.EVENTS]:
		return          # the last words of a night that is over
	if session and not _quick and kind == (Wire.EVENTS if session is WatchRace else Wire.CMDS):
		_quick = true
		Wire.patient(guest, false)
	if session is WatchLink and kind in [Wire.CMDS, Wire.SNAP, Wire.EVENTS]:
		if not session.hear(kind, d):
			_strike(guest)
		return
	match kind:
		Wire.CMDS:
			# [first sequence number, all commands end to end]
			if session and d is Array and d.size() == 2 and d[0] is int and d[1] is PackedByteArray and d[1].size() % Cmd.SIZE == 0 and d[1].size() <= Cmd.SIZE * 16:
				session.guest_cmds(d[0], d[1])
			elif session:
				_strike(guest)
		Wire.LEAVE:
			guest.peer_disconnect_later()
			_lost()
		_:
			_strike(guest)

func _lost() -> void:
	guest = null
	if session:
		session.guest_gone()
	changed.emit()

func close() -> void:
	if guest:
		guest.peer_disconnect_now()
	if _beacon:
		_beacon.close()
	wire.close()
