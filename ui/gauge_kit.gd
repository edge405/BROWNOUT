class_name GaugeKit
extends Control
## Shapes both kinds of night draw on the HUD: candles, lamp, fuel, reticle, starter cord.

func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func _process(_d: float) -> void:
	queue_redraw()

func _bar(at: Vector2, width: float, value: float, color: Color, height := 6.0) -> void:
	draw_rect(Rect2(at - Vector2(2, 2), Vector2(width + 4, height + 4)), Color(0, 0, 0, 0.55))
	draw_rect(Rect2(at, Vector2(width * clampf(value, 0, 1), height)), color)

## Opens up over something usable.
func _reticle(c: Vector2, usable: bool) -> void:
	if usable:
		draw_arc(c, 6.0, 0, TAU, 28, Color(0, 0, 0, 0.5), 3.5, true)
		draw_arc(c, 6.0, 0, TAU, 28, Look.AMBER, 1.8, true)
	else:
		draw_circle(c, 3.0, Color(0, 0, 0, 0.35))
		draw_circle(c, 1.8, Color(1, 1, 1, 0.6))

func _ring(c: Vector2, value: float, color: Color, radius := 22.0) -> void:
	draw_arc(c, radius, 0, TAU, 40, Color(0, 0, 0, 0.4), 6.0, true)
	draw_arc(c, radius, -PI * 0.5, -PI * 0.5 + TAU * clampf(value, 0.0, 1.0), 40, color, 4.0, true)

## Wax burns lower the fewer are left; spent ones are stubs with a thread of smoke.
func _candles(left: int, most: int, t: float) -> void:
	for i in most:
		var foot := Vector2(47 + i * 30, 140)
		var lit := i < left
		var tall := 30.0 if lit else 7.0
		var wax := Color("e9dcc0") if lit else Color("8b8069")
		draw_set_transform(foot, 0.0, Vector2(1.0, 0.35))
		draw_circle(Vector2.ZERO, 11.0, Color(0, 0, 0, 0.45))
		draw_circle(Vector2(0, -2), 9.0, wax.darkened(0.35))
		draw_set_transform(Vector2.ZERO)
		var top := foot.y - tall
		draw_colored_polygon(PackedVector2Array([Vector2(foot.x - 5, foot.y), Vector2(foot.x - 4.5, top + 2), Vector2(foot.x + 1, top), Vector2(foot.x + 4.5, top + 3), Vector2(foot.x + 5.5, foot.y)]), wax)
		draw_line(Vector2(foot.x - 3.6, top + 3), Vector2(foot.x - 4.0, foot.y), wax.lightened(0.25), 1.5)
		if lit:
			draw_line(Vector2(foot.x + 3.0, top + 3), Vector2(foot.x + 3.0, top + 13 + i * 3), wax.lightened(0.12), 3.0)
			var lean := sin(t * 5.3 + i * 2.1) * 1.4 + sin(t * 13.0 + i) * 0.6
			var high := 13.0 + sin(t * 9.0 + i * 1.7) * 1.4
			var root := Vector2(foot.x, top - 1)
			for k in 4:
				draw_circle(root + Vector2(0, -6), 20.0 - k * 4.5, Color(1.0, 0.62, 0.22, 0.05))
			draw_colored_polygon(PackedVector2Array([root, root + Vector2(-3.6, -4), root + Vector2(lean - 1.2, -high + 3), root + Vector2(lean, -high), root + Vector2(lean + 1.0, -high + 3), root + Vector2(3.6, -4)]), Look.AMBER)
			draw_colored_polygon(PackedVector2Array([root, root + Vector2(-1.8, -3), root + Vector2(lean * 0.5, -high * 0.55), root + Vector2(1.8, -3)]), Color("fff3cf"))
		else:
			var smoke := PackedVector2Array()
			for k in 9:
				smoke.append(Vector2(foot.x + sin(t * 1.3 + k * 0.7 + i) * k * 0.55, top - 1 - k * 3.0))
			draw_polyline(smoke, Color(Look.DIM, 0.28), 1.4, true)

## Two dry cells that empty from the right.
func _lamp(y: float, value: float, lit: bool, t: float) -> void:
	var low := value < 0.2
	var ink := Look.RED if low else (Look.AMBER if lit else Look.DIM)
	var alarm := low and fmod(t, 0.8) < 0.4
	for i in 2:
		var r := Rect2(36 + i * 62, y - 9, 56, 19)
		draw_rect(r.grow(2), Color(0, 0, 0, 0.55))
		draw_rect(r, Color("2a2722"))
		var full := clampf(value * 2.0 - i, 0.0, 1.0)
		draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(52 * full, 15)), ink.lightened(0.25) if alarm else ink)
		draw_rect(Rect2(r.position + Vector2(2, 3), Vector2(52 * full, 3)), Color(1, 1, 1, 0.22))
		draw_rect(Rect2(r.end.x, y - 4, 4, 9), Color("8d877a"))
		draw_string(Look.font("strong"), Vector2(r.position.x + 41, y + 6), "+", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color(0, 0, 0, 0.55))

func _fuel(y: float, value: float, running: bool) -> void:
	var ink := Look.GREEN if running else Look.DIM
	draw_colored_polygon(PackedVector2Array([Vector2(38, y - 8), Vector2(52, y - 8), Vector2(57, y - 3), Vector2(57, y + 11), Vector2(38, y + 11)]), Color(0, 0, 0, 0.55))
	draw_polyline(PackedVector2Array([Vector2(38, y - 8), Vector2(52, y - 8), Vector2(57, y - 3), Vector2(57, y + 11), Vector2(38, y + 11), Vector2(38, y - 8)]), ink, 2.0, true)
	draw_line(Vector2(42, y - 3), Vector2(53, y + 7), ink, 1.5, true)
	draw_line(Vector2(53, y - 3), Vector2(42, y + 7), ink, 1.5, true)
	_bar(Vector2(68, y - 1), 86, value, ink)

func _pull(c: Vector2, value: float) -> void:
	var r := Rect2(c.x - 170, c.y + 70, 340, 18)
	draw_rect(r.grow(4), Color(0, 0, 0, 0.7))
	draw_rect(r, Color("3a3029"))
	draw_rect(Rect2(r.position.x + r.size.x * PowerModel.GOOD.x, r.position.y, r.size.x * (PowerModel.GOOD.y - PowerModel.GOOD.x), r.size.y), Color("5d9a50"))
	for i in 17:
		draw_line(r.position + Vector2(i * 20 + 4, 14), r.position + Vector2(i * 20 + 14, 4), Color(0, 0, 0, 0.22), 2.0, true)
	draw_rect(Rect2(r.position.x + r.size.x * value - 4, r.position.y - 8, 8, r.size.y + 16), Color(0, 0, 0, 0.6))
	draw_rect(Rect2(r.position.x + r.size.x * value - 2.5, r.position.y - 7, 5, r.size.y + 14), Look.PAPER)

## The visual twin of the ticking. Bigger means louder, which means farther.
func _ticks(o: Vector2, loud: float, beat: float) -> void:
	for k in 3:
		if loud > k * 0.3 and beat > 0.35:
			draw_arc(o, 8.0 + k * 8.0, -PI * 0.8, -PI * 0.2, 14, Color(Look.PAPER, clampf(beat - k * 0.15, 0.0, 1.0)), 2.5, true)
	draw_circle(o, 3.0, Look.RED if loud < 0.1 else Look.PAPER)
