class_name ClientSession
extends Session
## A shared night on the visiting machine. Everything is drawn a moment behind the host, except your own steps,
## which are predicted with the same movement rules and corrected gently.

const LAG := 4.0             ## Ticks kept in hand against a bumpy line.
const BUNDLE := 8            ## Recent commands sent again with each packet, so a lost one costs nothing.

var net: NetGuest
var corrections := 0.0       ## Largest visible correction, for tests.
var stalls := 0
var _snaps: Array = []
var _play := -1.0
var _acc := 0.0
var _seq := 0
var _pending: Array = []     ## [sequence, Cmd]
var _pos := Vector2.ZERO
var _was := Vector2.ZERO
var _vel := Vector2.ZERO
var _slip := Vector2.ZERO    ## What is left of the last correction, fading out.
var _jump := -1
var _newest := {}
var _waiting: Array = []
var _result := {}

func _init(link: NetGuest, first: Dictionary, who: int) -> void:
	net = link
	me = who
	now = first
	before = first
	_newest = first
	_settle(first.me)

func pausable() -> bool:
	return false

func trouble() -> String:
	return "Nawala ang linya. Sinusubukan ulit...|Connection lost. Trying again..." if net.state == NetGuest.State.LOST else ""

func reset_line() -> void:
	_seq = 0
	_pending.clear()

func _settle(m: Dictionary) -> void:
	_pos = Vector2(m.x, m.z)
	_was = _pos
	_vel = Vector2(m.vx, m.vz)
	_slip = Vector2.ZERO
	_jump = m.jump
	own = _pos

func take_snap(spent: int, s: Dictionary) -> void:
	if not s.has_all(["n", "t", "me", "doors", "folk", "beings", "players"]) or not s.me.has_all(["x", "z", "vx", "vz", "jump"]):
		return
	if int(s.n) <= int(_newest.n):
		return
	_newest = s
	_snaps.append(s)
	while _snaps.size() > 30:
		_snaps.pop_front()
	_pending = _pending.filter(func(p: Array) -> bool: return p[0] > spent)
	var drawn := _pos
	var last := _was
	if int(s.me.jump) != _jump:
		_settle(s.me)
		return
	_pos = Vector2(s.me.x, s.me.z)
	_vel = Vector2(s.me.vx, s.me.vz)
	var doors := Snapshot.shut_rects(s)
	for p: Array in _pending:
		_drive(p[1], doors)
	var off := drawn - _pos
	_was = last - off
	if off.length() > 2.0:
		_slip = Vector2.ZERO
	else:
		_slip += off
		corrections = maxf(corrections, off.length())

func _drive(c: Cmd, doors: Array) -> void:
	var m: Dictionary = _newest.me
	_was = _pos
	if m.hide >= 0 or m.watch >= 0 or m.down > 0.0 or m.get("window", false) or m.get("stun", 0.0) > 0.0 or m.get("wind", -1.0) >= 0.0:
		_vel = Vector2.ZERO
		return
	var r: Array
	if m.get("hunter", false):
		r = AswangPlayer.drive(TownMap.shared(), _pos, _vel, c, m.form, m.lakas, TownSim.TICK, doors)
	else:
		r = Keeper.drive(TownMap.shared(), _pos, _vel, c, not m.winded, TownSim.TICK, doors)
	_pos = r[0]
	_vel = (_pos - _was) / TownSim.TICK if (_pos - _was).length() < (r[1] as Vector2).length() * TownSim.TICK * 0.5 else r[1]

func take_events_in(list: Array) -> void:
	for e: Variant in list:
		if e is Array and e.size() == 5 and e[1] is String and e[4] is Dictionary and _waiting.size() < 400:
			_waiting.append(e)

func ended(r: Dictionary) -> void:
	_result = r

func advance(delta: float, sample: Callable) -> void:
	net.poll(delta)
	if net.state == NetGuest.State.LOST:
		_pending.clear()
		return
	_acc = minf(_acc + delta, TownSim.TICK * 6)
	var fresh := false
	var doors := Snapshot.shut_rects(_newest)
	while _acc >= TownSim.TICK:
		_acc -= TownSim.TICK
		var c: Cmd = Cmd.unpack((sample.call() as Cmd).pack())
		_seq += 1
		_pending.append([_seq, c])
		if _pending.size() > 60:
			_pending.pop_front()
		_drive(c, doors)
		fresh = true
	if fresh and net.wire:
		var last := _pending.slice(-BUNDLE)
		var bytes := PackedByteArray()
		for p: Array in last:
			bytes.append_array((p[1] as Cmd).pack())
		net.wire.send(net.host, Wire.CMDS, [last[0][0], bytes])
	_slip *= exp(-11.0 * delta)
	own = _was.lerp(_pos, _acc / TownSim.TICK) + _slip
	own_velocity = _vel
	_play_on(delta)

func _play_on(delta: float) -> void:
	if _snaps.is_empty():
		return
	var newest: float = _newest.n
	var target := newest - (LAG if _result.is_empty() else 0.0)
	if _play < 0.0 or absf(target - _play) > 24.0:
		_play = target
		stalls += 1
	_play = minf(_play + delta / TownSim.TICK * (1.0 + clampf((target - _play) * 0.04, -0.25, 0.25)), newest)
	while _snaps.size() > 2 and float(_snaps[1].n) <= _play:
		_snaps.pop_front()
	before = _snaps[0]
	now = _snaps[1] if _snaps.size() > 1 else _snaps[0]
	alpha = clampf((_play - float(before.n)) / maxf(1.0, float(now.n) - float(before.n)), 0.0, 1.0)
	while not _waiting.is_empty() and (float(_waiting[0][0]) <= _play + 1.0 or not _result.is_empty()):
		var e: Array = _waiting.pop_front()
		events.append({k = e[1], x = float(e[2]), z = float(e[3]), d = e[4], to = -1})

func result() -> Dictionary:
	return _result
