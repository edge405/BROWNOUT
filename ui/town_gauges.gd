class_name TownGauges
extends GaugeKit
## Shapes on the barangay HUD: candles, lamp, breath, bag, patience, and how close you are to being found.

var night: TownNight
var _icons := {}

func _ready() -> void:
	super()
	for id: String in Items.ALL.keys() + Gear.TOOLS.keys():
		icon(id)

func _draw() -> void:
	if night.ending:
		return
	var s: Dictionary = night.session.now
	var me: Dictionary = s.me
	var now := Time.get_ticks_msec() * 0.001
	var c := size * 0.5
	if me.get("hunter", false):
		_hunter(s, me, c, now)
		return
	if me.watch < 0:
		_reticle(c, not night.eye.aim.is_empty())
	if me.refuse > 0.0:
		_ring(c, me.refuse, Look.RED)
	elif me.calm > 0.3 and me.calm < Keeper.SHIRT_HOLD:
		_ring(c, me.calm / Keeper.SHIRT_HOLD, Look.PAPER)
	_candles(s.run[3], TownRun.MAX_CANDLES, now)
	var y := size.y - 44.0
	_lamp(y, me.battery, me.light, now)
	if s.gen[4]:
		_fuel(y - 36.0, s.gen[1], s.gen[0])
	if me.breath < 0.98:
		_bar(Vector2(c.x - 60, size.y - 46), 120, me.breath, Look.RED if me.winded else Look.PAPER, 3.0)
	# Time left on the two protections you wear.
	var row := 0
	for t: Array in [[me.polite, Keeper.POLITE_LASTS, "TABI-TABI PO"], [me.shirt, Keeper.SHIRT_LASTS, "BALIGTAD"]]:
		if t[0] > 0.0:
			_bar(Vector2(38, y - 66 - row * 24), 116, t[0] / t[1], Look.GREEN, 4.0)
			draw_string(Look.font("strong"), Vector2(38, y - 70 - row * 24), Lang.t(t[2]), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Look.DIM)
			row += 1
	if night.quiet:
		_slots(me, y)
		_cord(s, c)
		return
	# Being noticed: brackets close around the crosshair.
	if me.seen > 0.08:
		var gap := lerpf(74.0, 26.0, me.seen)
		var col := Color(Look.RED, clampf(me.seen * 1.2, 0.0, 1.0)) if me.seen > 0.6 else Color(Look.PAPER, me.seen)
		for a: float in [0.0, PI]:
			draw_arc(c, gap, a - 0.5, a + 0.5, 14, col, 3.0, true)
	var loud := TownCast.ticking(s, night.session.own)
	if Settings.values.cues and loud >= 0.0:
		var o := Vector2(size.x - 60, size.y - 150)
		var rate := 0.95 if loud < 0.05 else 0.62
		var beat := 1.0 - fmod(now, rate) / rate
		_ticks(o, loud, beat)
	if s.phase == TownCounter.Phase.WAITING:
		_bar(Vector2(c.x - 130, size.y - 26), 260, s.q, Look.RED if s.q < 0.3 else Look.AMBER, 4.0)
		if not TownMap.in_store(night.session.own):
			_edge(Vector2(0, 0.6), c, Look.AMBER)
	if not s.delivery.is_empty():
		_edge(TownMap.HOUSES[s.delivery.home].door, c, Look.GREEN)
	_slots(me, y)
	_cord(s, c)

## A small arrow at the top toward somewhere that matters.
func _edge(to: Vector2, c: Vector2, color: Color) -> void:
	var d := to - night.session.own
	if d.length() < 3.0 or night.session.now.me.get("turns", 0) > 0:
		return
	var a := angle_difference(night.eye._yaw, atan2(-d.x, -d.y))
	var x := c.x - clampf(a / 1.1, -1.0, 1.0) * 190.0
	draw_colored_polygon(PackedVector2Array([Vector2(x, 26), Vector2(x - 8, 40), Vector2(x + 8, 40)]), color)
	draw_string(Look.font("strong"), Vector2(x - 14, 58), "%dm" % int(d.length()), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, color)

