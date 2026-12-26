class_name WatchPeer
extends WatchLink
## Two games play the same battle at the same time. Only what each player asks for crosses the network, a moment ahead
## of use, and a tick is played when both have it. Player 1 is the host. When the two no longer agree, or somebody
## comes back, the host sends its whole battle and the guest goes on from there.

const LEAD := 3              ## Ticks between asking and doing. Long enough for a local network.
const BUNDLE := 24           ## Most ticks sent again in one packet, until the other side has them.
const CHECK := 60            ## Ticks between comparisons.
const KEEP := 900

var battle: Battle
var mine := 1
var tick := 0                ## The next tick to play.
var stalled := 0.0           ## Seconds without word from the other side.
var resyncs := 0
var alone := false           ## The other one is gone for now; the host plays on.
var _made := {}
var _theirs := {}
var _next := 0               ## The first tick not yet asked for.
var _had := 0                ## The first tick of ours the other side does not have yet.
var _marks := {}
var _said := {}              ## Marks of a guest who is a moment ahead of us.
var _gone: Fighter
var _last := 0

func _init(b: Battle, me: int) -> void:
	battle = b
	mine = me
	_open(0)

func _open(at: int) -> void:
	tick = at
	_made.clear()
	_theirs.clear()
	for i in LEAD:
		_made[at + i] = []
		_theirs[at + i] = []
	_next = at + LEAD
	_had = at
	_marks.clear()
	_said.clear()

static func pack(c: Intent) -> Array:
	return [c.bits, c.yaw, c.pitch, c.move.x, c.move.y, c.weapon, c.orders]

## Anything a stranger could send becomes a legal request or none at all.
static func unpack(a: Variant) -> Intent:
	var c := Intent.new()
	if not a is Array or a.size() != 7 or not a[0] is int or not a[5] is String or not a[6] is Array:
		return c
	for i in range(1, 5):
		if not a[i] is float or not is_finite(a[i]):
			return c
	c.bits = a[0] & 511
	c.yaw = wrapf(a[1], -PI, PI)
	c.pitch = clampf(a[2], -1.5, 1.5)
	c.move = Vector2(a[3], a[4]).limit_length(1.0)
	c.weapon = a[5]
	for o: Variant in a[6].slice(0, 4):
		if o is Array and ((o.size() == 5 and o[0] is String and o[0] == "build" and o[1] is String and Armory.BUILDS.has(o[1]) and [2, 3, 4].all(func(i: int) -> bool: return o[i] is float and is_finite(o[i]) and absf(o[i]) < 1000.0)) or (o.size() == 2 and o[0] is String and o[0] in ["bench", "charm", "calling"] and o[1] is String)):
			c.orders.append(o)
	return c

## Plays one tick if it can. False means: wait.
func step(ask: Callable) -> bool:
	while _next <= tick + LEAD:
		_made[_next] = pack(ask.call(battle, battle.fighters[mine]))
		_next += 1
	_send()
	if not alone and not _theirs.has(tick):
		stalled += (Time.get_ticks_msec() - _last) / 1000.0 if _last else 0.0
		_last = Time.get_ticks_msec()
		return false
	stalled = 0.0
	_last = Time.get_ticks_msec()
	_play()
	if tick % CHECK == 0:
		_marks[tick] = BattleState.mark(battle)
		if mine != 1:
			send.call(Wire.EVENTS, ["mark", tick, _marks[tick]])
		_compare(tick)
	for old: Dictionary in [_made, _theirs, _marks, _said]:
		old.erase(tick - KEEP)
	return true

func _play() -> void:
	var asks := {mine: unpack(_made[tick])}
	if not alone:
		asks[3 - mine] = unpack(_theirs[tick])
	battle.step(asks)
	tick += 1

## How fast to play so that neither side keeps running into the other.
func pace() -> float:
	if alone:
		return 1.0
	var ahead := 0
	while _theirs.has(tick + ahead):
		ahead += 1
	return clampf(1.0 + 0.03 * (ahead - LEAD + 1), 0.94, 1.12)

func _send() -> void:
	if alone or not send.is_valid():
		return
	var from := clampi(_had, _next - KEEP, _next)
	var list: Array = []
	for i in range(from, mini(_next, from + BUNDLE)):
		list.append(_made.get(i, []))
	var got := tick
	while _theirs.has(got):
		got += 1
	send.call(Wire.CMDS, [from, got, list])

func hear(kind: int, d: Variant) -> bool:
	if kind == Wire.CMDS:
		if not d is Array or d.size() != 3 or not d[0] is int or not d[1] is int or not d[2] is Array or d[2].size() > BUNDLE:
			return false
		_had = clampi(maxi(_had, d[1]), 0, _next)
		for i in d[2].size():
			var at: int = d[0] + i
			if at >= tick and at < tick + KEEP and not _theirs.has(at):
				_theirs[at] = d[2][i]
		return true
	if kind != Wire.EVENTS or not d is Array or d.size() != 3 or not d[0] is String or not d[1] is int:
		return false
	if d[0] == "mark" and mine == 1 and d[2] is int:
		if absi(d[1] - tick) < KEEP:
			_said[d[1]] = d[2]
			_compare(d[1])
		return true
	if d[0] == "state" and mine != 1 and d[2] is PackedByteArray:
		_agree(d[1], d[2])
		return true
	return false

func _compare(at: int) -> void:
	if not _said.has(at) or not _marks.has(at) or _said[at] == _marks[at]:
		return
	_marks.clear()
	_said.clear()
	resyncs += 1
	send.call(Wire.EVENTS, ["state", tick, BattleState.capture(battle)])

## The host's battle as it stood at that tick, then everything asked for since.
func _agree(at: int, bytes: PackedByteArray) -> void:
	var here := tick
	if at > _next or not BattleState.restore(battle, bytes):
		return
	resyncs += 1
	tick = at
	_marks.clear()
	while tick < here and _made.has(tick) and _theirs.has(tick):
		_play()
	battle.events.clear()

func trouble() -> String:
	return "LAN_WAITING" if stalled > 0.7 else ""

# --- somebody leaves, somebody returns

func away() -> bool:
	return alone

func guest_gone() -> void:
	if alone or battle.over != "":
		return
	alone = true
	_gone = battle.leave(3 - mine)

## The host makes room again. What the guest needs to go on.
func guest_back() -> Dictionary:
	if alone:
		battle.arrive(_gone)
		_gone = null
	alone = false
	_open(tick)
	return {at = tick, state = BattleState.capture(battle)}

func back(d: Dictionary) -> void:
	if d.get("at") is int and d.get("state") is PackedByteArray and BattleState.restore(battle, d.state):
		_open(d.at)
		battle.events.clear()

func close() -> void:
	battle = null
	_gone = null
