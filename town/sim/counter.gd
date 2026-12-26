class_name TownCounter
extends RefCounted
## The window: who comes, what they want, and what is wrong with them. Customers are planned per
## (seed, night, index), so what you do elsewhere never changes who is on the way.

enum Phase { QUIET, COMING, WAITING, SHUT }

var sim: TownSim:             ## The night that owns this counter. Held weakly, or neither would ever be freed.
	get: return _sim.get_ref()
var _sim: WeakRef
var phase := Phase.QUIET
var timer := 6.0
var index := 0
var visit: Visit
var guest: Folk
var waited := 0.0
var remaining: Array[String] = []
var served: Array = []
var asked := false
var shut := 0.0              ## 0 open, 1 shut. Moves over time.
var want_shut := false
var bar := 0
var away := 0.0
var creep := 0.0
var line := ""               ## Last spoken line key, for views.
var finale_done := false

func _init(owner: TownSim) -> void:
	_sim = weakref(owner)
	timer = sim.config.get("first", 7.0)

func shutter_open() -> bool:
	return shut < 0.5

func guest_is_aswang() -> bool:
	return guest != null and guest.fake and guest.puppet == 0

func quality() -> float:
	return clampf(1.0 - waited / visit.patience, 0.0, 1.0) if visit else 0.0

func money_shown() -> bool:
	return phase == Phase.WAITING

func tick(dt: float) -> void:
	var was := shut
	shut = move_toward(shut, 1.0 if want_shut else 0.0, dt * (3.4 if want_shut else 1.6))
	if (was < 0.5) != (shut < 0.5):
		sim.refresh_doors()
	match phase:
		Phase.QUIET:
			timer -= dt
			if timer <= 0.0 and sim.t < sim.config.length - 14.0 and not sim.auto_guests_off:
				_call()
		Phase.COMING:
			if not guest or guest.state not in ["errand", "window"]:
				_quiet(4.0)
		Phase.WAITING:
			_wait(dt)
		Phase.SHUT:
			timer -= dt

func _call() -> void:
	if want_shut or sim.omen.passing():
		timer = 2.0   # Nobody walks to a closed store, or through the dead.
		return
	var v := plan(index)
	index += 1
	if not v:
		timer = sim.config.gap
		return
	seat(v)

## Pure function of the seed, except for who is still able to come.
func plan(i: int) -> Visit:
	var c := sim.config
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([sim.run.run_seed, sim.run.night, i, "guest"])
	var d: Array[float] = []
	for k in 12:
		d.append(rng.randf())
	var v := Visit.new()
	v.index = i
	v.side = 1.0 if d[0] < 0.5 else -1.0
	if c.get("finale", false) and not finale_done and sim.t > c.length * 0.80:
		finale_done = true
		v.finale = true
		v.person = People.LOLA
		v.tell = ["", "dry", "hands"][int(d[2] * 3.0) % 3]
		v.style = "twin"
		v.latent = v.tell == "hands"
		v.order = ["kandila"]
		v.patience = 45.0
		return v
	var fresh: Array[String] = []
	var known: Array[String] = []
	for f in sim.folk:
		if f.fake or f.person == People.LOLA:
			continue
		if f.person in served:
			known.append(f.person)
		elif f.at_home() and not f.person in sim.run.lost and int(sim.run.trust.get(f.person, 0)) > -3:
			fresh.append(f.person)
	for id: String in sim.run.lost:
		known.append(id)
	var teach: bool = c.get("teach", "") != "" and i < 3
	var human := d[1] < float(c.human) if not teach else i != 1
	if c.tells.is_empty():
		human = true
	if human:
		if fresh.is_empty() or sim.quiet > 0.0:
			if c.tells.is_empty() or sim.quiet > 0.0:
				return null
			human = false
	if not human:
		var total := 0.0
		var pool := {}
		for t: String in c.tells:
			if t != "again" or not known.is_empty():
				pool[t] = float(c.tells[t]) * float(sim.tell_weights.get(t, 1.0))
				total += pool[t]
		var at := d[2] * total
		v.tell = pool.keys().back()
		for t: String in pool:
			at -= pool[t]
			if at <= 0.0:
				v.tell = t
				break
		if teach:
			v.tell = c.teach
	var from: Array[String] = known if v.tell == "again" else (fresh if not fresh.is_empty() else known)
	if from.is_empty():
		return null
	if v.tell != "again" and fresh.is_empty():
		if not c.tells.has("again"):
			return null
		v.tell = "again"
	v.person = from[mini(int(d[3] * from.size()), from.size() - 1)]
	if v.tell == "hands":
		v.style = "twin" if d[4] < c.twin and not teach else "wrong"
		v.latent = d[5] < c.latent and not teach
	v.hides_hands = d[6] < c.hide and not v.latent
	var ids := Items.ALL.keys()
	v.order.append(ids[mini(int(d[7] * ids.size()), ids.size() - 1)])
	if d[8] < c.double:
		var other: String = ids[mini(int(d[9] * ids.size()), ids.size() - 1)]
		if other != v.order[0]:
			v.order.append(other)
	v.patience = float(c.patience) * (0.9 + 0.2 * d[10]) * (1.25 if sim.run.has("bangko") else 1.0) * (0.75 if "nagmamadali" in sim.run.mods else 1.0) * (1.3 if "may_gabay" in sim.run.mods else 1.0) + (7.0 if v.order.size() > 1 else 0.0)
	if teach:
		v.patience *= 1.5
	return v

