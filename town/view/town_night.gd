class_name TownNight
extends Node3D
## One night in the barangay, as seen by one player. Asks a Session for the truth and draws it.
## Built fresh each night and freed afterwards.

signal finished(result: Dictionary)

var session: Session
var config: Dictionary
var run: TownRun             ## Local copy for texts and modifiers. The session's snapshots are what counts.
var hunter := false
var quiet := false
var ending := false
var failed := false

var store := Store.new()
var scape := TownScape.new()
var eye := TownEye.new()
var cast := TownCast.new()
var props := TownProps.new()
var sounds := TownSounds.new()
var omen := OmenView.new()
var haunts := Haunts.new()
var neighbours := Neighbours.new()
var hud := TownHud.new()

var _cctv := Camera3D.new()
var _feed_light := OmniLight3D.new()
var _bulb := 1.0
var _flicker := 0.0
var _texts: Array = []
var _end_in := 0.0
var _told := {}
var _tell := ""
var _warm := 3

func _init(from: Session, state: TownRun, settings: Dictionary, as_hunter := false) -> void:
	session = from
	run = state
	config = settings
	hunter = as_hunter
	quiet = "tahimik" in run.mods

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	store.town = true
	store.looks = TownLooks.clean(Profile.town.looks, Profile.data.achievements)
	scape.sky = TownNights.WEATHER[config.get("weather", "ulan")]
	sounds.wind = scape.sky.wind
	sounds.wet = linear_to_db(scape.sky.rain) + 2.5
	add_child(scape)
	add_child(store)
	add_child(eye)
	add_child(cast)
	add_child(props)
	add_child(sounds)
	add_child(omen)
	add_child(haunts)
	add_child(neighbours)
	Sfx.occluder = _walled
	add_child(_cctv)
	_cctv.fov = 78
	_cctv.far = 60.0
	_feed_light.light_color = Color("9fd8c0")
	_feed_light.light_energy = 0.9
	_feed_light.omni_range = 17.0
	_feed_light.omni_attenuation = 0.6
	_feed_light.visible = false
	_feed_light.light_cull_mask = 1
	_feed_light.light_volumetric_fog_energy = 0.0
	_cctv.cull_mask = 0xfffff & ~4
	add_child(_feed_light)
	eye.session = session
	eye.hunter = hunter
	eye.slot = 0
	eye.quiet_steps = run.has("tsinelas")
	cast.eye = eye.camera
	cast.lens = eye.camera
	hud.night = self
	add_child(hud)
	var me: Dictionary = session.now.me
	eye.place(Vector3(me.x, 0, me.z), 0.0, -0.08)
	props.setup(store, session.now)
	cast.warm(config.beings.keys() if not hunter else ["aswang"])
	scape.apply_state(session.now)
	store.write_ledger([], run.lost)
	if run.mode == "town":
		_texts = TownStory.TEXTS[clampi(run.night, 0, TownStory.TEXTS.size() - 1)].duplicate()
	eye.follow(0.0)

func _process(delta: float) -> void:
	if _warm > 0:
		# The first frames draw every creature once behind the title card.
		_warm -= 1
		return
	if not ending:
		session.advance(delta, eye.sample)
		if session.failed != "":
			ending = true
			failed = true
			_end_in = 1.5
	var s := session.now
	for e in session.take_events():
		_on_event(e)
	eye.follow(delta)
	cast.update(session, delta)
	props.update(s, eye.position, delta)
	omen.update(session, eye.position, delta)
	if not hunter and not ending:
		haunts.update(s, session.own, eye, run.night, delta)
	scape.uneasy.assign(s.beings.filter(func(b: Array) -> bool: return not b[0] in ["kapre", "tiktik", "half"] and b[5] != "lure").map(func(b: Array) -> Vector2: return Vector2(b[1], b[2])))
	scape.apply_state(s)
	scape.follow(eye.position, delta)
	_lights(s, delta)
	_view(s)
	sounds.ambience(s, session.own, ending)
	var hush := TownSounds.hush(s, session.own)
	eye.dread = 0.0 if hunter else hush
	neighbours.update(s.grid, clampf(float(s.t) / maxf(float(s.len), 1.0), 0.0, 1.0), hush, session.own, ending, delta)
	if s.served.size() != _told.get("served", 0):
		_told.served = s.served.size()
		store.write_ledger(s.served, s.run[6])
	while not _texts.is_empty() and s.t > _texts[0][0] and not ending:
		var m: Array = _texts.pop_front()
		Sfx.play("sms", -8.0)
		hud.text_message(m[1], m[2], m[3])
	if ending:
		_end_in -= delta
		if _end_in <= 0.0 and _end_in > -100.0:
			_end_in = -1000.0
			finished.emit(session.result())

