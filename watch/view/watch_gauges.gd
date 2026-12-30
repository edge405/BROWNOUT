class_name WatchGauges
extends GaugeKit
## The drawn half of the HUD: health, breath, the lamp, the compass, warnings, the crosshair and beasts' health.

var hud: WatchHud
var _hp := 1.0
var _slow := 1.0
var _breath := 1.0
var _empty := 0.0
var _mark := 0.0
var _mark_kind := 0
var _pains: Array = []
var _numbers: Array = []
var _watch := {}                  ## Beasts whose health is on show, with seconds left.
var _boss := 1.0
var _boss_slow := 1.0
var _noise := 0.0
var _t := 0.0

func _process(delta: float) -> void:
	_t += delta
	_mark = maxf(0.0, _mark - delta * 4.5)
	_empty = maxf(0.0, _empty - delta * 2.0)
	for p: Array in _pains.duplicate():
		p[1] -= delta
		if p[1] <= 0.0: _pains.erase(p)
	for n: Dictionary in _numbers.duplicate():
		n.t += delta
		if n.t > 0.9: _numbers.erase(n)
	for id: int in _watch.keys():
		_watch[id] -= delta
		if _watch[id] <= 0.0: _watch.erase(id)
	queue_redraw()

func winded() -> void:
	_empty = 1.0

func mark(kind: int) -> void:
	_mark = 1.0
	_mark_kind = kind

func pain(from: Vector2) -> void:
	_pains.append([from, 1.4])

func number(at: Vector3, n: float, crit: bool, note := "") -> void:
	if Settings.values.numbers:
		_numbers.append({at = at + Vector3(randf_range(-0.2, 0.2), 0, randf_range(-0.2, 0.2)), n = n, crit = crit, t = 0.0, note = note})

func show_beast(id: int) -> void:
	_watch[id] = 3.0

func _draw() -> void:
	if not hud or not hud.night or not hud.night.me:
		return
	var f: Fighter = hud.night.me
	var b: Battle = hud.night.battle
	var delta := get_process_delta_time()
	_ground(Rect2(0, size.y - 176, 470, 176), true)
	_ground(Rect2(size.x - 470, size.y - 176, 470, 176), false)
	_vitals(f, delta)
	_lamp_gauge(b)
	_compass(f, b)
	_stuff_icons()
	_beasts(f, b)
	if b.over == "" and f.alive():
		_threats(f, b)
		_cross(f)
	elif f.act == "down" and b.over == "":
		_ring(size * 0.5, 1.0 - f.down / b.recall_time, Look.AMBER, 34.0)
	_boss_bar(b, delta)
	_floating()

func _vitals(f: Fighter, delta: float) -> void:
	var y := size.y - 78.0
	var full := f.hp / f.most
	_hp = lerpf(_hp, full, 1.0 - exp(-20.0 * delta))
	_slow = maxf(full, move_toward(_slow, full, delta * 0.45))
	_breath = lerpf(_breath, f.stamina / Fighter.STAMINA, 1.0 - exp(-24.0 * delta))
	var w := 300.0
	_plank(Rect2(40, y, w, 20))
	draw_rect(Rect2(40, y, w * _slow, 20), Color("e9dcc0", 0.75))
	var ink := Color("c23b2a") if full > 0.35 else Color("e0482f").lerp(Color("ffb09a"), 0.5 + 0.5 * sin(_t * 9.0))
	draw_rect(Rect2(40, y, w * _hp, 20), ink)
	draw_rect(Rect2(40, y, w * _hp, 6), Color(1, 1, 1, 0.16))
	draw_string(Look.font("strong"), Vector2(48, y + 16), str(ceili(f.hp)), HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color(1, 1, 1, 0.92))
	_plank(Rect2(40, y + 28, w, 10))
	var tired := f.stamina < 22.0
	draw_rect(Rect2(40, y + 28, w * _breath, 10), Color("d9b34a") if not tired else Color("a86a3a"))
	if _empty > 0.0:
		draw_rect(Rect2(37, y + 25, w + 6, 16), Color(1.0, 0.35, 0.2, _empty * 0.8), false, 2.5)
	# Flasks: ginger tea in tin cups, beside the key that drinks one.
	for i in f.cups():
		var c := Vector2(86 + i * 30, y - 25)
		var on := i < f.flasks
		var tin := Color("d3cbb8") if on else Color("5b564c")
		draw_colored_polygon(PackedVector2Array([c + Vector2(-9, -9), c + Vector2(9, -9), c + Vector2(7.5, 10), c + Vector2(-7.5, 10)]), tin)
		draw_arc(c + Vector2(10, 0), 5.0, -PI * 0.5, PI * 0.5, 10, tin, 2.5, true)
		if on:
			draw_rect(Rect2(c + Vector2(-7.5, -7.5), Vector2(15, 4)), Color("c9762a"))
	# Charms worn.
	for i in f.charms.size():
		var c := Vector2(200 + i * 26, y - 25)
		var school: String = Armory.CHARMS[f.charms[i]].school
		draw_circle(c, 9.0, Color(0, 0, 0, 0.6))
		draw_circle(c, 7.0, {"mandirigma": Color("c8503a"), "mangangaso": Color("7fae5a"), "albularyo": Color("d9a23e")}[school])
		draw_circle(c, 2.6, Color(0, 0, 0, 0.45))

