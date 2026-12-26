class_name WatchRace
extends WatchLink
## Two villages, the same night. Each game plays its own battle; only how it stands crosses the network, and every nest
## you break sends a pack to the other side. First to kill the widow wins; whoever loses the lamp loses.

const NEWS := 0.2
const PATIENCE := 20.0       ## Seconds a rival who dropped out may take to return.

var battle: Battle
var rival := {nests = 0, lamp = 100.0, hp = 100.0, boss = -1.0, over = "", t = 0.0}
var here := true
var gone_for := 0.0
var _in := 0.0
var _told := ""

func _init(b: Battle) -> void:
	battle = b

func step(ask: Callable) -> bool:
	battle.step({1: ask.call(battle, battle.fighters[1])})
	for e: Dictionary in battle.events:
		if e.k == "nest_dead":
			send.call(Wire.EVENTS, ["pack", battle.tally.nests, 0])
	_in -= Battle.TICK
	if _in <= 0.0 or battle.over != _told:
		_in = NEWS
		_told = battle.over
		send.call(Wire.EVENTS if battle.over != "" else Wire.SNAP, ["news", battle.tally.nests, {lamp = battle.lamp, hp = (battle.fighters[1] as Fighter).hp, boss = battle.boss.hp / battle.boss.most if battle.boss else -1.0, over = battle.over, t = battle.t}])
	gone_for = 0.0 if here else gone_for + Battle.TICK
	if battle.over == "" and (rival.over != "" or gone_for > PATIENCE):
		battle.concede("behind" if rival.over == "won" else "ahead")
	return true

func hear(kind: int, d: Variant) -> bool:
	if not kind in [Wire.SNAP, Wire.EVENTS] or not d is Array or d.size() != 3 or not d[0] is String or not d[1] is int:
		return false
	if d[0] == "pack":
		battle.director.sent = mini(battle.director.sent + 1, 3)
		return true
	if d[0] != "news" or not d[2] is Dictionary:
		return false
	for k: String in ["lamp", "hp", "boss", "t"]:
		if not d[2].get(k) is float or not is_finite(d[2][k]):
			return false
	if not d[2].get("over") is String:
		return false
	if rival.over == "":
		rival = {nests = clampi(d[1], 0, 9), lamp = clampf(d[2].lamp, 0.0, 100.0), hp = d[2].hp, boss = d[2].boss, over = d[2].over, t = d[2].t}
	return true

## Did this side win? The earlier end counts when both ended before the news arrived.
func won() -> bool:
	match battle.over:
		"won": return not (rival.over == "won" and rival.t < battle.t)
		"dark": return rival.over == "dark" and rival.t < battle.t
	return battle.over == "ahead"

func guest_gone() -> void:
	here = false

func guest_back() -> Dictionary:
	here = true
	return {}

func trouble() -> String:
	return "" if here else "LAN_WAITING"

func close() -> void:
	battle = null
