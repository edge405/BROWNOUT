class_name TownMapCard
extends Control
## The barangay drawn like a hand-made map. Shows where you are, and in the morning, where everything went.

const PAPER := Color("d6c9a4")
const INK := Color("3a3226")
const HUES := {aswang = Color("b23a2a"), white = Color("e9edf0"), tikbalang = Color("7a4a22"), tiktik = Color("3a3a3a"), manananggal = Color("9b2f6d"), kapre = Color("4d3a20")}

var me := Vector2.INF
var heading := 0.0
var goal := Vector2.INF
var trails: Array = []       ## From TownSim.trails.
var reveal := 1.0            ## 0..1 of the night, for playback.
var labels := true
var marks: Array = []        ## Log events with x, z, t and k, shown once the playback reaches them.
var length := 1.0
const BAD := ["harm", "folk_lost", "turned_away", "walked_off", "wrong_item"]

func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _spot(p: Vector2) -> Vector2:
	return (p - TownMap.BOUNDS.position) / TownMap.BOUNDS.size * size

func _box(r: Rect2, c: Color, fill := true) -> void:
	var a := _spot(r.position)
	var q := Rect2(a, _spot(r.end) - a)
	if fill:
		draw_rect(q, c)
	draw_rect(q, INK, false, 1.5)

func _word(p: Vector2, text: String, px := 15, c := INK) -> void:
	text = Lang.t(text)
	var f := Look.font("hand")
	var w := f.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := _spot(p) - Vector2(w * 0.5, -px * 0.3)
	at.x = clampf(at.x, 5.0, size.x - w - 5.0)
	draw_string(f, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, px, c)

func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), PAPER)
	draw_rect(Rect2(_spot(Vector2(-33, -7.7)), Vector2(size.x, 6.2 / TownMap.BOUNDS.size.y * size.y)), PAPER.darkened(0.14))
	draw_rect(Rect2(Vector2.ZERO, size), INK, false, 3.0)
	for h: Dictionary in TownMap.HOUSES:
		_box(h.rect, PAPER.darkened(0.24))
	for h: Dictionary in TownMap.HALLS:
		_box(h.rect, Color("a88f63"))
	_box(Rect2(-3.2, -0.3, 6.4, 5.3), Color("c79037"))
	_box(Rect2(-0.72, 5.0, 4.24, 3.8), PAPER.darkened(0.1))
	for i in TownMap.TREES.size():
		draw_circle(_spot(TownMap.TREES[i]), size.x * 0.026, Color("6b7a4a"))
		draw_arc(_spot(TownMap.TREES[i]), size.x * 0.026, 0, TAU, 20, INK, 1.5)
	for p in TownMap.bananas():
		draw_circle(_spot(p), 2.0, Color("6b7a4a"))
	for l in TownMap.LAMPS:
		draw_circle(_spot(l), 3.0, Color("e2a92f"))
	draw_circle(_spot(TownMap.WELL), 6.0, Color("5c5a55"))
	if labels:
		for w: Array in [[Vector2(0, 2.4), "Tindahan"], [Vector2(-3.5, -12.6), "Brgy. Hall"], [Vector2(18, -29), "Kapilya"], [Vector2(15.2, 19), "Lumang bahay"], [Vector2(1.6, 22.4), "Balon"], [Vector2(-1, -27), "Plaza"], [Vector2(-29.4, -8.4), "Transformer"], [Vector2(-20, -30), "Balete"]]:
			_word(w[0], w[1])
		for i in TownMap.HOUSES.size():
			var h: Dictionary = TownMap.HOUSES[i]
			_word((h.rect as Rect2).get_center(), {"berto": "Berto", "nena": "Nena", "dado": "Dado", "ising": "Ising", "tess": "Tess", "joy": "Joy", "boyet": "Boyet", "botika": "Botika", "barbero": "Barbero", "kap": "Kapitan"}[h.id], 13)
	_trails()
	_marks()
	if goal != Vector2.INF:
		draw_arc(_spot(goal), 9.0 + 2.0 * sin(Time.get_ticks_msec() * 0.005), 0, TAU, 24, Color("b23a2a"), 3.0)
	if me != Vector2.INF:
		var at := _spot(me)
		var f := Vector2(-sin(heading), -cos(heading))
		draw_colored_polygon(PackedVector2Array([at + f * 11.0, at + f.orthogonal() * 6.0 - f * 6.0, at - f * 3.0, at - f.orthogonal() * 6.0 - f * 6.0]), Color("b23a2a"))

func _marks() -> void:
	for e: Dictionary in marks:
		if not e.has("x") or float(e.t) > reveal * length or float(e.x) == 0.0 and float(e.z) == 0.0:
			continue
		var p := _spot(Vector2(e.x, e.z))
		if e.k in BAD:
			for d: Vector2 in [Vector2(6, 6), Vector2(-6, 6)]:
				draw_line(p - d, p + d, Color("b23a2a"), 3.0)
		else:
			draw_circle(p, 4.5, Color("3f7d4c"))
			draw_arc(p, 4.5, 0, TAU, 16, INK, 1.0)

func _trails() -> void:
	var last := {}
	var n := int(trails.size() * clampf(reveal, 0.0, 1.0))
	for i in n:
		var here := {}
		for r: Array in trails[i]:
			var key := str(r[0]) + str(r[1])
			var p := Vector2(r[2], r[3])
			here[key] = p
			var c: Color = [Color("1f5fa8"), Color("2f7a45")][(int(r[1]) - 1) % 2] if int(r[0]) == 0 else HUES.get(r[1], INK)
			if last.has(key) and (last[key] as Vector2).distance_to(p) < 9.0:
				draw_line(_spot(last[key]), _spot(p), Color(c, 0.75), 2.0, true)
			if i == n - 1:
				draw_circle(_spot(p), 5.0, c)
		last = here
