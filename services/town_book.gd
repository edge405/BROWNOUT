class_name TownBook
extends RefCounted
## What the barangay remembers on this computer: the run in progress, verified boards, papers found,
## endings seen, and how the store is dressed. Kept in its own file beside the profile.

const TOP := 10
const WEEKS := 8                      ## Weekly challenges remembered, each with all its modifier boards.
const EXCHANGE := "user://padala"      ## Records to give to friends, and theirs to bring in.

var run: Variant = null                ## {state, nights, buys, shop} between sessions.
var boards := {}                       ## key -> records, best first.
var papers: Array = []
var endings: Array = []
var looks := {}
var who := "Apo"
var host := ""                         ## Last address joined on the local network.
var _file := ""

func _init(file: String) -> void:
	_file = file
	var d: Variant = _read(file)
	if d is Dictionary:
		for key: String in ["papers", "endings"]:
			if d.get(key) is Array:
				set(key, (d[key] as Array).filter(func(x: Variant) -> bool: return x is String))
		if d.get("boards") is Dictionary:
			for key: String in d.boards:
				if d.boards[key] is Array:
					boards[key] = (d.boards[key] as Array).filter(func(r: Variant) -> bool: return TownTape.malformed(r, true) == "")
		if d.get("run") is Dictionary and d.run.get("state") is Dictionary and d.run.get("nights") is Array and d.run.get("buys") is Array:
			run = d.run
		if d.get("looks") is Dictionary:
			looks = d.looks
		who = clean_name(d.get("who", who))
		host = String(d.get("host", "")).left(64) if d.get("host") is String else ""

static func clean_name(v: Variant) -> String:
	var out := ""
	for c in String(v if v is String else ""):
		if c.unicode_at(0) >= 32 and out.length() < 14:
			out += c
	out = out.strip_edges()
	return out if out != "" else "Apo"

static func _read(file: String) -> Variant:
	if not FileAccess.file_exists(file):
		return null
	var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(file))
	if not d is Dictionary:
		push_warning("Town save unreadable; keeping a copy and starting fresh")
		DirAccess.copy_absolute(file, file + ".bad")
	return d

func save() -> void:
	var f := FileAccess.open(_file + ".tmp", FileAccess.WRITE)
	if not f:
		push_warning("Could not save the town")
		return
	f.store_string(JSON.stringify({version = 1, run = run, boards = boards, papers = papers, endings = endings, looks = looks, who = who, host = host}, "", true, true))
	f.close()
	DirAccess.rename_absolute(_file + ".tmp", _file)

## A mid-night save begins that night again as practice, so quitting cannot undo a mistake.
func checkpoint(state: TownRun, nights: Array, buys: Array, shop: bool) -> void:
	run = null
	if state:
		var d := state.to_dict().duplicate(true)
		d.practice = state.practice or not shop
		run = {state = d, nights = nights.duplicate(true), buys = buys.duplicate(), shop = shop, rules = TownScore.VERSION}
	save()

static func week() -> int:
	return int(Time.get_unix_time_from_system() / 86400.0 + 3.0) / 7

static func week_seed(n := -1) -> int:
	return 700000 + (n if n >= 0 else week())

static func key_of(r: Dictionary) -> String:
	var mods: Array = r.mods.duplicate()
	mods.sort()
	return String(r.mode) + ("/%d" % int(r.seed) if r.mode == "seeded" else "") + ("+" + "+".join(PackedStringArray(mods)) if not mods.is_empty() else "")

## The weekly seed a board belongs to, or -1 for boards that are not weekly.
static func week_of(key: String) -> int:
	return int(key.trim_prefix("seeded/").get_slice("+", 0)) if key.begins_with("seeded/") else -1

func best(key: String) -> int:
	return int(boards[key][0].score) if boards.has(key) and not boards[key].is_empty() else 0

## Files an already proven record. Returns its place from 1, or 0 when it did not make the board.
func file(r: Dictionary) -> int:
	var key := key_of(r)
	var list: Array = boards.get(key, [])
	for old: Dictionary in list:
		if old.who == r.who and int(old.score) == int(r.score) and int(old.seed) == int(r.seed):
			return 0
	list.append(r)
	list.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a.score) > int(b.score))
	boards[key] = list.slice(0, TOP)
	# Old weeks make room for new ones.
	var weeks := {}
	for k: String in boards:
		if week_of(k) >= 0:
			weeks[week_of(k)] = true
	var newest := weeks.keys()
	newest.sort()
	for old_week: int in newest.slice(0, maxi(0, newest.size() - WEEKS)):
		for k: String in boards.keys():
			if week_of(k) == old_week:
				boards.erase(k)
	save()
	return boards[key].find(r) + 1 if boards.has(key) else 0

func found(id: String) -> bool:
	if id in papers:
		return false
	papers.append(id)
	return true

func see_ending(id: String) -> void:
	if not id in endings:
		endings.append(id)

# --- giving records to friends

func export_record(r: Dictionary) -> String:
	DirAccess.make_dir_recursive_absolute(EXCHANGE)
	var file_name := "%s-%s-%d.brownout" % [String(r.who).validate_filename().replace(" ", "_"), r.mode, int(r.score)]
	var f := FileAccess.open(EXCHANGE.path_join(file_name), FileAccess.WRITE)
	if not f:
		return ""
	f.store_string(JSON.stringify(r, "", true, true))
	return ProjectSettings.globalize_path(EXCHANGE.path_join(file_name))

## Everything waiting in the exchange folder, unread and unproven: [file name, record or reason].
func waiting() -> Array:
	var out: Array = []
	for n in DirAccess.get_files_at(EXCHANGE) if DirAccess.dir_exists_absolute(EXCHANGE) else PackedStringArray():
		if not n.ends_with(".brownout") or out.size() >= 40:
			continue
		var f := FileAccess.open(EXCHANGE.path_join(n), FileAccess.READ)
		if not f or f.get_length() > 4000000:
			out.append([n, "too large"])
			continue
		var json := JSON.new()
		var bad := json.parse(f.get_as_text()) != OK
		var why := "not a record" if bad else TownTape.malformed(json.data)
		if why == "":
			json.data.who = clean_name(json.data.who)
		out.append([n, json.data if why == "" else why])
	return out
