class_name WindowService
extends Node
## One customer at a time: arrive, order, be judged, leave. All timing is a countdown owned here,
## so freeing the night can never leave a stray timer behind.

enum Phase { QUIET, COMING, WAITING, LEAVING, SHUT, ATTACK }

const MONEY_AT := Vector3(0.47, 1.012, 0.17)
const FACE := Vector3(0, 1.40, -0.50)

var night: Night
var plan: NightPlan
var phase := Phase.QUIET
var timer := 3.2
var index := 0
var visit: Visit
var visitor: Visitor
var waited := 0.0
var remaining: Array[String] = []
var served: Array = []
var hold := false           ## Set while the Tiktik is inside: nobody loses patience then.
var last_reason := ""
var _asked := false
var _away := 0.0
var _grumbled := false
var _money: MoneyProp
var _pound_in := 0.0
var _pounds := 0

func setup(n: Night) -> void:
	night = n
	plan = NightPlan.new(night.run.run_seed, night.run.night, night.config)
	_money = MoneyProp.new()
	night.add_child(_money)
	_money.position = MONEY_AT
	Interactable.create(night, "window", Vector3(0, 1.42, -0.30), Vector3(2.4, 0.95, 0.75), _prompt, _use)

func quality() -> float:
	return clampf(1.0 - waited / visit.patience, 0.0, 1.0) if visit else 0.0

func _prompt() -> String:
	match phase:
		Phase.SHUT:
			return "Buksan ang bintana|Raise the shutter" if timer <= 0.0 else ""
		Phase.WAITING:
			if not night.player.held.is_empty():
				return "Iabot ang %s|Hand over the %s" % [Items.names([_offer()]), Items.names([_offer()], true)]
			if visit.hides_hands and not _asked:
				return "“Pakita ng kamay.”|Ask to see their hands"
			return "“Ano po ulit?”|Ask again"
	return ""

func _offer() -> String:
	for id in night.player.held:
		if id in remaining:
			return id
	return night.player.held[0]

func _use() -> void:
	if phase == Phase.SHUT and timer <= 0.0:
		night.store.shutter.set_closed(false)
		Sfx.at("shutter_up", FACE)
		phase = Phase.QUIET
		timer = night.config.gap
	elif phase == Phase.WAITING:
		if not night.player.held.is_empty():
			_hand_over(_offer())
		elif visit.hides_hands and not _asked:
			_asked = true
			_show_hands()
			night.say(visit.person, "Heto po.", "Here.")
		else:
			_say_order()

func _process(delta: float) -> void:
	match phase:
		Phase.QUIET:
			timer -= delta
			if timer <= 0.0 and not night.closing() and not hold:
				_call(plan.visit(index, served, night.run.lost, night.run.tell_weights()))
				index += 1
		Phase.WAITING:
			_wait(delta)
		Phase.LEAVING:
			timer -= delta
			if timer <= 0.0:
				_clear()
				phase = Phase.QUIET
				timer = night.config.gap
		Phase.SHUT:
			_behind_shutter(delta)
		Phase.ATTACK:
			timer -= delta
			visitor.creep = minf(1.6, visitor.creep + delta * 2.2)
			night.player.shake = 0.8
			if timer <= 0.0:
				_clear()
				phase = Phase.QUIET
				timer = night.config.gap + 1.0
				night.power.flicker(0.5)
				night.harm(last_reason, Nights.TELLS[visit.tell].rule, Nights.TELLS[visit.tell].lesson, {i = visit.index, who = visit.person}, visit.tell)

func call_finale() -> void:
	_call(plan.finale())

func idle() -> bool:
	return phase == Phase.QUIET

