class_name HostSession
extends LocalSession
## A shared night on the machine that owns it. The guest's keys arrive as commands, one is spent per tick, and
## what the guest may see goes back. Late keys are repeated, extra ones wait or merge, so nobody moves faster
## by sending more.

const EVERY := 2             ## Ticks between snapshots: fifteen a second.
const PATIENCE := 25.0       ## Seconds an abandoned match waits.
const HEARD := 14.0          ## Quiet changes of shape are not told to anyone farther off.
const ROOM := 8              ## Commands kept waiting before old ones are merged away.

var net: NetHost
var guest_id := 2
var guest_away := 0.0        ## Seconds since they dropped out.
var _queue: Array[PackedByteArray] = []
var _newest := 0             ## Highest sequence number received.
var _spent := 0              ## Highest sequence number used.
var _held := PackedByteArray()
var _out: Array = []
var bytes_out := 0

func _init(run: TownRun, players: Array, hunter_id: int, who: int, names: Dictionary, looks: Dictionary) -> void:
	super(run, players, hunter_id, who)
	guest_id = 3 - who
	for id: int in sim.keepers:
		sim.keepers[id].name = names[id]
		sim.keepers[id].look = looks[id]
	now = Snapshot.make(sim, me)
	before = now

func pausable() -> bool:
	return false

func trouble() -> String:
	return "Nawala si %s. Hinihintay...|Your partner dropped out. They can come back." % net.guest_name if guest_away > 0.0 else ""

func guest_cmds(first: int, all: PackedByteArray) -> void:
	for i in all.size() / Cmd.SIZE:
		var n := first + i
		if n > _newest and n < _newest + 600:
			_newest = n
			_queue.append(all.slice(i * Cmd.SIZE, (i + 1) * Cmd.SIZE))
	while _queue.size() > ROOM:
		# Their clock runs ahead of ours. Fold the oldest into the next without losing a press.
		var old: PackedByteArray = _queue.pop_front()
		_queue[0].encode_u16(0, _queue[0].decode_u16(0) | old.decode_u16(0) & Cmd.EDGES)

func guest_gone() -> void:
	guest_away = 0.001
	_seat(true)

func guest_back() -> void:
	guest_away = 0.0
	_queue.clear()
	_newest = 0
	_spent = 0
	_held = PackedByteArray()
	_seat(false)

func _seat(empty: bool) -> void:
	if sim.keepers.has(guest_id):
		var k: Keeper = sim.keepers[guest_id]
		k.gone = empty
		k.vel = Vector2.ZERO
		if empty and k.down > 0.0:
			k.down = minf(k.down, 0.1)
		if not empty:
			k.safe = maxf(k.safe, 4.0)
	var here := sim.keepers.values().filter(func(k: Keeper) -> bool: return not k.gone).size()
	for k: Keeper in sim.keepers.values():
		k.alone = here < 2

func _gather(mine: PackedByteArray) -> Dictionary:
	if guest_away > 0.0:
		guest_away += TownSim.TICK
		if sim.hunter and guest_away > PATIENCE:
			failed = "Umalis ang kalaban."
		return {me: mine}
	if not _queue.is_empty():
		_held = _queue.pop_front()
		_spent = _newest - _queue.size()
		return {me: mine, guest_id: _held}
	_held = Cmd.repeat(_held) if not _held.is_empty() else _held
	return {me: mine, guest_id: _held}

func _stepped() -> void:
	for e in sim.events:
		if (e.to < 0 or e.to == guest_id) and not _secret(e):
			_out.append([sim.ticks, e.k, e.x, e.z, e.d])
	if not net or not net.guest or guest_away > 0.0:
		_out.clear()
		return
	if sim.ticks % EVERY == 0 or sim.ending != "":
		net.wire.send(net.guest, Wire.SNAP, [_spent, Snapshot.make(sim, guest_id)])
	if not _out.is_empty():
		net.wire.send(net.guest, Wire.EVENTS, _out)
		_out = []
	if sim.ending != "":
		net.over(result_for_guest())

func _secret(e: Dictionary) -> bool:
	return e.k == "shift" and sim.keepers.has(guest_id) and (sim.keepers[guest_id] as Keeper).pos.distance_to(Vector2(e.x, e.z)) > HEARD

## The guest's own ending page. Trails show both sides, now that nothing is secret.
func result_for_guest() -> Dictionary:
	var r := result()
	r.erase("tape")
	r.erase("opening")
	r.erase("digest")
	r.score = sim.run.score()
	r.candles = sim.run.candles
	return r