func _lights(s: Dictionary, delta: float) -> void:
	_flicker = maxf(0.0, _flicker - delta)
	var want := 1.0 if s.lit else 0.0
	if _flicker > 0.0:
		want *= 0.2 + 0.8 * randf()
	_bulb = lerpf(_bulb, want, 1.0 - exp(-22.0 * delta))
	store.set_bulb(_bulb)
	store.set_fan(s.lit)

func _view(s: Dictionary) -> void:
	var cam: int = s.me.watch
	var on := cam >= 0
	if on:
		var c: Dictionary = TownMap.CAMS[cam]
		_cctv.look_at_from_position(c.at, c.look)
		_feed_light.position = c.at
	if on != _cctv.current:
		_cctv.current = on
		if not on:
			eye.camera.current = true
	_feed_light.visible = on
	cast.lens = _cctv if on else eye.camera

func prompt() -> String:
	if ending:
		return ""
	var me: Dictionary = session.now.me
	if hunter:
		return _hunter_prompt(me)
	if me.hide >= 0:
		return "Lumabas|Come out"
	if me.down > 0.0 or me.watch >= 0 or eye.aim.is_empty():
		return ""
	return Aim.words(session.now, eye.aim)

func _hunter_prompt(me: Dictionary) -> String:
	if me.window:
		return "|"
	if me.form == "tao":
		var flaw: String = {"dry": "tuyo ka sa ulan|you are dry in the rain", "hands": "tatlo ang kamay mo|you have three hands", "leaf": "dahon ang pera mo|your money is leaves", "again": "nabentahan na siya|they were already served"}.get(me.tell, "|")
		if session.own.distance_to(TownMap.WINDOW_OUT) < 1.6:
			return "Bumili (%s)|Ask to buy: %s" % [flaw.get_slice("|", 0), flaw.get_slice("|", 1)]
		return "|"
	return "Lusubin|Pounce" if me.form == "aso" and me.pounce <= 0.0 and session.now.players.any(func(p: Array) -> bool: return Vector2(p[3], p[4]).distance_to(session.own) < 2.6) else "|"

# --- events