func _call(v: Visit) -> void:
	visit = v
	remaining.clear()
	for id in v.order:
		var real := night.store.stock.available(id)
		if not real in remaining:
			remaining.append(real)
	if "nagmamadali" in night.run.mods:
		v.patience *= 0.75
	if night.run.has("suki"):
		v.patience *= 1.25
	waited = 0.0
	_asked = false
	_away = 0.0
	_grumbled = false
	visitor = Visitor.new()
	night.add_child(visitor)
	visitor.setup(v.person, v.is_wet())
	visitor.gaze_target = night.player.camera
	visitor.arrived.connect(_on_arrived)
	visitor.walk_in(v.side, 2.7)
	phase = Phase.COMING
	Sfx.at("splash1", Vector3(v.side * 2.0, 0.2, -2.6), 2.0)

func _on_arrived() -> void:
	phase = Phase.WAITING
	if visit.hides_hands:
		visitor.hands = Visitor.Hands.HIDDEN
	else:
		_show_hands()
	_money.lay(visit.pays_with_leaves())
	Sfx.at("knock", FACE, -6.0)
	_say_order()

func _show_hands() -> void:
	visitor.place_hands()
	Sfx.at("putdown", FACE, -8.0)
	if visit.tell == "hands" and not visit.latent:
		visitor.grow_third(visit.style)

func _say_order() -> void:
	var p := People.get_person(visit.person)
	visitor.say(1.8)
	night.say(visit.person, _sentence(String(p.order_line) % Items.names(remaining)), "%s, please." % Items.names(remaining, true).capitalize())

## Capitalises the word after each full stop, since product names are stored in lower case.
static func _sentence(text: String) -> String:
	var parts := text.split(". ")
	for i in parts.size():
		if parts[i] != "":
			parts[i] = parts[i][0].to_upper() + parts[i].substr(1)
	return ". ".join(parts)

func _wait(delta: float) -> void:
	var near := night.player.global_position.z < Store.ROOM_Z
	if not hold:
		waited += delta
	var t := waited / visit.patience
	_money.reveal(night.power.model.lit() and night.player.aims_at(_money.global_position, 13.0) and near, delta)
	if visit.latent and not visitor.third:
		_away = 0.0 if night.player.sees(FACE) else _away + delta
		if _away > 0.7:
			_grow_latent()
	if not visit.is_human():
		visitor.creep = smoothstep(0.50, 1.0, t)
		visitor.smile = smoothstep(0.35, 0.8, t)
		if visitor.creep > 0.35 and not _grumbled:
			_grumbled = true
			Sfx.at("breath", FACE, -4.0, 1.2)
	elif t > 0.62 and not _grumbled:
		_grumbled = true
		visitor.say(1.2)
		night.say(visit.person, "Matagal pa ba?", "Is it going to be long?")
	if t >= 1.0:
		if visit.is_human():
			night.points(night.run.add("walked_off", {i = visit.index, who = visit.person}), "UMALIS")
			night.tally.mistakes += 1
			night.say(visit.person, "'Wag na nga.", "Never mind, then.")
			_leave()
		else:
			_attack("waited")

func _grow_latent() -> void:
	visitor.grow_third(visit.style)
	Sfx.at("knuckles", FACE, 0.0)
	if night.run.has("kampana"):
		Sfx.at("bell", FACE + Vector3.UP * 0.5)

func _hand_over(id: String) -> void:
	if not id in remaining:
		waited += 2.0
		night.run.add("wrong_item")
		visitor.say(1.0)
		night.say(visit.person, "Hindi 'yan. %s po." % Items.names(remaining).capitalize(), "Not that. %s." % Items.names(remaining, true).capitalize())
		Sfx.at("putdown", FACE, -4.0)
		return
	if visit.latent and not visitor.third:
		# Fairness: it always shows itself before a sale can go through.
		_grow_latent()
		night.power.flicker(0.4)
		night.say(visit.person, "Akin na.", "Give it.")
		return
	night.player.drop(id)
	remaining.erase(id)
	visitor.hands = Visitor.Hands.REACH
	Sfx.at("pack", FACE, -3.0)
	if remaining.is_empty():
		_sold()
	else:
		night.say(visit.person, "At saka %s." % Items.names(remaining), "And the %s." % Items.names(remaining, true))