## Darkness gathered in a corner, so what is written there reads against anything.
func _ground(r: Rect2, left: bool) -> void:
	var clear := Color(0.01, 0.012, 0.02, 0.0)
	var deep := Color(0.01, 0.012, 0.02, 0.78)
	var a := r.position
	var b := r.end
	if left:
		draw_polygon(PackedVector2Array([Vector2(a.x, a.y), Vector2(b.x, b.y), Vector2(a.x, b.y)]), PackedColorArray([clear, clear, deep]))
	else:
		draw_polygon(PackedVector2Array([Vector2(b.x, a.y), Vector2(b.x, b.y), Vector2(a.x, b.y)]), PackedColorArray([clear, deep, clear]))

func _plank(r: Rect2) -> void:
	draw_rect(r.grow(3), Color(0.02, 0.02, 0.03, 0.72))
	draw_rect(r, Color(0.13, 0.12, 0.11, 0.9))

func _lamp_gauge(b: Battle) -> void:
	var v := b.lamp / Battle.LAMP
	var c := Vector2(50, 42)
	var lit := Color("ffb648") if v > 0.3 else Color("ff5a34")
	var sway := sin(_t * 9.0) * 1.2
	for k in 4:
		draw_circle(c + Vector2(0, -2), 26.0 - k * 5.0, Color(1.0, 0.62, 0.22, 0.05 + 0.05 * v))
	var tall := 10.0 + 14.0 * v
	draw_colored_polygon(PackedVector2Array([c + Vector2(-6, 6), c + Vector2(-5, -tall * 0.35), c + Vector2(sway, -tall), c + Vector2(5, -tall * 0.35), c + Vector2(6, 6), c + Vector2(0, 11)]), lit)
	draw_colored_polygon(PackedVector2Array([c + Vector2(-3, 6), c + Vector2(sway * 0.5, -tall * 0.5), c + Vector2(3, 6)]), Color("fff3cf"))
	_plank(Rect2(74, 52, 220, 11))
	draw_rect(Rect2(74, 52, 220 * v, 11), lit)
	draw_rect(Rect2(74 + 220 * b.recall_cost(hud.night.me) / Battle.LAMP, 50, 2, 15), Color(0, 0, 0, 0.55))

const SPAN := 1.25                ## Radians of the compass on either side of ahead.

