class_name PowerDesk
extends Node
## Connects PowerModel to the bulb, flashlight, generator and their sounds.

var night: Night
var model := PowerModel.new()
var _breaks_at := -1.0
var _flicker := 0.0
var _level := 1.0
var used_generator := false

func setup(n: Night) -> void:
	night = n
	var c := night.config
	model.allowed = c.generator and not "walang_kuryente" in night.run.mods
	model.grid = night.run.night == 0 and night.run.mode == "story"
	if night.run.has("pilak"):
		model.battery_thrift = 0.65
	if night.run.has("langis"):
		model.fuel_thrift = 0.7
	if night.run.night >= 2 or night.run.mode != "story":
		var rng := RandomNumberGenerator.new()
		rng.seed = hash([night.run.run_seed, night.run.night, "breakdown"])
		_breaks_at = c.length * rng.randf_range(0.40, 0.72)
	night.player.light_pressed.connect(_on_light)
	var g := night.store.generator
	Interactable.create(night, "generator", g.global_position + Vector3(0, 0.45, -0.05), Vector3(0.95, 0.95, 0.75), _cord_prompt, _on_cord)
	Interactable.create(night, "fuel", g.global_position + Vector3(-0.87, 0.24, 0.45), Vector3(0.62, 0.50, 0.42), _fuel_prompt, _on_fuel)
	g.set_cans(model.cans)
	night.store.set_fan(model.grid)
	_level = 1.0 if model.grid else 0.0

func _on_light() -> void:
	if model.battery <= 0.0:
		Sfx.play("click", -6.0, 0.8)
		night.hint("Patay na ang baterya. Kumuha sa istante, pindutin ang R.", "Battery dead. Take batteries from the shelf and press R.")
		return
	model.toggle_light()
	Sfx.play("click", -4.0)

func _cord_prompt() -> String:
	if model.running:
		return ""
	if not model.allowed:
		return "Sira ang generator|The generator is dead"
	if model.fuel <= 0.0:
		return "Walang gasolina|Out of fuel. Use a can"
	return "Hilahin!|Pull in the green" if model.pull >= 0.0 else "Hawakan ang tali|Grab the starter cord"

func _on_cord() -> void:
	match model.work_cord():
		"slip":
			Sfx.at("cord_slip", night.store.generator.global_position)
		"catch":
			Sfx.at("cord", night.store.generator.global_position)
			Sfx.at("gen_stop", night.store.generator.global_position, -4.0, 1.3)
			night.hint("Isa pa!", "It caught for a moment. Once more!")
		"start":
			Sfx.at("cord", night.store.generator.global_position)
			Sfx.at("gen_start", night.store.generator.global_position)
			used_generator = true
			night.tally.generator = true

func _fuel_prompt() -> String:
	if model.cans <= 0 or not model.allowed:
		return ""
	return "Puno pa|Tank is still full enough" if model.fuel > 0.6 else "Lagyan ng gasolina|Refuel (%d left)" % model.cans

func _on_fuel() -> void:
	if model.refuel():
		Sfx.at("splash1", night.store.generator.global_position, 0.0, 0.7)
		night.store.generator.set_cans(model.cans)

func brownout() -> void:
	model.grid = false
	Sfx.play("power_out", -2.0)
	_flicker = 0.5
	night.store.set_fan(false)
	night.street.set_town_power(false)

func knock_out() -> void:
	if model.running:
		model.break_down()
		Sfx.at("gen_stop", night.store.generator.global_position)
	_flicker = 0.8

func flicker(seconds: float) -> void:
	_flicker = seconds

func _process(delta: float) -> void:
	var was := model.running
	for e in model.tick(delta):
		if e == "battery_dead":
			Sfx.play("click", -4.0, 0.7)
			night.hint("Naubos ang baterya.", "Your battery died. Batteries are on the right shelf. R to swap.")
		elif e == "generator_stopped":
			night.hint("Naubusan ng gasolina ang generator.", "The generator ran dry.")
	if model.running and _breaks_at > 0.0 and night.clock > _breaks_at:
		_breaks_at = -1.0
		model.break_down()
		night.hint("Tumirik ang generator.", "The generator choked. Two good pulls to restart.")
	if was and not model.running:
		Sfx.at("gen_stop", night.store.generator.global_position)
		_flicker = 0.7
	# Leaving the generator lets go of the cord.
	var g := night.store.generator
	if model.pull >= 0.0 and night.player.global_position.distance_to(g.global_position) > 2.2:
		model.let_go()
	g.pull(maxf(model.pull, 0.0))
	if g.running != model.running:
		g.set_running(model.running)
	var inside := night.player.global_position.z < Store.ROOM_Z
	Sfx.loop("generator", (-9.0 if inside else -1.0) if model.running else -60.0, g.global_position)
	# Bulb.
	_flicker = maxf(0.0, _flicker - delta)
	var want := 1.0 if model.grid else (0.82 if model.running else 0.0)
	if model.running and model.fuel < 0.12:
		want *= 0.65 + 0.35 * signf(sin(night.clock * 21.0))
	if _flicker > 0.0:
		want = 1.0 if fmod(_flicker, 0.13) > 0.08 else 0.05
	_level = lerpf(_level, want, 1.0 - exp(-24.0 * delta))
	night.store.set_bulb(_level)
	var beam := night.player.beam
	beam.visible = model.lit()
	var low := model.battery < 0.14
	beam.light_energy = 9.5 * (1.0 if not low else 0.45 + 0.4 * absf(sin(night.clock * 7.0)) * (0.2 if fmod(night.clock, 1.9) < 0.12 else 1.0))
