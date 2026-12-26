class_name TownGauges
extends Control
## Shapes on the barangay HUD: candles, lamp, breath, bag, patience, and how close you are to being found.

var night: TownNight
var pulse := 0.0

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_d: float) -> void:
	queue_redraw()

func _bar(at: Vector2, width: float, value: float, color: Color, height := 6.0) -> void:
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(width + 4, height + 4)), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(at, Vector2(width * clampf(value, 0, 1), height)), color)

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
		if not night.eye.aim.is_empty():
			draw_arc(c, 5.0, 0, TAU, 24, Color(Look.AMBER, 0.85), 1.5, true)
		else:
			draw_circle(c, 2.0, Color(1, 1, 1, 0.55))
	if me.refuse > 0.0:
		draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * clampf(me.refuse, 0.0, 1.0), 40, Look.RED, 4.0, true)
	elif me.calm > 0.3 and me.calm < Keeper.SHIRT_HOLD:
		draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * me.calm / Keeper.SHIRT_HOLD, 40, Look.PAPER, 4.0, true)
	for i in TownRun.MAX_CANDLES:
		var at := Vector2(41 + i * 25, 112)
		var lit: bool = i < s.run[3]
		draw_rect(Rect2(at + Vector2(-4, 0), Vector2(8, 18)), Color(Look.PAPER, 0.9 if lit else 0.25))
		if lit:
			draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -4), at + Vector2(0, -16 - sin(now * 9.0 + i) * 1.5), at + Vector2(4, -4), at + Vector2(0, -1)]), Look.AMBER)
	var y := size.y - 44.0
	var low: bool = me.battery < 0.2
	draw_rect(Rect2(36, y - 5, 30, 15), Color(Look.PAPER, 0.8), false, 2.0)
	draw_rect(Rect2(66, y - 1, 3, 7), Color(Look.PAPER, 0.8))
	draw_rect(Rect2(39, y - 2, 24 * me.battery, 9), Look.RED if low else Look.PAPER)
	_bar(Vector2(80, y), 110, me.battery, Look.RED if low and fmod(now, 0.8) < 0.4 else (Look.AMBER if me.light else Look.DIM))
	if s.gen[4]:
		var fy := y - 28.0
		draw_rect(Rect2(41, fy - 6, 17, 18), Look.GREEN if s.gen[0] else Color(Look.DIM, 0.7), false, 2.0)
		draw_line(Vector2(61, fy - 3), Vector2(66, fy + 1), Look.DIM, 2.0)
		draw_line(Vector2(66, fy + 1), Vector2(66, fy + 11), Look.DIM, 2.0)
		_bar(Vector2(80, fy), 110, s.gen[1], Look.GREEN if s.gen[0] else Look.DIM)
	if me.breath < 0.98:
		_bar(Vector2(c.x - 60, size.y - 46), 120, me.breath, Look.RED if me.winded else Look.PAPER, 3.0)
	# Time left on the two protections you wear.
	var row := 0
	for t: Array in [[me.polite, Keeper.POLITE_LASTS, "TABI-TABI PO"], [me.shirt, Keeper.SHIRT_LASTS, "BALIGTAD"]]:
		if t[0] > 0.0:
			_bar(Vector2(80, y - 58 - row * 22), 110, t[0] / t[1], Look.GREEN, 4.0)
			draw_string(Look.font("strong"), Vector2(80, y - 62 - row * 22), t[2], HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Look.DIM)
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
		for k in 3:
			if loud > k * 0.3 and beat > 0.35:
				draw_arc(o, 8.0 + k * 8.0, -PI * 0.8, -PI * 0.2, 14, Color(Look.PAPER, beat - k * 0.15), 2.5, true)
		draw_circle(o, 3.0, Look.RED if loud < 0.1 else Look.PAPER)
	if s.phase == TownCounter.Phase.WAITING:
		_bar(Vector2(c.x - 130, size.y - 30), 260, s.q, Look.RED if s.q < 0.3 else Look.AMBER, 4.0)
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

