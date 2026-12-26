extends Node
## Autoload "Profile". Records, achievements and the run checkpoint, stored as JSON.

signal unlocked(id: String)

const ACHIEVEMENTS := {
	"unang_umaga": ["Unang Umaga", "See the dawn of the first night."],
	"limang_gabi": ["Limang Gabi", "Survive all five nights."],
	"malinis": ["Malinis ang Kamay", "Finish a night without a mistake."],
	"matalas": ["Matalas ang Mata", "Refuse an impostor within 6 seconds of its arrival."],
	"sunod_sunod": ["Sunod-sunod", "Reach a streak of 10."],
	"apat_na_bilin": ["Apat na Bilin", "Catch all four kinds of impostor in one run."],
	"asin": ["Asin sa Bubong", "Stop the Tiktik with salt."],
	"walang_hinga": ["Walang Hinga", "Hide while it hunts, and live."],
	"madilim": ["Sanay sa Dilim", "Finish a night from the second onward without the generator."],
	"walang_iniwan": ["Walang Iniwan", "Finish the story without turning a neighbour away."],
	"lampas": ["Lampas Hatinggabi", "Survive five waves of Walang Umaga."],
	"hamon": ["Hamon ng Araw", "Finish a daily challenge."],
}

var data := {best = {}, daily = {}, achievements = [], endings = [], run = null, nights = 0}

func _enter_tree() -> void:
	load_file()

func path() -> String:
	return "user://%sprofile.json" % Settings.profile

func load_file() -> void:
	data = {best = {}, daily = {}, achievements = [], endings = [], run = null, nights = 0}
	if not FileAccess.file_exists(path()):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path()))
	if not parsed is Dictionary:
		push_warning("Profile unreadable; keeping a copy and starting fresh")
		DirAccess.copy_absolute(path(), path() + ".bad")
		return
	for key: String in data:
		if parsed.has(key) and (key == "run" or typeof(parsed[key]) == typeof(data[key]) or key == "nights"):
			data[key] = parsed[key]
	# Drop records that do not replay to their stated score.
	for board: String in ["best", "daily"]:
		for key: String in data[board].keys():
			if not data[board][key] is Dictionary or Scoring.reject_reason(data[board][key]) != "":
				data[board].erase(key)
	if data.run != null and not (data.run is Dictionary and data.run.has_all(["mode", "seed", "mods", "night", "candles", "pesos", "lost", "boons", "log", "clock", "fails", "reads"])):
		data.run = null

func save_file() -> void:
	# Write beside, then swap, so a crash cannot leave half a file.
	var tmp := path() + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if not f:
		push_warning("Could not save profile")
		return
	f.store_string(JSON.stringify(data))
	f.close()
	DirAccess.rename_absolute(tmp, path())

static func board_key(mode: String, mods: Array) -> String:
	return mode + ("+" + "+".join(mods) if not mods.is_empty() else "")

func best_score(mode: String, mods: Array = []) -> int:
	return int(data.best.get(board_key(mode, mods), {}).get("score", 0))

## Returns {new_best, previous, official}. A daily's first attempt is the official one.
func submit(record: Dictionary) -> Dictionary:
	if Scoring.reject_reason(record) != "":
		return {new_best = false, previous = 0, official = false}
	var out := {new_best = false, previous = 0, official = false}
	if record.mode == "daily":
		var day := str(int(record.seed)) + "/" + board_key("daily", record.mods)
		if not data.daily.has(day):
			data.daily[day] = record
			out.official = true
			while data.daily.size() > 14:
				data.daily.erase(data.daily.keys()[0])
	var key := board_key(record.mode, record.mods)
	out.previous = best_score(record.mode, record.mods)
	if int(record.score) > out.previous:
		data.best[key] = record
		out.new_best = true
	save_file()
	return out

func daily_official(day_seed: int, mods: Array = []) -> int:
	return int(data.daily.get(str(day_seed) + "/" + board_key("daily", mods), {}).get("score", -1))

func unlock(id: String) -> void:
	if id in data.achievements:
		return
	data.achievements.append(id)
	save_file()
	unlocked.emit(id)

func add_ending(id: String) -> void:
	if not id in data.endings:
		data.endings.append(id)
		save_file()

func checkpoint(run: RunState) -> void:
	data.run = run.to_dict() if run else null
	save_file()