func _sold() -> void:
	served.append(visit.person)
	if not visit.is_human():
		_attack("sold")
		return
	var pay := Items.price(visit.order)
	night.earn(pay)
	Sfx.at("coins", MONEY_AT)
	night.points(night.run.add("served", {i = visit.index, who = visit.person, q = snappedf(quality(), 0.001), n = visit.order.size()}), "SALAMAT")
	night.tally.served += 1
	visitor.say(1.2)
	night.say(visit.person, People.get_person(visit.person).thanks, "Thank you.")
	night.refresh_ledger()
	if visit.finale:
		night.lola_answer = "home"
	_leave()

func _leave() -> void:
	phase = Phase.LEAVING
	timer = 2.6
	_money.clear_away()
	visitor.walk_out(-visit.side, 2.5)

func _attack(reason: String) -> void:
	last_reason = reason
	phase = Phase.ATTACK
	timer = 1.35
	_money.clear_away()
	visitor.smile = 1.0
	if not visitor.third:
		visitor.grow_third("wrong")
	visitor.third.speed = 12.0
	Sfx.play("sting", -1.0)
	Sfx.at("screech", FACE, -6.0, 0.7)
	night.run.note_fail(visit.tell)
	if visit.finale:
		night.lola_answer = "fooled"

## Called when the player pulls the shutter down.
func refuse() -> void:
	if phase != Phase.WAITING:
		if phase in [Phase.QUIET, Phase.COMING]:
			night.hint("Wala pang tao sa bintana.", "Nobody is at the window yet.")
		return
	if not night.player.sees(FACE) or night.player.global_position.z > 2.3:
		night.hint("Lumapit at humarap sa bintana.", "Face the window and move closer.")
		return
	night.store.shutter.set_closed(true)
	Sfx.at("shutter_down", FACE, 2.0)
	_money.clear_away()
	phase = Phase.SHUT
	_pounds = 3
	_pound_in = 0.7
	timer = 1.5 if night.run.has("kandado") else 3.0
	var info := {i = visit.index, who = visit.person, q = snappedf(quality(), 0.001)}
	if visit.is_human():
		night.tally.mistakes += 1
		night.tally.turned_away += 1
		night.points(night.run.add("turned_away", info), "TAO SIYA")
		night.say(visit.person, People.get_person(visit.person).refused, "Hey! It's me!")
		night.lesson("Tao siya. Hindi na siya babalik.", "That was a real neighbour. They are gone for good, but their face may return.")
		if visit.finale:
			night.lola_answer = "refused"
		elif night.run.lose_neighbour(visit.person):
			night.fail("alone")
		night.refresh_ledger()
	else:
		info.tell = visit.tell
		night.tally.caught += 1
		night.tally.tells[visit.tell] = true
		night.points(night.run.add("caught_out", info), "HINDI TAO")
		night.run.note_read(visit.tell, waited)
		if waited < 6.0:
			Profile.unlock("matalas")
		if visit.finale:
			night.lola_answer = "caught"

func _behind_shutter(delta: float) -> void:
	timer -= delta
	_pound_in -= delta
	if _pound_in <= 0.0 and _pounds > 0:
		_pounds -= 1
		_pound_in = randf_range(0.35, 0.75)
		if not visit.is_human():
			Sfx.any("pound", 3, FACE, 1.0)
			night.store.shutter.shake(1.0)
			night.player.shake = 0.35
		else:
			Sfx.at("knock", FACE, 0.0)
			night.store.shutter.shake(0.3)
	if visitor and night.store.shutter.shut_amount() > 0.97 and timer < 0.6:
		_clear()

func _clear() -> void:
	if visitor:
		visitor.queue_free()
		visitor = null
	_money.clear_away()
