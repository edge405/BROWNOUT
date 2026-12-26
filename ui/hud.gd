class_name Hud
extends HudBase
## Interface for the story nights. Reads the night; never changes it.

var night: Night

func _make_gauges() -> Control:
	var g := Gauges.new()
	g.night = night
	return g

func _card_words() -> Array:
	return [String(night.config.title).to_upper(), "11:00 PM   ·   Quota P%d" % night.config.quota]

func _fill_notes(to: VBoxContainer) -> void:
	to.add_child(Look.label("MGA BILIN NI LOLA", 34, Look.AMBER, "title"))
	for t: String in night.config.tells:
		to.add_child(Look.label(Nights.TELLS[t].rule, 25, Look.PAPER, "strong"))
		to.add_child(Look.label(Nights.TELLS[t].en, 20, Look.DIM))
	if night.config.tiktik > 0.0:
		to.add_child(Look.label("Mahinang tiktik, malapit na.", 25, Look.PAPER, "strong"))
		to.add_child(Look.label("Faint ticking is close. Hold light on the roof gap, lay salt under it, or hide.", 20, Look.DIM))
	to.add_child(HSeparator.new())
	for s: String in ["E  use, take, hand over        Q (hold)  shut the window on them", "F  flashlight        R  use batteries or salt in hand", "Shift  run        C  crouch, hide under the counter"]:
		to.add_child(Look.label(s, 20, Look.DIM))

func _process(delta: float) -> void:
	var quiet: bool = "tahimik" in night.run.mods
	var english: bool = Settings.values.english and not quiet
	_tick_messages(delta, quiet, english)
	_title.text = night.config.title
	_clock.text = clock_text(night.clock, night.config.length)
	_score.text = str(night.run.score())
	var m := Scoring.multiplier(night.run.acc.streak)
	_mult.text = "x%.1f   sunod %d" % [m, night.run.acc.streak] if night.run.acc.streak > 1 else ""
	_till.text = "P%d / %d" % [night.pesos_tonight, night.config.quota]
	_till.add_theme_color_override("font_color", Look.GREEN if night.pesos_tonight >= night.config.quota else Look.DIM)
	var f := night.player.focus
	_show_prompt(f.prompt.call() if f and not night.ending else "", english)
	_notes.visible = Input.is_action_pressed("notes") and not night.ending
	var b := night.roof.brain
	_tick_veil(delta, 0.5 if b and b.state >= TiktikBrain.State.CORNER else 0.0)
	_tick_card(delta, night.ending, night.failed != "")

func speak(who: String, line: String, en: String, seconds := 3.5) -> void:
	super(who, line, en, 60.0 if night.window.phase == WindowService.Phase.WAITING else seconds)
