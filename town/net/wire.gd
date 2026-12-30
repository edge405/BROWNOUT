class_name Wire
extends RefCounted
## Two machines talking on a local network: ENet with small typed messages. Nothing received is trusted.
## Only plain data is ever decoded, never objects or code.

const PROTO := 6             ## Raised whenever two versions could disagree about a night. 6: heads go down on the counter.
const PORT := 47985
const BEACON := 47986
const MAX_PACKET := 200000
enum {HELLO = 1, CMDS, LEAVE, WELCOME, LOBBY, START, SNAP, EVENTS, OVER, REFUSE}
const RELIABLE := 0          ## Channels.
const LIVE := 1

var conn := ENetConnection.new()
var sent := 0
var received := 0
var rough := {delay = 0.0, jitter = 0.0, loss = 0.0}   ## Tests make the line worse: seconds, seconds, 0..1.
var _late: Array = []
var _dice := RandomNumberGenerator.new()

func listen(address: String, port: int, seats: int) -> Error:
	return conn.create_host_bound(address, port, seats, 2)

func dial(address: String, port: int) -> ENetPacketPeer:
	# On this same computer there is no reason to open a door to the network.
	if (conn.create_host_bound("127.0.0.1", 0, 1, 2) if address == "127.0.0.1" else conn.create_host(1, 2)) != OK:
		return null
	return conn.connect_to_host(address, port, 2)

## Loading a night can silence a machine for many seconds, and that is not leaving. During play, silence is.
static func patient(peer: ENetPacketPeer, yes: bool) -> void:
	if peer and peer.get_state() == ENetPacketPeer.STATE_CONNECTED:
		if yes:
			peer.set_timeout(64, 20000, 40000)
		else:
			peer.set_timeout(8, 2500, 6000)

func send(to: ENetPacketPeer, kind: int, data: Variant) -> void:
	if not to or to.get_state() != ENetPacketPeer.STATE_CONNECTED:
		return
	var raw := var_to_bytes(data)
	var live := kind in [SNAP, CMDS]
	var out := PackedByteArray([kind])
	if raw.size() > 300:
		out.append(1)
		out.append_array(raw.compress(FileAccess.COMPRESSION_DEFLATE))
	else:
		out.append(0)
		out.append_array(raw)
	sent += out.size()
	to.send(LIVE if live else RELIABLE, out, ENetPacketPeer.FLAG_UNRELIABLE_FRAGMENT if live else ENetPacketPeer.FLAG_RELIABLE)

## [kind, data] or [] when the bytes are not a message of ours.
static func open(b: PackedByteArray) -> Array:
	if b.size() < 6 or b.size() > MAX_PACKET or b[0] < HELLO or b[0] > REFUSE or b[1] > 1:
		return []
	var raw := b.slice(2)
	if b[1] == 1:
		if raw[0] & 15 != 8 or (raw[0] << 8 | raw[1]) % 31 != 0:
			return []
		raw = raw.decompress_dynamic(MAX_PACKET * 4, FileAccess.COMPRESSION_DEFLATE)
		if raw.size() < 4:
			return []
	if not _plausible(raw):
		return []
	var data: Variant = bytes_to_var(raw)
	return [b[0], data] if data != null else []

## The decoder complains loudly about nonsense, so the outermost type and size are looked at first.
static func _plausible(raw: PackedByteArray) -> bool:
	var type := raw.decode_u32(0) & 0xffff
	if raw.size() < 8 or not type in [TYPE_ARRAY, TYPE_DICTIONARY]:
		return false
	return (raw.decode_u32(4) & 0x7fffffff) <= raw.size()

## Everything that happened since the last call: ["in"|"out"|"msg"|"bad", peer, kind, data].
func poll() -> Array:
	var out: Array = []
	while true:
		var e := conn.service(0)
		match e[0]:
			ENetConnection.EVENT_CONNECT:
				patient(e[1], true)
				out.append(["in", e[1], 0, null])
			ENetConnection.EVENT_DISCONNECT:
				out.append(["out", e[1], 0, null])
			ENetConnection.EVENT_RECEIVE:
				var p: ENetPacketPeer = e[1]
				var bytes := p.get_packet()
				received += bytes.size()
				var m := open(bytes)
				if m.is_empty():
					out.append(["bad", p, 0, null])
				elif rough.delay > 0.0:
					if m[0] in [SNAP, CMDS] and _dice.randf() < rough.loss:
						continue
					_late.append([Time.get_ticks_usec() / 1e6 + rough.delay + (_dice.randf() * rough.jitter if m[0] in [SNAP, CMDS] else 0.0), p, m[0], m[1]])
				else:
					out.append(["msg", p, m[0], m[1]])
			_:
				break
	var now := Time.get_ticks_usec() / 1e6
	for i in range(_late.size()):
		if _late[i][0] <= now:
			out.append(["msg", _late[i][1], _late[i][2], _late[i][3]])
	_late = _late.filter(func(l: Array) -> bool: return l[0] > now)
	return out

func close() -> void:
	conn.flush()
	conn.destroy()