func _on_event(e: Dictionary) -> void:
	var d: Dictionary = e.d
	sounds.hear(e, eye.position)
	var at := Vector2(e.x, e.z)
	match e.k:
		"points":
			if d.n != 0 and not hunter:
				hud.points(d.n, TownWords.POINTS.get(d.why, d.why))
		"speak":
			if TownMap.WINDOW_OUT.distance_to(session.own) < 8.0:
				var w := TownWords.speech(d)
				hud.speak(People.get_person(d.who).name, w[0], w[1], 5.0 if d.key == "order" else 3.0)
				if cast.guest:
					cast.guest.say(1.6)
		"lightning":
			scape.lightning(1.4 if d.get("near", false) else 0.8)
			_flicker = 0.4 if d.get("near", false) else 0.0
		"fuse_blows", "grid_on":
			scape.spark()
			_flicker = 0.5
			_hint(e.k)
		"window_attack":
			_tell = d.tell
			_flicker = 1.2
			eye.shake = 1.0
			if cast.guest:
				cast.guest.creep = 1.6
		"pound":
			if at.distance_to(TownMap.WINDOW_OUT) < 1.0:
				store.shutter.shake(1.0)
			if at.distance_to(session.own) < 7.0:
				eye.shake = maxf(eye.shake, 0.35)
		"shutter_breaks", "climbs_in", "door_breaks":
			if at.distance_to(session.own) < 9.0:
				eye.shake = 0.7
			_hint(e.k)
		"caught":
			if hunter:
				hud.alert("KANDILA!", "A candle goes out", 1.6)
			elif d.who == session.me:
				eye.shake = 1.2
				eye.look_toward(Vector3(at.x, 0.4, at.y) + eye.position.direction_to(Vector3(at.x, 1.0, at.y)))
				hud.hurt()
				_flicker = 1.0
				_lesson(d.how)
			else:
				hud.alert("NABUWAL SIYA", "Your partner is down. Go to them!", 2.6)
		"wake":
			Sfx.play("snuff", 0.0)
			store.altar.flare()
			if d.get("mercy", false) and not hunter:
				hud.hint("Kumurap lang ang kandila. Sa susunod, mamamatay na ito.", "The candle only flickered: a first warning. Next time it goes out.")
		"note":
			var n: Dictionary = TownStory.NOTES[d.id]
			hud.text_message(n.title, n.text, n.en)
		"rite":
			hud.lesson(TownStory.SAY[d.id][0], TownStory.SAY[d.id][1])
		"delivery":
			var w := TownWords.where(at)
			hud.text_message(People.get_person(d.who).name, "Pa-deliver naman ng %s. Dito kami, %s." % [Gear.describe(d.item), w[0]], "Please bring %s to my door: %s." % [Gear.describe(d.item, true), w[1]])
		"delivered":
			hud.speak(People.get_person(d.who).name, People.get_person(d.who).thanks, "Thank you.", 3.0)
		"gift":
			hud.hint("May bigay si %s: %s." % [People.get_person(d.who).name, Gear.describe(d.item)], "They gave you something: %s." % Gear.describe(d.item, true))
		"chat":
			var c: Array = TownWords.CHAT[d.who]
			hud.speak(People.get_person(d.who).name, c[0], c[1], 4.5)
		"knock_home":
			var l: Array = TownWords.HOME if TownMap.HOME_OF.values().has(int(d.home)) else TownWords.EMPTY_HOME
			hud.speak("", l[0], l[1], 3.0)
		"need":
			hud.hint(TownWords.NEED[d.item][0], TownWords.NEED[d.item][1])
		"lure":
			if at.distance_to(session.own) < 20.0:
				hud.speak(People.get_person(d.who).name, "Tulong... halika rito...", "Help me... come here...", 4.0)
		"folk_taken":
			hud.lesson("Nawala si %s." % People.get_person(d.who).name, "%s was taken in the dark. Their face may come back." % People.get_person(d.who).name)
		"roof_scratch":
			var w := TownWords.where(at)
			hud.hint("May kumakalmot sa bubong, %s." % w[0], "She is on a roof: %s. Your light can drive her off before she gets in." % w[1])
		"kapre_gift":
			var to: Vector2 = d.to if d.to is Vector2 else Vector2.INF
			var w := TownWords.where(to) if to != Vector2.INF else ["", ""]
			hud.lesson("“Salamat sa tabako.”", "He points with the ember. There is something for you: %s." % w[1] if to != Vector2.INF else "He will watch over you near his trees tonight.")
		"cam_breaks":
			if session.now.cctv:
				_hint(e.k)
		"stomp", "shriek":
			hud.alert("TUMIGIL KA" if e.k == "stomp" else "UMILAG!", "Stand still!" if e.k == "stomp" else "She is diving. Move, or get under a roof!", 1.4)
			scape.lightning(0.5)
		"howl":
			if at.distance_to(session.own) < 30.0 and not hunter:
				hud.alert("AWOOO", "It has your scent. Get behind a door, or hide.", 1.6)
		"whip", "salt":
			eye.swing()
		"wrong_turn", "ligaw":
			hud.fade_through()
			_hint(e.k)
		"lesson":
			hud.lesson("Tao siya.", "That was a real neighbour. They will remember it.")
		"quota_missed":
			_lesson("quota")
		"end":
			_finish(d.cause)
		_:
			_hint(e.k)

func _hint(id: String) -> void:
	if hunter or not TownWords.HINTS.has(id) or TownWords.HINTS[id][0] == "":
		return
	hud.hint(TownWords.HINTS[id][0], TownWords.HINTS[id][1])

func _lesson(how: String) -> void:
	if how in ["sold", "waited"] and Nights.TELLS.has(_tell):
		hud.lesson(Nights.TELLS[_tell].rule, Nights.TELLS[_tell].lesson)
	elif TownWords.HARM.has(how):
		hud.lesson(TownWords.HARM[how][0], TownWords.HARM[how][1])

func _finish(cause: String) -> void:
	if ending:
		return
	ending = true
	eye.active = false
	if cause == "dawn":
		_end_in = 6.0
		scape.dawn()
		hud.dawn(config.title)
		Sfx.at("rooster", eye.position + Vector3(-6, 1, -8), 4.0)
	else:
		_end_in = 3.4
		failed = true
		hud.blackout()

## Is a sound behind a wall, a roof or a shut door from where this player stands?
func _walled(from: Vector3) -> bool:
	var at := Vector2(from.x, from.z)
	var map := TownMap.shared()
	if from.y > 2.6 or at.distance_to(session.own) < 1.2:
		return false
	return map.roofed(at) != map.roofed(session.own) and not map.sight(session.own, at, Snapshot.shut_rects(session.now))

func _exit_tree() -> void:
	if Sfx.occluder.get_object() == self:
		Sfx.occluder = Callable()
	session.close()
