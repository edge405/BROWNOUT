class_name WatchCoach
extends RefCounted
## Teaches by watching. Each lesson appears when it is useful, stays until it is done, and is never given twice.

var night: WatchNight
var _met := {}
var _done := {}
var _now := ""
var _t := 0.0
var _rest := 0.0

## [id, keys, when it helps, when it is learned, longest seconds on screen]
var _lessons: Array = [
	["COACH_MOVE", ["forward", "left", "back", "right"], func() -> bool: return true, func() -> bool: return _far > 5.0, 30.0],
	["COACH_HEAL", ["heal"], func() -> bool: return night.me.hp < 45.0 and night.me.flasks > 0, func() -> bool: return night.me.act == "drink" or night.me.hp > 80.0, 12.0],
	["COACH_RED", ["dodge"], func() -> bool: return _met.has("red"), func() -> bool: return _n("dodges") >= 2, 14.0],
	["COACH_GUARD", ["guard"], func() -> bool: return _met.has("white"), func() -> bool: return _n("blocks") + _n("parries") >= 2, 16.0],
	["COACH_GHOST", ["torch"], func() -> bool: return _met.has("ghost"), func() -> bool: return _lit_ghost(), 14.0],
	["COACH_OPEN", ["hit"], func() -> bool: return _met.has("open"), func() -> bool: return _n("crits") >= 1, 8.0],
	["COACH_HALF", ["salt"], func() -> bool: return _met.has("half"), func() -> bool: return night.battle.tally.half, 16.0],
	["COACH_AIR", ["slot2", "hit"], func() -> bool: return night.battle.boss != null and night.battle.boss.y > 2.5 and _met.has("half"), func() -> bool: return _n("hits") >= 2, 14.0],
	["COACH_PIT", ["dodge"], func() -> bool: return _met.has("pit"), func() -> bool: return false, 7.0],
	["COACH_SANTELMO", ["guard"], func() -> bool: return _met.has("santelmo"), func() -> bool: return _seen.has("returned"), 14.0],
	["COACH_DOLLS", [], func() -> bool: return _met.has("dolls"), func() -> bool: return not night.battle.boss is Weaver or (night.battle.boss as Weaver).dolls < 2, 16.0],
	["COACH_STAFF", ["hit"], func() -> bool: return _met.has("staff"), func() -> bool: return not night.battle.boss is Weaver, 12.0],
	["COACH_LIES", ["torch"], func() -> bool: return _met.has("lies"), func() -> bool: return not night.battle.boss is Weaver or (night.battle.boss as Weaver).stage == 3, 14.0],
	["COACH_POTS", ["act"], func() -> bool: return _met.has("pots") and _up(), func() -> bool: return _met.has("belly"), 18.0],
	["COACH_BELLY", ["hit"], func() -> bool: return _met.has("belly") and not _up(), func() -> bool: return not night.battle.boss is Serpent, 12.0],
	["COACH_SIGBIN", ["guard"], func() -> bool: return _met.has("sigbin"), func() -> bool: return int(night.battle.tally.killed.get("sigbin", 0)) > 0, 12.0],
	["COACH_SEARCH", ["act"], func() -> bool: return _far > 5.0, func() -> bool: return _seen.has("got"), 40.0],
	["COACH_HIT", ["hit"], func() -> bool: return _seen.has("got"), func() -> bool: return _n("swings") >= 3, 14.0],
	["COACH_BUILD", ["build"], func() -> bool: return night.battle.phase == "dusk" and int(night.me.stuff.kahoy) >= 3 and _n("swings") > 0, func() -> bool: return _seen.has("built"), 24.0],
	["COACH_READY", ["act"], func() -> bool: return night.battle.phase == "dusk" and _seen.has("built"), func() -> bool: return night.battle.phase != "dusk", 60.0],
	["COACH_NEST", ["fire", "salt"], func() -> bool: return _met.has("nest"), func() -> bool: return night.battle.tally.nests > 0, 14.0],
	["COACH_HEAVY", ["hit"], func() -> bool: return _n("parries") + _n("blocks") > 1 and _n("swings") > 14, func() -> bool: return _seen.has("heavy"), 12.0],
	["COACH_PARRY", ["guard"], func() -> bool: return _n("blocks") >= 2, func() -> bool: return _n("parries") >= 1, 18.0],
	["COACH_WINDED", [], func() -> bool: return _met.has("winded"), func() -> bool: return false, 7.0],
	["COACH_OIL", ["act"], func() -> bool: return night.battle.lamp < 55.0 and int(night.me.stuff.gas) > 0 and night.battle.phase != "dusk", func() -> bool: return _seen.has("oil"), 14.0],
	["COACH_BENCH", ["act"], func() -> bool: return night.battle.phase != "dusk" and int(night.me.stuff.bakal) >= 3 and night.me.pos.distance_to(Field.BENCH) < 12.0, func() -> bool: return _seen.has("bench"), 14.0],
]
var _far := 0.0
var _seen := {}
var _from := Vector2.INF

func _n(what: String) -> int:
	return int(night.me.tally[what])

func _up() -> bool:
	return night.battle.boss is Serpent and (night.battle.boss as Serpent).up

func _lit_ghost() -> bool:
	for b in night.battle.beasts:
		if b.kind == "multo" and b.lit > 0.0:
			return true
	return false

func meet(what: String) -> void:
	_met[what] = true

func done(what: String) -> void:
	_seen[what] = true

func saw(e: Dictionary, mine: bool) -> void:
	if mine or e.k in ["built", "oil", "bench"]:
		_seen[e.k] = true
		if e.k == "swing" and e.d.move == "heavy":
			_seen["heavy"] = true

func update(delta: float) -> void:
	var at := night.me.pos
	if _from != Vector2.INF:
		_far += minf(at.distance_to(_from), 0.5)
	_from = at
	_rest = maxf(0.0, _rest - delta)
	if not Settings.values.hints or night.ending or not night.me.alive() or night.eye.auto.is_valid():
		night.hud.coach("")
		return
	if _now != "":
		_t += delta
		var l: Array = _find(_now)
		if (l[3] as Callable).call() or _t > l[4]:
			_done[_now] = true
			_now = ""
			_rest = 0.8
			night.hud.coach("")
			return
	# Something urgent may take the place of something that can wait.
	for l: Array in _lessons:
		if l[0] == _now:
			break
		if not _done.has(l[0]) and (l[2] as Callable).call() and not (l[3] as Callable).call():
			if _now == "" and _rest > 0.0:
				return
			_now = l[0]
			_t = 0.0
			break
	if _now != "":
		night.hud.coach(_now, _find(_now)[1], {run = Controls.cap("run")} if _now == "COACH_MOVE" else {})

func _find(id: String) -> Array:
	for l: Array in _lessons:
		if l[0] == id:
			return l
	return []
