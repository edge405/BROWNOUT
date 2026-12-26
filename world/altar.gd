class_name Altar
extends Node3D
## Lola's altar. The three candles are the player's lives, shown in the world.

var _flames: Array[Node3D] = []
var _lights: Array[OmniLight3D] = []
var _lit := 3
var _time := 0.0

func _ready() -> void:
	var b := MeshBatch.new()
	b.box("wood", Vector3(0, 0, 0.10), Vector3(0.78, 0.03, 0.26), Color("7d4f35"))
	b.box("wood", Vector3(0, 0.30, 0.0), Vector3(0.40, 0.56, 0.03), Color("6a402b"))
	b.box("matte", Vector3(0, 0.30, 0.018), Vector3(0.32, 0.47, 0.01), Color("2b4a66"))
	# A plain cross with a sampaguita garland.
	b.box("glow", Vector3(0, 0.30, 0.028), Vector3(0.022, 0.34, 0.012), Color("8f7434"))
	b.box("glow", Vector3(0, 0.37, 0.028), Vector3(0.17, 0.022, 0.012), Color("8f7434"))
	for i in 15:
		var a := lerpf(0.0, PI, i / 14.0)
		b.lathe("matte", Vector3(cos(a) * 0.15, 0.50 - sin(a) * 0.30, 0.040), [[0.0, -0.012], [0.013, 0.0], [0.0, 0.012]], Color("eee9d8"), 7)
	for i in 3:
		b.lathe("matte", _spot(i) - Vector3(0, 0.10, 0), [[0.026, 0.0], [0.028, 0.012], [0.015, 0.014], [0.014, 0.10], [0.0, 0.10]], Color("e8dfc6"), 10)
	b.commit(self)
	var quad := QuadMesh.new()
	quad.size = Vector2(0.030, 0.062)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/flame.gdshader")
	for i in 3:
		var f := MeshInstance3D.new()
		f.mesh = quad
		f.material_override = mat
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		f.position = _spot(i) + Vector3(0, 0.030, 0)
		_flames.append(f)
		var l := OmniLight3D.new()
		l.light_color = Color("ff9a45")
		l.omni_range = 2.6
		l.light_energy = 0.36
		l.light_specular = 0.3
		add_child(l)
		l.position = _spot(i) + Vector3(0, 0.07, 0.06)
		_lights.append(l)

func _spot(i: int) -> Vector3:
	return Vector3(-0.27 + i * 0.27, 0.115, 0.15)

func set_lit(n: int) -> void:
	_lit = n
	for i in 3:
		_flames[i].visible = i < n
		_lights[i].visible = i < n

func flare() -> void:
	for l in _lights:
		l.light_energy = 1.6

func _process(delta: float) -> void:
	_time += delta
	for i in 3:
		var want := 0.36 * (0.85 + 0.15 * sin(_time * 9.0 + i * 2.0) * sin(_time * 5.3 + i))
		_lights[i].light_energy = lerpf(_lights[i].light_energy, want, 1.0 - exp(-4.0 * delta))
