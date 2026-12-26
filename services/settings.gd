extends Node
## Autoload "Settings". Player preferences, validated on load and saved on change.

signal changed

const DEFAULTS := {
	"sensitivity": 0.5, "invert_y": false, "fov": 72.0, "bob": true, "shake": true,
	"master": 0.8, "music": 0.7, "sfx": 0.9, "quality": 1, "fullscreen": false, "vsync": true,
	"brightness": 1.0, "cues": true,
	"language": "en", "numbers": true, "hints": true, "seen_basics": false, "ui_scale": 1.0,
}
const CHOICES := {"language": ["en", "fil", "hil"]}
const RANGES := {"sensitivity": [0.05, 1.5], "fov": [60.0, 95.0], "master": [0.0, 1.0], "music": [0.0, 1.0], "sfx": [0.0, 1.0], "quality": [0, 2], "brightness": [0.7, 1.6], "ui_scale": [0.8, 1.3]}

var values := DEFAULTS.duplicate()
var keys := {}         ## Action to the key or button the player chose for it, as Controls writes it.
var profile := ""      ## Tests pass --profile=name so they never touch the player's files.
var fresh := false     ## Nothing was saved yet: the first start on this computer.
var _dirty := false

func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--profile="):
			profile = a.trim_prefix("--profile=").validate_filename() + "_"
	for bus: String in ["Music", "Sfx"]:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
	var limiter := AudioEffectHardLimiter.new()
	limiter.ceiling_db = -1.0
	AudioServer.add_bus_effect(0, limiter)
	load_file()

func path() -> String:
	return "user://%ssettings.cfg" % profile

func load_file() -> void:
	values = DEFAULTS.duplicate()
	var f := ConfigFile.new()
	fresh = f.load(path()) != OK
	_dirty = _dirty or fresh
	if not fresh:
		for key: String in DEFAULTS:
			values[key] = _clean(key, f.get_value("settings", key, DEFAULTS[key]))
		keys = {}
		if f.has_section("keys"):
			for action in f.get_section_keys("keys"):
				keys[action] = str(f.get_value("keys", action, ""))
	apply()

func _clean(key: String, v: Variant) -> Variant:
	var d: Variant = DEFAULTS[key]
	if CHOICES.has(key):
		return v if v in CHOICES[key] else d
	if d is bool:
		return v if v is bool else d
	if not (v is float or v is int) or is_nan(float(v)):
		return d
	var r: Array = RANGES[key]
	return clampi(int(v), r[0], r[1]) if d is int else clampf(float(v), r[0], r[1])

func put(key: String, v: Variant) -> void:
	values[key] = _clean(key, v)
	_dirty = true
	apply()

func reset() -> void:
	var language: String = values.language
	values = DEFAULTS.duplicate()
	values.language = language
	_dirty = true
	apply()

func apply() -> void:
	for pair: Array in [["Master", "master"], ["Music", "music"], ["Sfx", "sfx"]]:
		var i := AudioServer.get_bus_index(pair[0])
		var level: float = values[pair[1]]
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(level, 0.0001)))
		AudioServer.set_bus_mute(i, level <= 0.001)
	if DisplayServer.get_name() != "headless":
		var want := DisplayServer.WINDOW_MODE_FULLSCREEN if values.fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
		var now := DisplayServer.window_get_mode()
		if values.fullscreen != (now == DisplayServer.WINDOW_MODE_FULLSCREEN or now == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN):
			DisplayServer.window_set_mode(want)
		# Even the same value makes the driver rebuild the window's pictures, so only real changes are passed on.
		var sync := DisplayServer.VSYNC_ENABLED if values.vsync else DisplayServer.VSYNC_DISABLED
		if DisplayServer.window_get_vsync_mode() != sync:
			DisplayServer.window_set_vsync_mode(sync)
	_quality()
	Lang.use(values.language)
	changed.emit()

func _quality() -> void:
	var vp := get_viewport()
	if not vp:
		return
	var q: int = values.quality
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR if q < 2 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = [0.60, 0.77, 1.0][q]
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	vp.positional_shadow_atlas_size = [1024, 2048, 4096][q]
	RenderingServer.positional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM][q])

func save_file() -> void:
	var f := ConfigFile.new()
	for key: String in values:
		f.set_value("settings", key, values[key])
	for action: String in keys:
		f.set_value("keys", action, keys[action])
	if f.save(path()) != OK:
		push_warning("Could not save settings")
	_dirty = false

func _process(_d: float) -> void:
	if _dirty and not Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT):
		save_file()

func _exit_tree() -> void:
	if _dirty:
		save_file()

func touch() -> void:
	_dirty = true