func _slots(me: Dictionary, y: float) -> void:
	var w := 92.0
	var x: float = size.x - 36.0 - w * me.slots
	for i in int(me.slots):
		var r := Rect2(x + i * w, y - 18, w - 6, 34)
		var on: bool = i == night.eye.slot
		draw_rect(r, Color(0.03, 0.033, 0.045, 0.72))
		draw_rect(r, Look.AMBER if on else Color(Look.DIM, 0.35), false, 2.0 if on else 1.0)
		draw_string(Look.font("strong"), r.position + Vector2(5, 13), str(i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 11, Look.DIM)
		if i < me.bag.size():
			var id: String = me.bag[i][0]
			var text: String = {"pagi": "PAGI x%d" % int(me.bag[i][1])}.get(id, Gear.describe(id).to_upper())
			draw_string(Look.font("strong"), r.position + Vector2(5, 28), text, HORIZONTAL_ALIGNMENT_CENTER, w - 16, 17, Look.PAPER if on else Look.DIM)

func _cord(s: Dictionary, c: Vector2) -> void:
	if s.gen[3] < 0.0 or night.session.own.distance_to(Vector2(2.55, 7.5)) > 3.0:
		return
	var r := Rect2(c.x - 170, c.y + 70, 340, 18)
	draw_rect(r.grow(3), Color(0, 0, 0, 0.7))
	draw_rect(r, Color(0.25, 0.22, 0.2))
	draw_rect(Rect2(r.position.x + r.size.x * PowerModel.GOOD.x, r.position.y, r.size.x * (PowerModel.GOOD.y - PowerModel.GOOD.x), r.size.y), Color("5d9a50"))
	draw_rect(Rect2(r.position.x + r.size.x * s.gen[3] - 3, r.position.y - 7, 6, r.size.y + 14), Look.PAPER)

func _hunter(s: Dictionary, me: Dictionary, c: Vector2, now: float) -> void:
	draw_circle(c, 2.0, Color(Look.RED, 0.8))
	if me.wind >= 0.0:
		draw_arc(c, 26.0, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - me.wind / AswangPlayer.WIND_UP), 40, Look.RED, 5.0, true)
	var y := size.y - 44.0
	_bar(Vector2(36, y), 260, me.lakas / 100.0, Look.RED if me.lakas < 30.0 else Color("b5483c"), 9.0)
	draw_string(Look.font("strong"), Vector2(36, y - 8), "LAKAS", HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Look.DIM)
	var x := size.x - 36.0 - 3 * 128.0
	for i in 3:
		var f: String = AswangPlayer.FORMS[i]
		var r := Rect2(x + i * 128.0, y - 22, 122, 38)
		draw_rect(r, Color(0.05, 0.02, 0.02, 0.75))
		draw_rect(r, Look.RED if me.form == f else Color(Look.DIM, 0.35), false, 2.0)
		draw_string(Look.font("strong"), r.position + Vector2(8, 25), "%d  %s  %d" % [i + 1, {"anino": "ANINO", "tao": "TAO", "aso": "ASO"}[f], int(AswangPlayer.COST.get(f, 0))], HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Look.PAPER)
	for p: Array in me.heard:
		_edge(Vector2(p[0], p[1]), c, Look.RED)
	if s.phase != TownCounter.Phase.WAITING:
		_edge(TownMap.WINDOW_OUT, c, Look.AMBER)
	for k in 3:
		var left: float = [me.pounce, me.howl, me.cut][k]
		if left > 0.0:
			draw_string(Look.font("strong"), Vector2(312 + k * 96, y + 9), "%s %d" % [["LUSOB", "INGAY", "SIRA"][k], ceili(left)], HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color(Look.DIM, 0.6 + 0.4 * sin(now * 4.0)))
