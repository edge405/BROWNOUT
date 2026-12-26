class_name Gauges
extends GaugeKit
## Everything on the window nights' HUD that is a shape rather than words.

var night: Night

func _draw() -> void:
	if night.ending:
		return
	var c := size * 0.5
	var p := night.player
	var m := night.power.model
	_reticle(c, p.focus != null)
	if p.refuse_progress > 0.0:
		_ring(c, p.refuse_progress, Look.RED)
	_candles(night.run.candles, RunState.MAX_CANDLES, night.clock)
	var y := size.y - 44.0
	_lamp(y, m.battery, m.lit(), night.clock)
	if m.allowed:
		_fuel(y - 36.0, m.fuel, m.running)
	var b := night.roof.brain
	if Settings.values.cues and b.ticking() and not "tahimik" in night.run.mods and not m.running:
		_ticks(Vector2(54, y - 78), 1.0, night.roof.pulse)
	var w := night.window
	if w.phase == WindowService.Phase.WAITING and not "tahimik" in night.run.mods:
		var q := w.quality()
		_bar(Vector2(c.x - 130, size.y - 26), 260, q, Look.RED if q < 0.3 else Look.AMBER, 4.0)
	if m.pull >= 0.0:
		_pull(c, m.pull)
