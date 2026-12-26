class_name TownTape
extends RefCounted
## The proof behind a score: the seed, what was bought, and every key press. A record is accepted only when
## playing it again gives the same result, so a score cannot be typed in. The same check works for friends'
## files and could run on a server.

const VERSION := 1
const MAX_NIGHT := 30 * 60 * 12 * Cmd.SIZE   ## No night lasts twelve minutes.
const MAX_NIGHTS := 6
const CHUNK := 120                           ## Ticks between looks at the clock.

static var _plain := RegEx.create_from_string("^[A-Za-z0-9+/]+={0,2}$")

static func squeeze(tape: PackedByteArray) -> String:
	return Marshalls.raw_to_base64(tape.compress(FileAccess.COMPRESSION_DEFLATE))

static func unsqueeze(text: String) -> PackedByteArray:
	if text.length() >= 4000000 or text.length() % 4 != 0 or _plain.search(text) == null:
		return PackedByteArray()
	var raw := Marshalls.base64_to_raw(text)
	return raw.decompress_dynamic(MAX_NIGHT, FileAccess.COMPRESSION_DEFLATE) if not raw.is_empty() else raw

## `nights`: [{buys: [ids], tape: String}], in order.
static func record(run: TownRun, nights: Array, result: String, who: String) -> Dictionary:
	var r := {version = VERSION, rules = TownScore.VERSION, mode = run.mode, seed = run.run_seed, mods = run.mods, custom = run.custom, who = who, score = run.score(), result = result,
		night = nights.size(), seconds = snappedf(run.clock, 0.1), streak = run.acc.best_streak, nights = nights}
	return JSON.parse_string(JSON.stringify(r, "", true, true))

## Quick look at a record's shape. The real proof is a Check. A record filed here under older rules was
## proven then: it keeps its place on the board, but cannot be played again.
static func malformed(r: Variant, older_too := false) -> String:
	if not r is Dictionary:
		return "not a record"
	for key: String in ["version", "rules", "mode", "seed", "mods", "custom", "who", "score", "result", "nights"]:
		if not r.has(key):
			return "missing " + key
	if not (r.version is float or r.version is int) or not (r.rules is float or r.rules is int) or int(r.version) != VERSION or int(r.rules) != TownScore.VERSION and not (older_too and int(r.rules) in range(1, TownScore.VERSION)):
		return "made by another version"
	if not r.mode is String or not r.mode in ["town", "nightmare", "seeded"]:
		return "unknown mode"
	if not (r.score is float or r.score is int) or not (r.seed is float or r.seed is int) or not r.who is String or not r.result is String:
		return "wrong types"
	if not r.mods is Array or r.mods.any(func(m: Variant) -> bool: return not m is String or not Modifiers.ALL.has(m)) or r.mods.size() > Modifiers.ALL.size():
		return "unknown modifier"
	for m: String in r.mods:
		if r.mods.count(m) > 1:
			return "modifier used twice"
	if not r.custom is Dictionary or r.custom.values().any(func(v: Variant) -> bool: return not (v is float or v is int)):
		return "wrong nightmare"
	if not r.nights is Array or r.nights.is_empty() or r.nights.size() > (MAX_NIGHTS if r.mode == "town" else 1):
		return "wrong number of nights"
	for n: Variant in r.nights:
		if not n is Dictionary or not n.get("tape") is String or not n.get("buys") is Array or n.buys.any(func(b: Variant) -> bool: return not b is String):
			return "damaged night"
	return ""

## Plays a record again a little at a time, so a menu can stay responsive meanwhile.
class Check extends RefCounted:
	var reason := ""         ## Why it was refused.
	var done := false
	var run: TownRun
	var stop_before := -1    ## Set to a night index to stop at its opening, for watching it.
	var _r: Dictionary
	var _night := 0
	var _sim: TownSim
	var _tape := PackedByteArray()
	var _at := 0
	var _total := 1
	var _read := 0

	func _init(record: Dictionary, stop := -1) -> void:
		_r = record
		stop_before = stop
		reason = TownTape.malformed(record)
		if reason != "":
			done = true
			return
		run = TownRun.begin(String(_r.mode), int(_r.seed), _r.mods, _r.custom)
		_total = _r.nights.size() if stop < 0 else maxi(stop, 1)

	func progress() -> float:
		return clampf((_night + (float(_at) / maxf(1.0, _tape.size()) if _sim else 0.0)) / _total, 0.0, 1.0)

	func work(milliseconds: float) -> bool:
		var until := Time.get_ticks_usec() + int(milliseconds * 1000.0)
		while not done and Time.get_ticks_usec() < until:
			_some()
		return done

	func finish() -> String:
		while not done:
			_some()
		return reason

	func _refuse(why: String) -> void:
		reason = why
		done = true

	func _some() -> void:
		if not _sim:
			for id: String in _r.nights[_night].buys:
				if _r.mode != "town" or not run.buy(id):
					_refuse("bought what it could not afford")
					return
			run = run.settled()
			_tape = TownTape.unsqueeze(_r.nights[_night].tape)
			if _night == stop_before:
				done = true
				return
			if _tape.is_empty() or _tape.size() % Cmd.SIZE != 0:
				_refuse("damaged tape")
				return
			_sim = TownSim.new(run, [1])
			_at = 0
		for i in CHUNK:
			if _at >= _tape.size():
				break
			if _sim.ending != "":
				_refuse("tape runs past the end")
				return
			_sim.step({1: _tape.slice(_at, _at + Cmd.SIZE)})
			_sim.events.clear()
			_at += Cmd.SIZE
		if _at < _tape.size():
			return
		if _sim.ending == "":
			_refuse("the night was not finished")
			return
		var over := run.morning(_sim.ending)
		_sim = null
		_night += 1
		if over == "" and _night < _r.nights.size():
			return
		if over == "" or _night < _r.nights.size():
			_refuse("the run did not end there")
		elif TownStory.ending_id(over) != _r.result:
			_refuse("it ended another way")
		elif run.score() != int(_r.score):
			_refuse("the score is wrong")
		else:
			done = true
