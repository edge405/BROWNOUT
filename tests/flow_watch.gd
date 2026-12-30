extends "res://tests/bot.gd"
## The watch from the title to the morning and back, by keys and clicks: every page, pausing, losing, trying again, languages.
var main: Node
class Quiet extends Director:      # nobody else comes
	func step(_dt: float) -> void: pass
	func nest_fell() -> void: pass
func settled() -> void:
	while main.screens.holding(): await get_tree().process_frame
func press(action: String, data: Variant = null) -> bool:
	await settled()
	if not main.screens._page: return false
	for b in main.screens._page.find_children("*", "Button", true, false):
		if b.get_meta("action", "") == action and (data == null or b.get_meta("data") == data) and not b.disabled:
			b.pressed.emit(); await frames(2); return true
	return false
func _strays(n: WatchNight) -> int:      # bodies that are drawn but belong to nothing alive
	var out := 0
	for c in n.cast.get_children():
		if c is TownBody and c.visible and c.position.y > -5.0 and not c in n.cast.bodies.values(): out += 1
	return out
func words() -> String:
	var out := ""
	if main.screens._page:
		for l in main.screens._page.find_children("*", "Label", true, false): out += l.text + "\n"
	return out
func click(button: MouseButton, down: bool) -> void:
	var e := InputEventMouseButton.new(); e.button_index = button; e.pressed = down; e.position = Vector2(640, 360); Input.parse_input_event(e); Input.flush_buffered_events()