func _compass(f: Fighter, b: Battle) -> void:
	var c := Vector2(size.x * 0.5, 32)
	var half := 250.0
	draw_rect(Rect2(c.x - half, c.y - 13, half * 2, 26), Color(0.02, 0.025, 0.035, 0.62))
	for i in 24:
		var a := wrapf(TAU * i / 24.0 + hud.night.eye.yaw(), -PI, PI)
		if absf(a) < SPAN:
			draw_line(c + Vector2(a / SPAN * half, 7), c + Vector2(a / SPAN * half, 12 if i % 6 else 4), Color(1, 1, 1, 0.22 if i % 6 else 0.5), 1.5)
	var used: Array[Vector2] = []                        # stretches of the line already taken, from and to
	var says: Array[Array] = []
	for m: Dictionary in hud.night.marks():
		var d: Vector2 = m.at - f.pos
		var a := wrapf(hud.night.eye.yaw() - atan2(-d.x, -d.y), -PI, PI)
		var x := clampf(a / SPAN, -1.0, 1.0) * half
		var at := c + Vector2(x, 0)
		var dim := 1.0 if absf(a) < SPAN else 0.55
		_symbol(m.kind, at, Color(m.color, dim), m.get("now", false))
		used.append(Vector2(x - 11.0, x + 11.0))
		if m.get("now", false) or absf(x) < 26.0:
			says.append([x, "%d m" % int(d.length()), dim, m.get("now", false)])
	# A distance goes to the right of its mark, or to the left, or nowhere: never over another mark.
	says.sort_custom(func(p: Array, q: Array) -> bool: return p[3] and not q[3])
	for l: Array in says:
		var wide := Look.font("strong").get_string_size(l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		for from: float in [l[0] + 15.0, l[0] - 15.0 - wide]:
			var to := from + wide
			if from > -half and to < half and used.all(func(u: Vector2) -> bool: return to < u.x or from > u.y):
				draw_string(Look.font("strong"), c + Vector2(from, 5), l[1], HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color(Look.PAPER, 0.85 * l[2]))
				used.append(Vector2(from - 4.0, to + 4.0))
				break

func _symbol(kind: String, at: Vector2, color: Color, now: bool) -> void:
	if now:
		draw_circle(at, 13.0 + sin(_t * 4.0) * 1.5, Color(color, 0.22))
	match kind:
		"lamp":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-5, 5), at + Vector2(-5, -2), at + Vector2(0, -10), at + Vector2(5, -2), at + Vector2(5, 5), at + Vector2(0, 8)]), color)
		"nest":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-9, 7), at + Vector2(-4, -6), at + Vector2(0, -9), at + Vector2(5, -5), at + Vector2(9, 7)]), color)
			draw_circle(at + Vector2(0, 1), 2.6, Color(0, 0, 0, 0.7))
		"raid":
			for s: float in [-6.0, 0.0, 6.0]:
				draw_line(at + Vector2(s - 3, 8), at + Vector2(s + 3, -8), color, 3.0, true)
		"boss":
			draw_colored_polygon(PackedVector2Array([at + Vector2(-13, -6), at + Vector2(-4, -2), at + Vector2(0, -8), at + Vector2(4, -2), at + Vector2(13, -6), at + Vector2(6, 5), at + Vector2(0, 2), at + Vector2(-6, 5)]), color)
		"mate":
			draw_circle(at + Vector2(0, -4), 4.0, color)
			draw_rect(Rect2(at + Vector2(-5, 1), Vector2(10, 7)), color)
		_:
			draw_circle(at, 5.0, color)

func _stuff_icons() -> void:
	for i in Armory.STUFF.size():
		var c := Vector2(size.x - 318 + i * 72, size.y - 37)
		_stuff_icon(self, Armory.STUFF[i], c)

static func _stuff_icon(on: CanvasItem, id: String, c: Vector2) -> void:
	var tint: Color = BattleProps.TINTS[id]
	match id:
		"kahoy":
			for k in 3:
				on.draw_line(c + Vector2(-9, 5 - k * 5), c + Vector2(9, 2 - k * 5), tint.darkened(0.12 * k), 4.5)
		"bakal":
			on.draw_arc(c, 7.0, 0, TAU, 18, tint, 4.0, true)
			for k in 6:
				var d := Vector2.from_angle(k * TAU / 6.0)
				on.draw_line(c + d * 7.0, c + d * 11.0, tint, 3.5)
		"asin":
			on.draw_colored_polygon(PackedVector2Array([c + Vector2(-9, 9), c + Vector2(-7, -1), c + Vector2(-3, -6), c + Vector2(-5, -10), c + Vector2(5, -10), c + Vector2(3, -6), c + Vector2(7, -1), c + Vector2(9, 9)]), tint)
			on.draw_line(c + Vector2(-4, -6), c + Vector2(4, -6), Color("8c3325"), 2.5)
		"gas":
			on.draw_rect(Rect2(c + Vector2(-8, -7), Vector2(15, 17)), tint)
			on.draw_rect(Rect2(c + Vector2(-6, -11), Vector2(7, 4)), tint.darkened(0.3))
			on.draw_line(c + Vector2(-5, -3), c + Vector2(4, 6), Color(0, 0, 0, 0.35), 2.0)