## The bag: a picture of each thing, and the name of the one in hand.
func _slots(me: Dictionary, y: float) -> void:
	const W := 66.0
	var x: float = size.x - 36.0 - W * me.slots
	var f := Look.font("strong")
	for i in int(me.slots):
		var on: bool = i == night.eye.slot
		var r := Rect2(x + i * W + 4, y - (50 if on else 44), W - 4, W - 4)
		draw_rect(r.grow(2), Color(0, 0, 0, 0.45))
		draw_rect(r, Color("7a6545", 0.95) if on else Color("4d4230", 0.82))
		draw_rect(r, Look.AMBER if on else Color("6d5c43", 0.7), false, 2.0 if on else 1.0)
		if i < me.bag.size():
			var id: String = me.bag[i][0]
			draw_texture_rect(icon(id), r.grow(-5), false, Color.WHITE if on else Color(0.78, 0.76, 0.72))
			if id == "pagi":
				draw_string_outline(f, r.end - Vector2(24, 5), "x%d" % int(me.bag[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, 5, Color.BLACK)
				draw_string(f, r.end - Vector2(24, 5), "x%d" % int(me.bag[i][1]), HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Look.PAPER)
			if on:
				var name := Gear.describe(id).capitalize()
				var at := Vector2(size.x - 36.0 - f.get_string_size(name, HORIZONTAL_ALIGNMENT_LEFT, -1, 21).x, y - 62)
				draw_string_outline(f, at, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, 6, Color(0, 0, 0, 0.7))
				draw_string(f, at, name, HORIZONTAL_ALIGNMENT_LEFT, -1, 21, Look.AMBER)
		draw_string_outline(f, r.position + Vector2(4, 14), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, 4, Color(0, 0, 0, 0.8))
		draw_string(f, r.position + Vector2(4, 14), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Look.PAPER if on else Look.DIM)

## Kept here because a drawn texture must outlive the draw call.
func icon(id: String) -> Texture2D:
	if not _icons.has(id):
		_icons[id] = load("res://assets/textures/icons/%s.png" % id)
	return _icons[id]

func _cord(s: Dictionary, c: Vector2) -> void:
	if s.gen[3] < 0.0 or night.session.own.distance_to(Vector2(2.55, 7.5)) > 3.0:
		return
	_pull(c, s.gen[3])

func _hunter(s: Dictionary, me: Dictionary, c: Vector2, now: float) -> void:
	draw_circle(c, 2.0, Color(Look.RED, 0.8))
	if me.wind >= 0.0:
		draw_arc(c, 26.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - me.wind / AswangPlayer.WIND_UP), 40, Look.RED, 5.0, true)
	var y := size.y - 44.0
	_bar(Vector2(36, y), 260, me.lakas / 100.0, Look.RED if me.lakas < 30.0 else Color("b5483c"), 9.0)
	draw_string(Look.font("strong"), Vector2(36, y - 8), Lang.t("LAKAS"), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Look.DIM)
	var x := size.x - 36.0 - 3 * 128.0
	for i in 3:
		var f: String = AswangPlayer.FORMS[i]
		var r := Rect2(x + i * 128.0, y - 22, 122, 38)
		draw_rect(r, Color(0.05, 0.02, 0.02, 0.75))
		draw_rect(r, Look.RED if me.form == f else Color(Look.DIM, 0.35), false, 2.0)
		draw_string(Look.font("strong"), r.position + Vector2(8, 25), "%d  %s  %d" % [i + 1, Lang.t({"anino": "ANINO", "tao": "TAO", "aso": "ASO"}[f]), int(AswangPlayer.COST.get(f, 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Look.PAPER)
	for p: Array in me.heard:
		_edge(Vector2(p[0], p[1]), c, Look.RED)
	if s.phase != TownCounter.Phase.WAITING:
		_edge(TownMap.WINDOW_OUT, c, Look.AMBER)
	for k in 3:
		var left: float = [me.pounce, me.howl, me.cut][k]
		if left > 0.0:
			draw_string(Look.font("strong"), Vector2(312 + k * 96, y + 9), "%s %d" % [Lang.t(["LUSOB", "INGAY", "SIRA"][k]), ceili(left)], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Look.DIM, 0.6 + 0.4 * sin(now * 4.0)))
