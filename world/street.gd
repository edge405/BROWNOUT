class_name Street
extends Node3D
## The lane outside, the storm over it, and the light of the whole scene.

## Who lives opposite the window.
const ACROSS: Array[Dictionary] = [
	{id = "tess", rect = Rect2(-10.0, -13.2, 6.0, 6.0), door = Vector2(-7.0, -6.7), face = 1, wall = "paint", tint = "9a7f86", salt = 4},
	{id = "joy", rect = Rect2(-2.7, -13.2, 6.0, 6.0), door = Vector2(0.35, -6.7), face = 1, wall = "paint", tint = "7f94a0", salt = 3},
	{id = "boyet", rect = Rect2(4.7, -13.2, 6.5, 6.0), door = Vector2(7.4, -6.7), face = 1, wall = "block", tint = "85807a", salt = 6},
]

var env := Environment.new()
var _sun := DirectionalLight3D.new()
var _rim := OmniLight3D.new()
var _rain: Array[GPUParticles3D] = []
var _windows: Array = []
var _flash := 0.0
var _next_flash := 9.0
var _dawn := 0.0
var _dawning := false
var _lights_on := true
var _thunder_in := -1.0
var _thunder_db := -7.0
var _restrike := 0.0
var storm := Storm.new()
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.seed = 91
	add_child(storm)
	var b := MeshBatch.new()
	_build_lane(b)
	b.commit(self)
	_atmosphere()
	_weather_parts()
	Settings.changed.connect(_apply_quality)
	_apply_quality()

## Overridden by the barangay, which has a whole town to draw.
func _build_lane(b: MeshBatch) -> void:
	b.box("asphalt", Vector3(0, -0.06, -5.2), Vector3(26, 0.1, 9.4), Color("b4b8bf"), Basis.IDENTITY, 0.0)
	b.box("cement", Vector3(0, -0.02, -0.95), Vector3(9, 0.09, 1.1), Color("85857f"))
	for h: Dictionary in ACROSS:
		_windows.append_array(Homes.new(b, h, h.salt).light(self))
	Roadside.drain(b, -6.75, 13.0, [-7.0, 0.35, 7.4] as Array[float])
	for i in 9:
		var x := -11.0 + i * 2.7
		if absf(x - 0.35) > 1.2:
			Plants.tuft(b, Vector3(x, 0, -6.42), 0.25 + 0.12 * sin(i * 2.1), i)
	for i in 6:
		Plants.coconut(b, Vector3(-14.0 + i * 5.6, 0, -15.5 - 1.5 * sin(i * 2.0)), 7.5 + sin(i * 1.7), i)
	for x: float in [-3.6, 4.4]:
		b.rod("cement", Vector3(x, 0, -4.9), Vector3(x + 0.05, 6.2, -4.95), 0.11, Color("8c8a84"), 10)
		b.box("wood", Vector3(x, 5.5, -4.95), Vector3(1.5, 0.09, 0.09), Color("5d4030"))
	for k in 4:
		for s in 12:
			var f := func(t: float) -> Vector3: return Vector3(lerpf(-13, 13, t), 5.45 + k * 0.10 - 0.55 * sin(fmod(t * 3.25 + 0.05, 1.0) * PI), -4.9 - k * 0.09)
			b.rod("dark", f.call(s / 12.0), f.call((s + 1) / 12.0), 0.011, Color("0c0d0f"), 4)
	Roadside.tricycle(b, Vector3(-3.1, 0, -4.6))
	Plants.banana(b, Vector3(4.05, 0, -7.6), 3)

func _weather_parts() -> void:
	_make_rain(Vector3(0, 4.2, -3.6), Vector3(6.5, 0.1, 2.5), 900, 0.62)
	_make_rain(Vector3(0.4, 4.2, 7.0), Vector3(1.7, 0.1, 1.5), 160, 0.55)
	_eaves()
	_rain.append(storm.splashes(Vector3(0, 0.0, -3.6), Vector2(6.0, 2.2), 240))

func _atmosphere() -> void:
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 5.0
	env.tonemap_exposure = 1.45
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.glow_enabled = true
	env.glow_intensity = 0.55
	env.glow_bloom = 0.06
	env.glow_hdr_threshold = 1.05
	env.volumetric_fog_albedo = Color("a8b4c2")
	env.volumetric_fog_length = 14.0
	env.volumetric_fog_ambient_inject = 0.0
	env.ssao_radius = 0.7
	env.ssao_intensity = 2.4
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.05
	env.adjustment_saturation = 0.92
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	_sun.rotation_degrees = Vector3(-48, 158, 0)
	_sun.light_color = Color("86a6d8")
	_sun.shadow_enabled = false
	add_child(_sun)
	# A cold edge on whoever stands at the window: skyglow bounced off the wet lane.
	_rim.position = Vector3(0.9, 2.15, -2.1)
	_rim.light_color = Color("7fa3d6")
	_rim.omni_range = 3.6
	_rim.light_energy = 0.75
	add_child(_rim)
	_tint()

func _apply_quality() -> void:
	var q: int = Settings.values.quality
	env.volumetric_fog_enabled = q >= 1
	env.volumetric_fog_density = 0.028
	env.ssao_enabled = q >= 1
	env.ssr_enabled = q >= 2
	env.glow_enabled = true
	for r in _rain:
		r.amount_ratio = [0.55, 0.8, 1.0][q]
	env.adjustment_brightness = Settings.values.brightness

