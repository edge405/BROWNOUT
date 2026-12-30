class_name BattleScape
extends TownScape
## The barangay lit for a fight: dusk first, then a high moon through broken cloud that keeps outlines readable.

var dusk := 1.0                      ## 1 while the sun is going, 0 at night. The night eases it down.
var alarm := 0.0                     ## 0..1, warms the sky while the widow is out.
var full := 0.0                      ## A whole moon in a gap in the cloud.
var eaten := 0.0                     ## 0..1, how much of it the serpent has.
var _moon := DirectionalLight3D.new()

func _ready() -> void:
	super()
	_moon.light_color = Color("a9c4f0")
	_moon.rotation_degrees = Vector3(-52, 205, 0)
	_moon.directional_shadow_max_distance = 26.0
	_moon.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_moon.shadow_opacity = 0.85
	add_child(_moon)
	_shadows()
	Settings.changed.connect(_shadows)

func _shadows() -> void:
	_moon.shadow_enabled = Settings.values.quality >= 1

func _apply_quality() -> void:
	super()
	env.volumetric_fog_density *= 0.6

func _tint() -> void:
	super()
	var night := (1.0 - _dawn) * (1.0 - dusk)
	env.ambient_light_color = Color("7088b4").lerp(Color("c98d78"), dusk * 0.7).lerp(Color("f0c9a8"), _dawn)
	env.ambient_light_energy = 0.62 + 0.22 * dusk + 0.35 * _dawn + _flash * 0.25
	env.fog_density = lerpf(0.017, 0.012, dusk) * sky.fog * (1.0 - 0.6 * _dawn)
	env.fog_light_color = Color("24365a").lerp(Color("a8685a"), dusk).lerp(Color("c69a86"), _dawn).lerp(Color("5a1c20"), alarm * 0.45).lerp(Color("7f93b5"), _flash * 0.4)
	env.background_color = env.fog_light_color.darkened(0.25)
	_moon.light_color = Color("a9c4f0").lerp(Color("ff9d6b"), dusk).lerp(Color("d88a86"), alarm * 0.35)
	_moon.light_energy = (0.62 + 0.30 * full) * night * (1.0 - 0.72 * eaten) + 0.55 * dusk + _flash * 0.5
	if eaten > 0.0:
		env.ambient_light_color = env.ambient_light_color.lerp(Color("9a5a58"), eaten * 0.55 * night)
		env.fog_light_color = env.fog_light_color.lerp(Color("3c1418"), eaten * 0.5 * night)
		_moon.light_color = _moon.light_color.lerp(Color("ff6a4a"), eaten)
	storm.moon(full * (1.0 - dusk) * (1.0 - _dawn), eaten)
	_sun.light_energy *= 0.6
	_shade_sky(_flash, sky.wind / 8.0)

## Doors stand open in the watch; nobody has time to shut them.
func ready_state() -> Dictionary:
	var d: Array = []
	for i in TownMap.DOORS.size():
		d.append(1)
	var c: Array = []
	for i in TownMap.CAMS.size():
		c.append(false)
	return {doors = d, cams = c, grid = true}
