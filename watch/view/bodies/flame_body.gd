class_name FlameBody
extends TownBody
## The santelmo: a ball of fire with a face that will not settle.

var p := 0.0
var since := 0.0
var blow := ""
var lit := 0.0
var _core := Node3D.new()
var _ball: MeshInstance3D
var _mat: StandardMaterial3D
var _light := OmniLight3D.new()
var _fire: CPUParticles3D
var _face: Array[MeshInstance3D] = []
var _jolt := 0.0
var _size := 1.0

func _ready() -> void:
	add_child(_core)
	_core.position.y = 0.32
	_ball = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.17
	s.height = 0.36
	s.radial_segments = 18
	s.rings = 10
	_mat = StandardMaterial3D.new()
	_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mat.albedo_color = Color(1.9, 0.95, 0.32)
	_ball.mesh = s
	_ball.material_override = _mat
	_ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_core.add_child(_ball)
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.albedo_color = Color("2a0602")
	for at: Vector3 in [Vector3(0.062, 0.045, 0.145), Vector3(-0.062, 0.045, 0.145), Vector3(0, -0.055, 0.148)]:
		var m := MeshInstance3D.new()
		var o := SphereMesh.new()
		o.radius = 0.026
		o.height = 0.052
		o.radial_segments = 8
		o.rings = 4
		m.mesh = o
		m.material_override = dark
		m.position = at
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_core.add_child(m)
		_face.append(m)
	_fire = WatchFx.flames(0.12, 26)
	_core.add_child(_fire)
	_light.light_color = Color("ff9040")
	_light.omni_range = 7.0
	_light.light_energy = 2.4
	add_child(_light)
	_light.position.y = 0.6

func struck(_dir: Vector3, power: float) -> void:
	_jolt = minf(1.0, _jolt + power)

func dying(amount: float) -> void:
	_size = maxf(0.02, 1.0 + 1.2 * smoothstep(0.0, 0.15, amount) - 2.2 * smoothstep(0.15, 0.6, amount))
	_light.light_energy = 5.0 * (1.0 - amount)
	_fire.emitting = amount < 0.3

func pose(delta: float) -> void:
	_jolt *= exp(-6.0 * delta)
	var swell := 1.0
	if state == "wind":
		swell = 1.0 + (0.9 if blow == "sabog" else 0.45) * p
	elif state == "strike":
		swell = 2.6 if blow == "sabog" else 0.8
	elif state == "stun":
		swell = 0.6
	var now := _size if _size != 1.0 else swell
	_core.scale = _core.scale.lerp(Vector3.ONE * now * (1.0 + 0.06 * sin(time * 17.0)), 1.0 - exp(-14.0 * delta))
	_core.position = Vector3(0.03 * sin(time * 5.0), 0.32 + 0.03 * sin(time * 7.0), 0.02 * sin(time * 6.1)) + Vector3(_jolt * 0.10 * sin(time * 40.0), 0, -_jolt * 0.12)
	_mat.albedo_color = Color(1.9, 0.95, 0.32).lerp(Color(2.4, 2.1, 1.7), clampf(swell - 1.0, 0.0, 1.0)) * (0.35 if state == "stun" else 1.0)
	var mouth := 1.0 + (2.2 if state in ["wind", "strike"] else 0.5 * sin(time * 2.0))
	_face[2].scale = Vector3(1.0, mouth, 0.6)
	if _size == 1.0:
		_light.light_energy = (1.0 if state == "stun" else 2.2 * swell) * (1.0 + 0.15 * sin(time * 23.0))