func _cross(f: Fighter) -> void:
	var c := size * 0.5
	if f.weapon == "tirador":
		var open := lerpf(20.0, 5.0, f.draw) if f.act == "draw" else 16.0
		var ink := Look.AMBER if f.draw > 0.96 and f.act == "draw" else Color(1, 1, 1, 0.75)
		for d: Vector2 in [Vector2.LEFT, Vector2.RIGHT, Vector2.DOWN]:
			draw_line(c + d * open, c + d * (open + 7.0), Color(0, 0, 0, 0.5), 4.0)
			draw_line(c + d * open, c + d * (open + 7.0), ink, 2.0)
		draw_circle(c, 1.6, ink)
	elif f.weapon == "sumpak":
		draw_arc(c, 34.0, 0, TAU, 40, Color(0, 0, 0, 0.4), 3.5, true)
		draw_arc(c, 34.0, 0, TAU, 40, Color(1, 1, 1, 0.6 if f.loaded else 0.2), 1.6, true)
		if f.act == "reload":
			draw_arc(c, 34.0, -PI * 0.5, -PI * 0.5 + TAU * f.act_t / f.act_len, 40, Look.AMBER, 3.0, true)
	else:
		draw_circle(c, 3.2, Color(0, 0, 0, 0.4))
		draw_circle(c, 1.9, Color(1, 1, 1, 0.8))
	if f.act == "charge":
		var k := clampf(f.act_t / Fighter.HEAVY, 0.0, 1.0)
		draw_arc(c, 15.0, -PI * 0.5, -PI * 0.5 + TAU * k, 30, Look.AMBER if k >= 1.0 else Look.PAPER, 3.0, true)
	elif f.act == "search":
		draw_arc(c, 18.0, -PI * 0.5, -PI * 0.5 + TAU * f.act_t / f.act_len, 30, Look.AMBER, 4.0, true)
	elif f.act == "drink":
		draw_arc(c, 18.0, -PI * 0.5, -PI * 0.5 + TAU * f.act_t / f.act_len, 30, Look.GREEN, 4.0, true)
	if _mark > 0.0:
		var tint: Color = [Color(1, 1, 1), Look.AMBER, Look.RED][_mark_kind]
		var r := 9.0 + 5.0 * _mark
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			draw_line(c + d * r, c + d * (r + 7.0 + 3.0 * _mark_kind), Color(tint, _mark), 2.5 + _mark_kind, true)

## Blows coming from outside the view get an arc on that side, pale or red like the star on the beast itself.
func _threats(f: Fighter, b: Battle) -> void:
	var c := size * 0.5
	for o: Beast in b.beasts:
		if o.state != "wind" or o.prey != f or o.ally:
			continue
		var a := wrapf(hud.night.eye.yaw() - atan2(-(o.pos.x - f.pos.x), -(o.pos.y - f.pos.y)), -PI, PI)
		if absf(a) < 0.62:
			continue
		var p := clampf(o.t / o.span, 0.0, 1.0)
		var tint := Look.RED if o.attack.red else Color("ffe7a8")
		var mid := a - PI * 0.5
		draw_arc(c, 132.0, mid - 0.30, mid + 0.30, 18, Color(0, 0, 0, 0.45), 13.0, true)
		draw_arc(c, 132.0, mid - 0.30 * p, mid + 0.30 * p, 18, Color(tint, 0.55 + 0.45 * p), 8.0, true)
	for q: Array in _pains:
		var d: Vector2 = q[0] - f.pos
		var a := wrapf(hud.night.eye.yaw() - atan2(-d.x, -d.y), -PI, PI) - PI * 0.5
		draw_arc(c, 96.0, a - 0.26, a + 0.26, 14, Color(0.85, 0.12, 0.08, clampf(q[1], 0.0, 1.0) * 0.85), 7.0, true)