func swing() -> void: click(MOUSE_BUTTON_LEFT, true); await frames(2); click(MOUSE_BUTTON_LEFT, false)
func night_() -> WatchNight: return main.watch.night
func run() -> void:
	for f: String in ["watch"]: DirAccess.remove_absolute("user://%s%s.json" % [Settings.profile, f])
	Settings.reset(); Settings.put("language", "en")
	main = load("res://main.tscn").instantiate(); add_child(main); await frames(3)
	ok(await press("watch"), "the watch is first on the title"); ok("THE NIGHT WATCH" in words(), "its page"); ok(await press("watch_level", "madali") and main.watch.book.level == "madali", "a level is chosen"); ok(await press("watch_how", "watch") and "White: block" in words(), "how to survive"); await press("watch_how_back"); await press("watch_level", "tanod")
	ok(await press("watch_start"), "it begins"); ok(night_() != null and not main.screens.open() and main.current() == night_(), "the night is up")
	await until(func() -> bool: return night_()._warm == 0, 3.0); var n := night_(); var b := n.battle; var me := n.me; Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ok(_strays(n) == 0, "nobody stands about who is not in the night")
	# Moving and looking.
	var from := me.pos; n.eye.face(0.0); hold("forward"); await wait(0.5); release("forward"); ok(me.pos.distance_to(from) > 0.3, "keys walk")
	if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var yaw: float = n.eye.yaw(); var mm := InputEventMouseMotion.new(); mm.relative = Vector2(120, 0); mm.screen_relative = Vector2(120, 0); Input.parse_input_event(mm); await frames(2); ok(n.eye.yaw() < yaw, "the mouse turns the eyes")
	# A neighbour at the window lets whoever climbs through pass, out and in again, and comes back to the window.
	var cast: BattleCast = n.cast; var close := [9.0]; var side := [0.0]; b._next_guest = 0.0; me.pos = Vector2(0, 1.4); me.vel = Vector2.ZERO; n.eye.face(0.0); await until(func() -> bool: return b.customer.get("here", false) and cast._guest and cast._guest.hands == Visitor.Hands.COUNTER, 8.0)
	var high := [0.0]
	var near := func() -> bool:
		var g := Vector2(cast._guest.position.x, cast._guest.position.z); close[0] = minf(close[0], g.distance_to(me.pos)); side[0] = maxf(side[0], absf(g.x)); var head: Vector3 = n.eye.camera.global_position; high[0] = maxf(high[0], head.y if absf(head.z) < 0.3 else 0.0); return false
	ok(cast._guest != null and absf(cast._guest.position.x) < 0.1, "a neighbour waits at the window"); hold("forward"); await until(func() -> bool: near.call(); return me.pos.y < -3.0, 4.0); release("forward"); ok(me.pos.y < -3.0 and close[0] > 0.6 and side[0] > 0.6, "and steps aside for whoever climbs out (%.2f m apart)" % close[0])
	await until(func() -> bool: return absf(cast._guest.position.x) < 0.1 and cast._guest.hands == Visitor.Hands.COUNTER, 3.0); ok(absf(cast._guest.position.x) < 0.1 and cast._guest.hands == Visitor.Hands.COUNTER, "then returns to it"); close[0] = 9.0; n.eye.face(PI); hold("forward"); await until(func() -> bool: near.call(); return me.pos.y > 0.5, 4.0); release("forward"); ok(me.pos.y > 0.5 and close[0] > 0.6, "and for whoever climbs in (%.2f m)" % close[0]); ok(high[0] > 1.4 and high[0] < 2.0, "the head stays under the beam of the window (%.2f m)" % high[0]); b.customer = {}; b._next_guest = 999.0
	# A swing meets a hound; its health falls.
	b.beasts.clear(); me.pos = Vector2(0, -5); me.vel = Vector2.ZERO; n.eye.face(0.0); var dog := b.spawn("aso", Vector2(0, -6.4), "hunt", -1); dog.go("stagger"); await swing(); await wait(0.4); ok(dog.hp < dog.most, "a click cuts"); ok(me.tally.swings >= 1, "one swing was made")
	click(MOUSE_BUTTON_RIGHT, true); await wait(0.2); ok(me.act == "guard", "the right button guards"); click(MOUSE_BUTTON_RIGHT, false); await wait(0.1)
	b.remove(dog); b.beasts.clear(); var wind := me.stamina; hold("back"); await tap("dodge"); release("back"); ok(me.stamina < wind and me.tally.dodges == 1, "Space dodges")
	# Building.
	await wait(0.8); me.stuff.kahoy = 9; await tap("build"); ok(n.eye.building == "harang", "B builds"); await tap("slot4"); ok(n.eye.building == "sulo", "number chooses"); await tap("slot1"); n.eye.face(0.0, -0.45); await frames(3); await swing(); await wait(0.3); ok(b.builds.size() == 1 and me.stuff.kahoy == 6, "a click places it, once: %d" % b.builds.size()); await tap("build"); ok(n.eye.building == "", "B puts it away")
	# The workbench stops the night, and the key that opened it closes it.
	me.pos = Field.BENCH + Vector2(-0.9, 1.0); me.stuff.bakal = 9; var to := Field.BENCH - me.pos; n.eye.face(atan2(-to.x, -to.y), -0.4); await frames(3); await tap("act"); await frames(3); ok(main.watch.choosing == "bench" and get_tree().paused, "the bench opens"); var t0 := b.t; await wait(0.3); ok(b.t == t0, "and time waits")
	ok(await press("watch_forge", "talas1") and "talas1" in me.bench and me.stuff.bakal == 6, "something is made"); ok(await press("watch_forge", "sibat") and "sibat" in me.owned and me.weapon == "sibat", "a spear in hand"); await tap("pause"); await frames(2); ok(main.watch.choosing == "" and not get_tree().paused and not main.screens.open(), "Esc closes the bench, not the game")
	# Pause, settings and languages.
	await tap("pause"); ok(get_tree().paused and "PAUSED" in words(), "Esc pauses"); await press("settings"); ok("Language" in words(), "settings from here"); var page: Node = main.screens._page
	for c in page.find_children("*", "Button", true, false):
		if c.get_meta("language", "") == "fil": c.pressed.emit(); break
	await frames(3); ok(Settings.values.language == "fil" and "Wika" in words() and not "Language" in words(), "the language changes on the spot"); await press("settings_back"); ok("NAKAHINTO" in words(), "everywhere"); await press("resume"); await frames(2); ok(not get_tree().paused and n.hud._goal.text == "Maghanda bago dumilim", "and in the night: " + n.hud._goal.text); Settings.put("language", "en")
	# A nest falls: one of three charms, by its number.
	b.fall_dark(); b.beasts.clear(); b.nests[0].stock = 0.0; b.gnaw(b.nests[0], 5000.0, me, "apoy"); await frames(4); ok(main.watch.choosing == "charms" and me.offer.size() == 3, "charms are offered"); await tap("pause"); ok(main.watch.choosing == "charms", "Esc does not throw the choice away"); await tap("slot2"); await frames(2); ok(me.charms.is_empty() and main.watch.choosing == "charms", "a key struck as the page opens chooses nothing"); await settled(); await tap("slot2"); await frames(3); ok(me.charms.size() == 1 and main.watch.choosing == "" and not get_tree().paused, "the second is taken")
	# She comes, and the lamp goes out: a reason, and two ways to try again.
	b.call_boss(); await frames(4); b.lamp = 0.05; await until(func() -> bool: return main.screens.open(), 9.0); ok("THE LAMP WENT OUT" in words() and "What to change" in words(), "a loss is explained"); ok(main.watch.night == null, "the night is put away")
	ok(await press("watch_boss"), "try her again"); await until(func() -> bool: return night_() != null and night_().battle.boss != null, 3.0); n = night_(); ok(n.battle.boss != null and n.me.charms.size() == 1 and "sibat" in n.me.owned and n.battle.lamp >= 50.0 and n.battle.living_nests() == 2, "from her arrival, with everything earned")
	await until(func() -> bool: return n._warm == 0, 3.0); await wait(0.3); n.battle.boss.hp = 0.0; n.battle.slain(n.battle.boss, n.me, "talim"); ok(n.battle.over == "won", "she dies, it is won"); await until(func() -> bool: return main.screens.open(), 12.0); ok("MORNING" in words() and "not a record" in words(), "won, but not filed"); ok(main.watch.book.best.is_empty(), "nothing filed")
	# Again, from the start, with nothing carried over.
	ok(await press("watch_again"), "again"); await until(func() -> bool: return night_() != null and night_()._warm == 0, 4.0); n = night_(); ok(n.battle.phase == "dusk" and n.me.charms.is_empty() and n.me.owned.size() == 2 and n.battle.t < 0.3 and n.battle.builds.is_empty(), "a clean night")
	await tap("pause"); await press("restart"); await until(func() -> bool: return night_() != null and night_()._warm == 0, 4.0); ok(night_() != n and night_().battle.t < 0.3 and not get_tree().paused, "restart is quick and clean"); n = night_(); n.battle.fall_dark(); n.battle.call_boss(); await frames(3); n.battle.boss.hp = 0.0; n.battle.slain(n.battle.boss, n.me, "talim"); await until(func() -> bool: return main.screens.open(), 12.0); ok(main.watch.book.best.has("una/tanod") and "New best" in words(), "a whole night is filed")
	var again := WatchBook.new("user://%swatch.json" % Settings.profile); ok(again.best.has("una/tanod") and "una" in again.won, "and still there after a restart of the game")
	# The night without a morning: it ends in the dark, is ranked, and stays on the board.
	await press("title"); await press("watch"); ok(await press("watch_endless"), "the endless night begins"); await until(func() -> bool: return night_() != null and night_()._warm == 0, 4.0); n = night_(); n.battle.fall_dark(); await frames(3); ok("0" in n.goal[0] and n.battle.config.get("endless", false), "its own goal: " + n.goal[0]); n.battle.nests[0].broods = 2; n.battle.gnaw(n.battle.nests[0], 9000.0, n.me, "apoy"); await until(func() -> bool: return main.watch.choosing == "charms", 3.0); await settled(); await tap("slot1"); await frames(3)
	n.battle.nests[0].rest = 0.02; await until(func() -> bool: return not n.battle.nests[0].dead, 3.0); await frames(2); ok(n.props._nests[0].root.position.distance_to(Vector3(n.battle.nests[0].at.x, 0, n.battle.nests[0].at.y)) < 0.1, "the new nest stands where it is"); n.battle.lamp = 0.01; await until(func() -> bool: return main.screens.open(), 9.0); ok("New best" in words() and main.watch.book.endless.tanod.size() == 1, "ranked"); ok(await press("watch_boards") and "1.  500" in words() and "THE FIRST NIGHT" in words(), "on the board"); ok(WatchBook.new("user://%swatch.json" % Settings.profile).endless.tanod.size() == 1, "and saved")
	# The last night: closed until the one before it is won, then the serpent, the pots, the lights, and the morning after.
	await press("title"); await press("watch"); ok(not await press("watch_night", 2), "the last night waits for the second"); main.watch.book.won = ["una", "dalawa"]; await press("title"); await press("watch"); ok(await press("watch_night", 2) and "A full moon" in words() and not "Win a night" in words(), "then it opens")
	ok(await press("watch_start"), "it begins"); await until(func() -> bool: return night_() != null and night_()._warm == 0, 4.0); n = night_(); b = n.battle; me = n.me; b.fall_dark(); b.beasts.clear(); b.director.battle = null; b.director = Quiet.new(); b.call_boss(); var s: Serpent = b.boss; s.rest_left = 1.0e9; s._hungry = 1.0e9; await frames(4)
	ok(n.cast.bodies.get(s.id) is SerpentBody and n.goal[0] == "Kill the Bakunawa" and n.marks().filter(func(m: Dictionary) -> bool: return m.color == Look.AMBER and m.kind == "nest").size() == b.pots.size(), "it is drawn, named, and the pots are marked")
	for i in 2:
		me.hp = 100.0; me.act = ""; me.vel = Vector2.ZERO; me.pos = b.pots[i].at + Vector2(0, 1.0); n.eye.face(0.0, -0.5); await frames(4); await tap("act"); await frames(3)
	ok(not s.up and s.state == "stun", "two pots by the use key bring it down"); await wait(0.6)
	s.hp = s.most * 0.3; s.stage = 3; await wait(0.4); ok(n.scape.eaten > 0.05, "the moon goes"); s.harm(1.0e6, "talim", 0.0, me.pos, me); await frames(3); ok(b.over == "won" and n.ending, "it dies"); await wait(3.0); ok(n._lit and n.scape.eaten == 0.0, "the lights and the moon come back")
	await until(func() -> bool: return main.screens.open(), 14.0); ok("The Bakunawa" in words() and "huli" in main.watch.book.won, "it is on the account"); ok(await press("watch_ending") and "THE BROWNOUT IS OVER" in words() and "The last night" in words(), "the morning after"); ok(await press("watch_ending_back") and "The Bakunawa" in words(), "and back to the account")
	ok(await press("watch_again"), "once more"); await until(func() -> bool: return night_() != null and night_()._warm == 0, 4.0); n = night_(); ok(n.battle.night == 2 and n.battle.boss == null and n.scape.eaten == 0.0 and not n._lit, "nothing of the ending is carried over"); ok(_strays(n) == 0, "and nobody stands about in the last night either"); main.to_title(); await frames(3)
	ok(await press("legacy") and await press("setup", "story"), "the earlier editions are kept"); main.to_title(); await frames(3)
	main.free(); await frames(3)
