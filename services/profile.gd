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
	"baryo_1": ["Unang Gabi sa Baryo", "Live through a night in the barangay."],
	"baryo_6": ["Anim na Gabi", "Keep the store open for all six barangay nights."],
	"tagahatid": ["Tagahatid", "Make five deliveries in one run."],
	"kaharap": ["Kaharap", "Look at the White Lady until she fades."],
	"hindi_tumakbo": ["Hindi Tumakbo", "Stand still while the Tikbalang charges."],
	"nagtapon": ["Ang Naiwan", "Salt the half the Manananggal left behind."],
	"kumpare": ["Kumpare", "Share tobacco with the Kapre."],
	"imbestigador": ["Imbestigador", "Find all five proofs, over any number of runs."],
	"ligtas": ["Ligtas ang Lahat", "Finish the barangay without losing a neighbour."],
	"liwayway": ["Bukang-liwayway", "Set everything right."],
	"bangungot": ["Gising Pa", "Survive a nightmare of threat 20 or more."],
	"linggo": ["Hamon ng Baryo", "Survive a weekly challenge."],
	"magkasama": ["Magkasama", "Reach dawn with a second storekeeper."],
	"gutom": ["Gutom", "Win a night as the Aswang."],
}

var town: TownBook
var data := {best = {}, daily = {}, achievements = [], endings = [], started = [], run = null}

func _enter_tree() -> void:
	load_file()

func path() -> String:
	return "user://%sprofile.json" % Settings.profile

func load_file() -> void:
	town = TownBook.new("user://%stown.json" % Settings.profile)
	data = {best = {}, daily = {}, achievements = [], endings = [], started = [], run = null}
	if not FileAccess.file_exists(path()):
		return
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(path()))
	if not parsed is Dictionary:
		push_warning("Profile unreadable; keeping a copy and starting fresh")
		DirAccess.copy_absolute(path(), path() + ".bad")
		return
	for key: String in data:
		if parsed.has(key) and (key == "run" or typeof(parsed[key]) == typeof(data[key])):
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

## A daily is official only on its first start, so an opening cannot be rerolled. Returns true that once.
func start_daily(day_seed: int, mods: Array) -> bool:
	var day := str(day_seed) + "/" + board_key("daily", mods)
	if day in data.started:
		return false
	data.started.append(day)
	while data.started.size() > 60:
		data.started.pop_front()
	save_file()
	return true

## Returns {new_best, previous, official}. Practice runs are never filed.
func submit(record: Dictionary, official := false, practice := false) -> Dictionary:
	if practice:
		return {new_best = false, previous = best_score(record.mode, record.mods), official = false}
	if Scoring.reject_reason(record) != "":
		return {new_best = false, previous = 0, official = false}
	var out := {new_best = false, previous = 0, official = false}
	if record.mode == "daily":
		var day := str(int(record.seed)) + "/" + board_key("daily", record.mods)
		if official and not data.daily.has(day):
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

## `mid_night` saves resume at the start of that night as practice. `shop` saves resume between nights.
func checkpoint(run: RunState, mid_night := false, shop := false) -> void:
	data.run = run.to_dict() if run else null
	if run:
		data.run.practice = run.practice or mid_night
		data.run.shop = shop
	save_file()
