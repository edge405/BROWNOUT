class_name WatchBook
extends RefCounted
## What the watch remembers: best results per night and level, the endless table, and which nights are open.

const TOP := 10

var best := {}                 ## "night/level" to {score, rank, t, lamp}
var endless := {}              ## level to a list of {score, waves, t}, best first
var won: Array = []            ## Nights won at any level.
var level := "tanod"           ## Last level chosen.
var night := 0                 ## Last night chosen.
var calling := ""              ## Last calling chosen.
var tries := 0
var _file := ""

func _init(file: String) -> void:
	_file = file
	if not FileAccess.file_exists(file):
		return
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not d is Dictionary:
		push_warning("Watch records unreadable; keeping a copy and starting fresh")
		DirAccess.copy_absolute(file, file + ".bad")
		return
	if d.get("best") is Dictionary:
		for k: String in d.best:
			var r: Variant = d.best[k]
			if r is Dictionary and r.get("score") is float and r.score >= 0.0 and r.score < 50000.0 and r.get("rank") is String and r.get("t") is float:
				best[k] = {score = int(r.score), rank = String(r.rank).left(1), t = r.t, lamp = int(r.get("lamp", 0))}
	if d.get("endless") is Dictionary:
		for k: String in d.endless:
			if k in WatchNights.LEVELS and d.endless[k] is Array:
				endless[k] = (d.endless[k] as Array).filter(func(r: Variant) -> bool: return r is Dictionary and r.get("score") is float and r.get("waves") is float and r.get("t") is float).slice(0, TOP)
	if d.get("won") is Array:
		won = (d.won as Array).filter(func(x: Variant) -> bool: return x is String)
	if d.get("level") in WatchNights.LEVELS:
		level = d.level
	if d.get("night") is float and is_open(int(d.night)):
		night = int(d.night)
	if not won.is_empty() and d.get("calling") is String and Armory.CALLINGS.has(d.calling):
		calling = d.calling
	tries = int(d.tries) if d.get("tries") is float else 0

func save() -> void:
	var f := FileAccess.open(_file + ".tmp", FileAccess.WRITE)
	if not f:
		push_warning("Could not save the watch records")
		return
	f.store_string(JSON.stringify({version = 1, best = best, endless = endless, won = won, level = level, night = night, calling = calling, tries = tries}))
	f.close()
	DirAccess.rename_absolute(_file + ".tmp", _file)

## A night opens when the one before it has been won, at any level.
func is_open(which: int) -> bool:
	return which == 0 or which > 0 and which < WatchNights.NIGHTS.size() and WatchNights.NIGHTS[which - 1].id in won

static func key(night: int, level_: String) -> String:
	return "%s/%s" % [WatchNights.NIGHTS[night].id, level_]

func top(night: int, level_: String) -> Dictionary:
	return best.get(key(night, level_), {})

func endless_top(level_: String) -> int:
	return int(endless[level_][0].score) if endless.get(level_, []).size() else 0

## Files a night without a morning. Returns the same as `file`, and its place in the ten best, or 0.
func file_endless(r: Dictionary) -> Dictionary:
	tries += 1
	var list: Array = endless.get(r.level, [])
	var before := endless_top(r.level)
	var row := {score = float(r.score), waves = float(r.nests), t = float(r.t)}
	var place := 1
	for o: Dictionary in list:
		if o.score >= row.score:
			place += 1
	if r.score > 0 and place <= TOP:
		list.insert(place - 1, row)
		endless[r.level] = list.slice(0, TOP)
	else:
		place = 0
	save()
	return {best = r.score > before, before = before, place = place}

## Files a finished night. Returns {best: is it the best so far, before: the best until now}.
func file(r: Dictionary) -> Dictionary:
	tries += 1
	var k := key(r.night, r.level)
	var before := int(best.get(k, {}).get("score", 0))
	var better: bool = r.won and r.score > before
	if r.won and not WatchNights.NIGHTS[r.night].id in won:
		won.append(WatchNights.NIGHTS[r.night].id)
		if is_open(r.night + 1):
			night = r.night + 1
	if better:
		best[k] = {score = r.score, rank = r.rank, t = r.t, lamp = int(r.lamp)}
	save()
	return {best = better, before = before}