func _beasts(_f: Fighter, b: Battle) -> void:
	var cam: Camera3D = hud.night.eye.camera
	for o: Beast in b.beasts:
		if not _watch.has(o.id) or o == b.boss or o.ally or o.kind in ["larawan", "lunok"]:
			continue
		var at := hud.night.cast.head_of(o.id) + Vector3(0, 0.22, 0)
		if cam.is_position_behind(at):
			continue
		var p := cam.unproject_position(at) / root_scale()
		var wide := 46.0 if o.most < 100.0 else 74.0
		draw_rect(Rect2(p.x - wide * 0.5 - 2, p.y - 2, wide + 4, 9), Color(0, 0, 0, 0.6))
		draw_rect(Rect2(p.x - wide * 0.5, p.y, wide * o.hp / o.most, 5), Color("d24b34"))
		if o.open():
			draw_rect(Rect2(p.x - wide * 0.5 - 2, p.y - 2, wide + 4, 9), Look.AMBER, false, 2.0)
	for i in b.nests.size():
		var n: Dictionary = b.nests[i]
		if n.dead or not n.woken or n.at.distance_to(_f.pos) > 12.0:
			continue
		var at := Vector3(n.at.x, 1.95, n.at.y)
		if cam.is_position_behind(at):
			continue
		var p := cam.unproject_position(at) / root_scale()
		draw_rect(Rect2(p.x - 62, p.y - 3, 124, 12), Color(0, 0, 0, 0.6))
		var ward := b.nest_wards(i) > 0
		draw_rect(Rect2(p.x - 60, p.y - 1, 120 * n.hp / n.most, 8), Color("8d8478") if ward else Color("ff7a34"))
		if ward:
			draw_string(Look.font("strong"), Vector2(p.x - 120, p.y - 8), Lang.say("HUD_WARDED"), HORIZONTAL_ALIGNMENT_CENTER, 240, 17, Color(Look.PAPER, 0.85))

func root_scale() -> float:
	return hud.root.scale.x

func _boss_bar(b: Battle, delta: float) -> void:
	if not b.boss or b.over != "":
		return
	var v := b.boss.hp / b.boss.most
	_boss = lerpf(_boss, v, 1.0 - exp(-18.0 * delta))
	var shut := b.boss is Weaver and (b.boss as Weaver).dolls > 0
	_boss_slow = maxf(v, move_toward(_boss_slow, v, delta * 0.12))
	var w := 520.0
	var r := Rect2(size.x * 0.5 - w * 0.5, 148, w, 14)
	_plank(r)
	draw_rect(Rect2(r.position, Vector2(w * _boss_slow, 14)), Color("e9dcc0", 0.7))
	draw_rect(Rect2(r.position, Vector2(w * _boss, 14)), Color("a3201a") if not shut else Color("8d8478"))
	for cut: float in [Widow.TEAR, Widow.LAST] if b.boss is Widow else ([Weaver.SPLIT, Weaver.LAST] if b.boss is Weaver else [Serpent.GROUND, Serpent.MOON]):
		draw_rect(Rect2(r.position.x + w * cut - 1.5, r.position.y - 3, 3, 20), Color(0, 0, 0, 0.8))
	if b.boss.open():
		draw_rect(r.grow(4), Look.AMBER, false, 2.5)
	# How close the noise is to bringing it down.
	var s := b.boss as Serpent
	_noise = lerpf(_noise, clampf(s.noise, 0.0, 1.0) if s and s.up and s.state != "swallow" else 0.0, 1.0 - exp(-14.0 * delta))
	if _noise > 0.02:
		var q := Rect2(size.x * 0.5 - 130.0, 172, 260, 8)
		_plank(q)
		draw_rect(Rect2(q.position, Vector2(q.size.x * _noise, q.size.y)), Look.AMBER)
		draw_string_outline(Look.font("strong"), Vector2(q.position.x - 208, 181), Lang.say("HUD_NOISE"), HORIZONTAL_ALIGNMENT_RIGHT, 196, 18, 5, Color(0, 0, 0, 0.7))
		draw_string(Look.font("strong"), Vector2(q.position.x - 208, 181), Lang.say("HUD_NOISE"), HORIZONTAL_ALIGNMENT_RIGHT, 196, 18, Look.AMBER)

func _floating() -> void:
	var cam: Camera3D = hud.night.eye.camera
	for n: Dictionary in _numbers:
		if cam.is_position_behind(n.at):
			continue
		var p := cam.unproject_position(n.at + Vector3(0, n.t * 0.8, 0)) / root_scale()
		var a := clampf((0.9 - n.t) * 3.0, 0.0, 1.0)
		var px := 32 if n.crit else 22
		var s := str(int(round(n.n))) if n.n >= 1.0 else ""
		if n.note != "":
			s = (s + "  " + n.note).strip_edges()
		draw_string_outline(Look.font("strong"), p + Vector2(-90, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 180, px, 6, Color(0, 0, 0, 0.6 * a))
		draw_string(Look.font("strong"), p + Vector2(-90, 0), s, HORIZONTAL_ALIGNMENT_CENTER, 180, px, Color(Look.AMBER if n.crit else Look.PAPER, a))
