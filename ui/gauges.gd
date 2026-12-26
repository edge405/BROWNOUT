class_name Gauges
extends Control
## Everything on the HUD that is a shape rather than words.

var night: Night
var speaking := false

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
	var c := size * 0.5
	var p := night.player
	var m := night.power.model
	# Crosshair opens up over something usable.
	if p.focus:
		draw_arc(c, 5.0, 0, TAU, 24, Color(Look.AMBER, 0.85), 1.5, true)
	else:
		draw_circle(c, 2.0, Color(1, 1, 1, 0.55))
	if p.refuse_progress > 0.0:
		draw_arc(c, 22.0, -PI * 0.5, -PI * 0.5 + TAU * p.refuse_progress, 40, Look.RED, 4.0, true)
	# Candles.
	for i in RunState.MAX_CANDLES:
		var at := Vector2(41 + i * 25, 112)
		var lit := i < night.run.candles
		draw_rect(Rect2(at + Vector2(-4, 0), Vector2(8, 18)), Color(Look.PAPER, 0.9 if lit else 0.25))
		if lit:
			draw_colored_polygon(PackedVector2Array([at + Vector2(-4, -4), at + Vector2(0, -16 - sin(night.clock * 9.0 + i) * 1.5), at + Vector2(4, -4), at + Vector2(0, -1)]), Look.AMBER)
	# Battery and fuel.
	var y := size.y - 44.0
	var low := m.battery < 0.2
	draw_rect(Rect2(36, y - 5, 30, 15), Color(Look.PAPER, 0.8), false, 2.0)
	draw_rect(Rect2(66, y - 1, 3, 7), Color(Look.PAPER, 0.8))
	draw_rect(Rect2(39, y - 2, 24 * m.battery, 9), Look.RED if low else Look.PAPER)
	_bar(Vector2(80, y), 110, m.battery, Look.RED if low and fmod(night.clock, 0.8) < 0.4 else (Look.AMBER if m.lit() else Look.DIM))
	if m.allowed:
		var fy := y - 28.0
		draw_rect(Rect2(41, fy - 6, 17, 18), Look.GREEN if m.running else Color(Look.DIM, 0.7), false, 2.0)
		draw_line(Vector2(61, fy - 3), Vector2(66, fy + 1), Look.DIM, 2.0)
		draw_line(Vector2(66, fy + 1), Vector2(66, fy + 11), Look.DIM, 2.0)
		_bar(Vector2(80, fy), 110, m.fuel, Look.GREEN if m.running else Look.DIM)
	# The visual twin of the ticking: bigger means louder, which means farther.
	var b := night.roof.brain
	if Settings.values.cues and b.ticking() and not "tahimik" in night.run.mods and not m.running:
		var o := Vector2(54, y - 74)
		for k in 3:
			if night.roof.pulse > k * 0.28:
				draw_arc(o, 6.0 + k * 7.0, -PI * 0.8, -PI * 0.2, 14, Color(Look.PAPER, 0.85 - k * 0.2), 2.0, true)
		draw_circle(o, 2.5, Look.PAPER)
	# Patience.
	var w := night.window
	if w.phase == WindowService.Phase.WAITING and not "tahimik" in night.run.mods:
		var q := w.quality()
		_bar(Vector2(c.x - 130, size.y - 30), 260, q, Look.RED if q < 0.3 else Look.AMBER, 4.0)
	# Starter cord.
	if m.pull >= 0.0:
		var r := Rect2(c.x - 170, c.y + 70, 340, 18)
		draw_rect(r.grow(3), Color(0, 0, 0, 0.7))
		draw_rect(r, Color(0.25, 0.22, 0.2))
		draw_rect(Rect2(r.position.x + r.size.x * PowerModel.GOOD.x, r.position.y, r.size.x * (PowerModel.GOOD.y - PowerModel.GOOD.x), r.size.y), Color("5d9a50"))
		draw_rect(Rect2(r.position.x + r.size.x * m.pull - 3, r.position.y - 7, 6, r.size.y + 14), Look.PAPER)