## Sends a visit on its way. Also used by tests.
func seat(v: Visit) -> Folk:
	visit = v
	remaining.clear()
	for id in v.order:
		var real := _in_stock(id)
		if real != "" and not real in remaining:
			remaining.append(real)
	if remaining.is_empty():
		_quiet(6.0)
		return null
	waited = 0.0
	asked = false
	away = 0.0
	creep = 0.0
	if v.is_human() and not v.finale:
		guest = sim.folk_named(v.person)
	else:
		guest = Folk.new()
		guest.person = v.person
		guest.home = TownMap.HOME_OF.get(v.person, 3)
		guest.fake = not v.is_human()
		guest.pos = Vector2(v.side * 27.0, -5.0) if v.finale or sim.rng.randf() < 0.4 else guest.door()
		sim.folk.append(guest)
	guest.visit = v
	guest.third = false
	guest.to_window()
	phase = Phase.COMING
	return guest

## An aswang player steps up to the window in a borrowed face.
func seat_puppet(v: Visit, body: Folk) -> void:
	visit = v
	remaining.assign([_in_stock(v.order[0])])
	v.order.assign(remaining)
	waited = 0.0
	asked = false
	away = 0.0
	creep = 0.0
	guest = body
	guest.visit = v
	guest.state = "window"
	guest.yaw = PI
	arrived(guest)

func _in_stock(id: String) -> String:
	var ids := Items.ALL.keys()
	var at := ids.find(id)
	for i in ids.size():
		var next: String = ids[(at + i) % ids.size()]
		if int(sim.run.stock[next]) > 0 or sim.anyone_holds(next):
			return next
	return ""

func arrived(f: Folk) -> void:
	if f != guest:
		f.go_home()
		return
	if want_shut:
		sim.tell("knock", TownMap.WINDOW_OUT)
	phase = Phase.WAITING
	if visit.tell == "hands" and not visit.latent and not visit.hides_hands:
		f.third = true
	sim.tell("knock", TownMap.WINDOW_OUT)
	speak("order")

func lost_customer(f: Folk) -> void:
	if f == guest:
		_quiet(5.0)

func speak(key: String) -> void:
	line = key
	sim.tell("speak", TownMap.WINDOW_OUT, {who = visit.person, key = key, items = remaining.duplicate()})

func _wait(dt: float) -> void:
	waited += dt
	var t := waited / visit.patience
	if visit.latent and not guest.third:
		var seen := false
		for k: Keeper in sim.keepers.values():
			if k.active() and TownMap.in_store(k.pos) and k.hide < 0 and k.watching < 0 and k.angle_to(Vector3(0, 1.4, -0.9)) < 52.0:
				seen = true
		away = 0.0 if seen else away + dt
		if away > 0.7:
			_grow()
	if guest.fake:
		creep = smoothstep(0.5, 1.0, t)
	elif t > 0.62 and line == "order":
		speak("hurry")
	if t >= 1.0:
		if guest.fake:
			_attack("waited")
		else:
			sim.score("walked_off", {i = visit.index, who = visit.person})
			sim.slip()
			sim.trust(visit.person, -1)
			speak("left")
			guest.go_home()
			_quiet()

func _grow() -> void:
	guest.third = true
	sim.tell("knuckles", TownMap.WINDOW_OUT)