func _make_rain(at: Vector3, box: Vector3, amount: int, life: float) -> void:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = box
	m.direction = Vector3(-0.09, -1, 0.03)
	m.spread = 1.5
	m.initial_velocity_min = 7.0
	m.initial_velocity_max = 9.0
	m.gravity = Vector3(0, -3, 0)
	p.process_material = m
	p.amount = amount
	p.lifetime = life
	p.preprocess = life
	var streak := QuadMesh.new()
	streak.size = Vector2(0.006, 0.26)
	var sm := StandardMaterial3D.new()
	sm.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	sm.albedo_color = Color(0.72, 0.80, 0.90, 0.16)
	sm.emission_enabled = true
	sm.emission = Color(0.16, 0.20, 0.26)
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	p.transform_align = GPUParticles3D.TRANSFORM_ALIGN_Z_BILLBOARD_Y_TO_VELOCITY
	sm.cull_mode = BaseMaterial3D.CULL_DISABLED
	# Drops right against the lens would read as white bars.
	sm.distance_fade_mode = BaseMaterial3D.DISTANCE_FADE_PIXEL_ALPHA
	sm.distance_fade_min_distance = 0.7
	sm.distance_fade_max_distance = 2.2
	streak.material = sm
	p.draw_pass_1 = streak
	p.position = at
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-8, -6, -4), Vector3(16, 8, 8))
	add_child(p)
	_rain.append(p)

func _eaves() -> void:
	# Water pouring off the corrugations just outside the window.
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(3.2, 0.01, 0.02)
	m.direction = Vector3.DOWN
	m.spread = 1.0
	m.initial_velocity_min = 0.2
	m.initial_velocity_max = 0.5
	m.gravity = Vector3(0, -9.0, 0)
	p.process_material = m
	p.amount = 130
	p.lifetime = 0.8
	p.preprocess = 1.0
	p.draw_pass_1 = _rain[0].draw_pass_1.duplicate()
	(p.draw_pass_1 as QuadMesh).size = Vector2(0.007, 0.10)
	p.position = Vector3(0, 2.86, -1.18)
	add_child(p)
	_rain.append(p)

# --- weather events

func lightning(strength := 1.0) -> void:
	_flash = strength
	_restrike = _rng.randf_range(0.10, 0.22) if _rng.randf() < 0.6 else 0.0
	storm.strike = Vector2.from_angle(_rng.randf() * TAU)
	# Light first, sound after: the further off, the later and the softer.
	_thunder_in = lerpf(3.4, 0.4, strength) + _rng.randf_range(0.0, 0.5)
	_thunder_db = lerpf(-15.0, -5.0, strength)

func set_town_power(on: bool) -> void:
	_lights_on = on

func dawn() -> void:
	_dawning = true

func skip_to_morning() -> void:
	_dawn = 0.85

func _process(delta: float) -> void:
	_next_flash -= delta
	if _next_flash <= 0.0 and not _dawning:
		_next_flash = _rng.randf_range(13.0, 30.0)
		lightning(_rng.randf_range(0.5, 1.0))
	if _thunder_in > 0.0:
		_thunder_in -= delta
		if _thunder_in <= 0.0:
			Sfx.any("thunder", 3, get_viewport().get_camera_3d().global_position + Vector3(storm.strike.x, 0.5, storm.strike.y) * 3.5, _thunder_db + 6.0)
	_flash = maxf(0.0, _flash - delta * 2.4)
	if _restrike > 0.0:
		_restrike -= delta
		if _restrike <= 0.0:
			_flash = maxf(_flash, 0.75)
	if _dawning:
		_dawn = minf(1.0, _dawn + delta / 5.0)
	Homes.keep_lights(_windows, _lights_on)
	_tint()

func _tint() -> void:
	var f := _flash * (0.6 + 0.4 * sin(_flash * 40.0))
	var sky := Color("0a1120").lerp(Color("c98f78"), _dawn)
	env.background_color = sky.lerp(Color("8fa6cc"), f * 0.7)
	env.ambient_light_color = Color("5f7598").lerp(Color("f0c9a8"), _dawn)
	env.ambient_light_energy = 0.26 + _dawn * 0.40 + f * 0.30
	env.fog_light_color = Color("141d2c").lerp(Color("c69a86"), _dawn).lerp(Color("7f93b5"), f * 0.5)
	env.fog_density = 0.045 - 0.03 * _dawn
	_sun.light_color = Color("86a6d8").lerp(Color("ffc08a"), _dawn)
	_sun.light_energy = 0.10 + _dawn * 0.8 + f * 1.8
	_rim.light_energy = 1.3 * (1.0 - _dawn) + f * 1.5
	_sun.rotation = Vector3(-0.72, lerp_angle(deg_to_rad(158), atan2(storm.strike.x, storm.strike.y), clampf(f * 3.0, 0.0, 1.0) * (1.0 - _dawn)), 0)
	_shade_sky(f, 0.0)
	for r in _rain:
		if _dawn > 0.05:
			r.emitting = false

func _shade_sky(flash: float, gale: float) -> void:
	storm.shade(env.fog_light_color, env.fog_density, _dawn, flash, gale)
