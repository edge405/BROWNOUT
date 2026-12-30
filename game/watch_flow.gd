class_name WatchFlow
extends Node
## Nights of the watch, from the menu to the morning account. `main` passes on every choice that starts with "watch".

var ui: Screens
var night: WatchNight
var book: WatchBook
var choosing := ""             ## "charms" or "bench" while such a page is open over the night.
const ENDLESS := -1            ## Stands for the night without a morning wherever a night is numbered.
var _night := 0
var _seed := 0
var _from_boss := false
var _told := 0
var lan: LanFlow               ## Set while the night on screen is shared.
var _owed := 0.0               ## Seconds a charm has been waiting without its page, which a skipped moment can cause.
var _saved := {}               ## How things stood when she came, for trying her again.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_book()

func load_book() -> void:
	book = WatchBook.new("user://%swatch.json" % Settings.profile)

func drop() -> void:
	choosing = ""
	lan = null
	if night:
		night.free()
		night = null

func chosen(action: String, data: Variant) -> void:
	match action:
		"watch": ui.watch.play(book)
		"watch_level":
			book.level = data
			ui.watch.play(book)
		"watch_night":
			book.night = data
			ui.watch.play(book)
		"watch_calling":
			book.calling = data
			ui.watch.play(book)
		"watch_start":
			_night = data
			begin(_night, book.level)
		"watch_endless":
			_night = ENDLESS
			begin(_night, book.level)
		"watch_ending":
			Sfx.hush()
			get_parent().show_morning()
			ui.watch.ending(book)
		"watch_ending_back":
			Sfx.hush()
			get_parent().refresh_stage()
			ui.watch.account_again()
		"watch_boards": ui.watch.boards(book)
		"watch_again": begin(_night, book.level)
		"watch_boss": begin(_night, book.level, 0, true)
		"watch_how": ui.watch.how(data)
		"watch_how_back":
			if data == "pause": ui.watch.pause(false)
			else: ui.watch.play(book)
		"watch_charm":
			_order(["charm", data])
			close()
		"watch_forge":
			_order(["bench", data])
			if night: ui.watch.bench(night.me, night.battle)
		"watch_close": close()

func begin(which: int, level: String, seed_value := 0, from_boss := false) -> void:
	ui.loading(_hint())
	drop()
	_night = which
	_from_boss = from_boss and not _saved.is_empty()
	_seed = seed_value if seed_value else randi_range(1, 0x3fffffff)
	if not _from_boss:
		_saved = {}
	var b := Battle.new(which, level, _seed) if which != ENDLESS else Battle.new(0, level, _seed, [1], WatchNights.ENDLESS)
	if _from_boss:
		b.resume(_saved)
	open(WatchNight.new(b))

## Each start shows the next of the five rules, so waiting teaches something.
func _hint() -> String:
	_told = _told % 5 + 1
	return Lang.say("HOW_%d" % _told) + "\n" + Lang.say("HOWSUB_%d" % _told)

## A night that belongs to two players. The network flow is told how it ends.
func share(n: WatchNight, flow: LanFlow) -> void:
	lan = flow
	open(n)

func open(n: WatchNight) -> void:
	get_parent().clear_stage()
	ui.clear()
	get_tree().paused = false
	night = n
	night.finished.connect(_on_finished, CONNECT_DEFERRED)
	night.page_wanted.connect(_page, CONNECT_DEFERRED)
	if book.calling != "" and night.battle.t < 1.0:
		night.eye.orders.append(["calling", book.calling])
	add_child(night)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func restart() -> void:
	begin(_night, night.battle.level if night else book.level)

func _order(o: Array) -> void:
	if not night:
		return
	if night.link:
		night.eye.orders.append(o)
	else:
		night.battle.order(night.me, o)

func _page(kind: String) -> void:
	if not night or night.ending or (kind == "charms" and night.me.offer.is_empty()):
		return
	choosing = kind
	if not night.link:
		get_tree().paused = true
	night.eye.active = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if kind == "charms":
		ui.hold()
		ui.watch.charms(night.me.offer)
	else:
		ui.watch.bench(night.me, night.battle)

func close() -> void:
	choosing = ""
	ui.clear()
	get_tree().paused = false
	if night:
		night.eye.active = true
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _process(d: float) -> void:
	_owed = _owed + d if night and night.link and choosing == "" and not night.me.offer.is_empty() and not ui.open() else 0.0
	if _owed > 0.8 and not night.eye.auto.is_valid():
		_page("charms")
	if night and _night != ENDLESS and night.battle.phase == "boss" and _saved.is_empty() and not night.link and night.battle.over == "":
		_saved = night.battle.remember()

func _unhandled_input(event: InputEvent) -> void:
	if choosing == "" or event.is_echo() or not event.is_pressed():
		return
	if choosing == "bench" and (event.is_action("pause") or event.is_action("act")):
		close()
		get_viewport().set_input_as_handled()
	elif choosing == "charms" and night:
		for i in night.me.offer.size():
			if event.is_action("slot%d" % (i + 1)) and not ui.holding():
				chosen("watch_charm", night.me.offer[i])
				get_viewport().set_input_as_handled()
				return

func _on_finished(r: Dictionary) -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if lan:
		var flow := lan
		if night.link is WatchRace:
			var race: WatchRace = night.link
			r.race = {won = race.won(), who = flow.partner(), nests = race.rival.nests, lamp = ceili(race.rival.lamp)}
		drop()
		Sfx.hush()
		get_parent().show_stage()
		return flow.watch_over(r)
	var endless: bool = r.get("endless", false)
	var filed := {best = false, before = int(book.top(r.night, r.level).get("score", 0))}
	if endless:
		filed = book.file_endless(r)
	elif not _from_boss:
		filed = book.file(r)
	if r.won:
		_saved = {}
	drop()
	Sfx.hush()
	get_parent().show_stage()
	ui.hold(0.7)
	ui.watch.account(r, filed, not r.won and not _saved.is_empty(), not _from_boss)