func hand(k: Keeper) -> void:
	var item := ""
	if k.held() in remaining:
		item = k.held()
	else:
		for e: Array in k.bag:
			if e[0] in remaining:
				item = e[0]
				break
	if item == "":
		if visit.hides_hands and not asked:
			asked = true
			if visit.tell == "hands":
				guest.third = true
			speak("show")
		elif k.held() != "" and Items.ALL.has(k.held()):
			waited += 2.0
			sim.score("wrong_item", {}, k)
			speak("wrong")
		else:
			speak("order")
		return
	if visit.latent and not guest.third:
		_grow()   # Fairness: it always shows itself before a sale can go through.
		speak("give")
		return
	k.take(item)
	remaining.erase(item)
	sim.tell("handed", TownMap.WINDOW_OUT, {item = item})
	if not remaining.is_empty():
		speak("more")
		return
	if guest.fake:
		sim.stat("sold")
		if visit.finale:
			sim.run.flags["lola"] = "fooled"
		_attack("sold")
		return
	if visit.finale:
		sim.run.flags["lola"] = "home"
	var pay := Items.price(visit.order) + int(sim.config.get("tip", 4)) * maxi(0, int(sim.run.trust.get(visit.person, 0)))
	sim.earn(pay)
	served.append(visit.person)
	sim.score("served", {i = visit.index, who = visit.person, q = snappedf(quality(), 0.001), n = visit.order.size()}, k)
	sim.trust(visit.person, 1)
	sim.tell("coins", TownMap.WINDOW_OUT)
	speak("thanks")
	guest.go_home()
	_quiet()

func _attack(how: String) -> void:
	guest.state = "gone"
	guest.third = true
	sim.fails[visit.tell] = int(sim.fails.get(visit.tell, 0)) + 1
	sim.tell("window_attack", TownMap.WINDOW_OUT, {tell = visit.tell, who = visit.person})
	# It takes whoever stands nearest the counter.
	var k: Keeper
	for x: Keeper in sim.keepers.values():
		if x.active() and (not k or x.pos.distance_to(TownMap.WINDOW_OUT) < k.pos.distance_to(TownMap.WINDOW_OUT)):
			k = x
	var by := guest.puppet
	_quiet(float(sim.config.gap) + 5.0)
	if k:
		sim.hurt(k, "sold" if how == "sold" else "waited", null, by)

## Pull the shutter down on whoever is there, or shut it early for safety.
func refuse(k: Keeper) -> void:
	if want_shut:
		return
	want_shut = true
	bar = 3 + (2 if sim.run.has("trangka") else 0)
	sim.tell("shutter_down", TownMap.WINDOW_OUT)
	if phase != Phase.WAITING:
		if phase == Phase.COMING and not guest.fake:
			guest.go_home()
			phase = Phase.QUIET
			timer = sim.config.gap
		phase = Phase.SHUT if phase == Phase.QUIET else phase
		return
	var info := {i = visit.index, who = visit.person, q = snappedf(quality(), 0.001)}
	if guest.fake:
		info.tell = visit.tell
		sim.score("caught_out", info, k)
		if visit.finale:
			sim.run.flags["lola"] = "caught"
		sim.tell("pound", TownMap.WINDOW_OUT, {n = 3})
		var by := guest.puppet
		guest.state = "gone"
		phase = Phase.SHUT
		timer = 2.0
		guest = null
		sim.guest_refused(by)
	else:
		sim.score("turned_away", info, k)
		sim.slip()
		sim.trust(visit.person, -3)
		if visit.finale:
			sim.run.flags["lola"] = "refused"
		speak("refused")
		sim.tell("lesson", TownMap.WINDOW_OUT, {id = "human"})
		guest.go_home()
		phase = Phase.SHUT
		timer = 2.0
		guest = null

func raise() -> void:
	if phase == Phase.SHUT and timer > 0.0:
		return
	want_shut = false
	bar = 0
	sim.tell("shutter_up", TownMap.WINDOW_OUT)
	if phase == Phase.SHUT:
		_quiet()

func batter() -> void:
	bar -= 1
	sim.tell("pound", TownMap.WINDOW_OUT, {n = 1})
	if bar <= 0:
		want_shut = false
		shut = 0.0
		sim.refresh_doors()
		sim.tell("shutter_breaks", TownMap.WINDOW_OUT)
		if phase == Phase.SHUT:
			_quiet(6.0)

func _quiet(seconds := -1.0) -> void:
	phase = Phase.QUIET
	timer = seconds if seconds >= 0.0 else float(sim.config.gap) * (0.6 if sim.grid else 1.0)
	guest = null
	visit = null
	creep = 0.0
	remaining.clear()
