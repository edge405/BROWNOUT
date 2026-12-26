class_name RoofGap
extends Node3D
## An opening between roof sheets, and what looks through it.

var _figure: Figure                    ## Lies along the roof, face down. Made the first time it comes.
var _arms: Array[Reach] = []
var _salt: MeshInstance3D
var _show := 0.0
var _look := Vector2.ZERO
var _want := 0.0
var _time := 0.0
var _dust := CPUParticles3D.new()

func _ready() -> void:
	var b := MeshBatch.new()
	b.box("gi", Vector3(0.22, 0.10, 0.0), Vector3(0.30, 0.012, 0.70), Color("8c6a52"), Basis(Vector3.BACK, 0.62), 0.0)
	b.box("wood", Vector3(-0.24, 0.02, 0), Vector3(0.05, 0.06, 0.86), Color("5d3b29"))
	b.commit(self)
	_salt = MeshInstance3D.new()
	var line := PlaneMesh.new()
	line.size = Vector2(0.62, 0.62)
	_salt.mesh = line
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.95, 0.94, 0.90, 0.85)
	sm.albedo_texture = preload("res://assets/textures/drops.png")
	sm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sm.alpha_scissor_threshold = 0.05
	sm.emission_enabled = true
	sm.emission = Color("d8d4c4")
	sm.emission_energy_multiplier = 0.12
	_salt.material_override = sm
	_salt.top_level = true
	add_child(_salt)
	_salt.visible = false
	var grain := BoxMesh.new()
	grain.size = Vector3.ONE * 0.006
	var gm := StandardMaterial3D.new()
	gm.albedo_color = Color("8d8072")
	grain.material = gm
	_dust.mesh = grain
	_dust.amount = 22
	_dust.lifetime = 0.8
	_dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_dust.emission_box_extents = Vector3(0.2, 0.02, 0.3)
	_dust.gravity = Vector3(0, -6, 0)
	_dust.emitting = false
	add_child(_dust)

func set_salt(n: int) -> void:
	_salt.visible = n > 0
	_salt.global_position = Vector3(global_position.x, 0.008, global_position.z)

func appear(on: bool) -> void:
	_want = 1.0 if on else 0.0
	_dust.emitting = on
	if on and not _figure:
		_figure = Figure.new()
		add_child(_figure)
		_figure.setup("mananang", "", Color("85665a"), true)
		_figure.tell("pallor", 0.6)
		_figure.tell("age", 0.7)
		_figure.tell("wet", 0.9)
		_figure.looks.cloth.set_shader_parameter("tint", Color("5a211d"))
		_figure.looks.hair.set_shader_parameter("tint", Color("0d0a09"))
		_figure.looks.eyes.set_shader_parameter("iris", Color("d8b850"))
		_figure.looks.eyes.set_shader_parameter("pupil", 0.06)
		_figure.looks.eyes.set_shader_parameter("glow", 2.2)
		for solver in _figure.arms:
			_arms.append(Reach.new(solver))

func _process(delta: float) -> void:
	_time += delta
	_show = move_toward(_show, _want, delta * (0.9 if _want > _show else 4.0))
	if not _figure:
		return
	_figure.visible = _show > 0.02
	if not _figure.visible:
		return
	# First the fingers, over the edge. Then the hair. Then the face, upside down.
	var peek := smoothstep(0.35, 1.0, _show)
	_figure.transform = Transform3D(Basis(Vector3.UP, 0.12 * sin(_time * 0.5)) * Basis(Vector3.RIGHT, PI * 0.5 - 0.10), Vector3(0.02 * sin(_time * 0.8), lerpf(0.55, 0.04, peek), -1.22))
	var l := Vector3(0, 0, 1)
	var cam := get_viewport().get_camera_3d()
	if cam:
		l = (_figure.global_transform * _figure.at("chest")).affine_inverse() * cam.global_position - Vector3(0, 0.36, 0.05)
	_look = _look.lerp(Vector2(clampf(atan2(l.x, maxf(l.z, 0.1)), -1.0, 1.0), clampf(-atan2(l.y, Vector2(l.x, l.z).length()), -1.1, 0.8)), 1.0 - exp(-3.0 * delta))
	_figure.turn("neck", Quaternion.from_euler(Vector3(_look.y * 0.5, _look.x * 0.45, 0.2 * sin(_time * 0.6))))
	_figure.turn("head", Quaternion.from_euler(Vector3(_look.y * 0.5, _look.x * 0.55, 0.35 * sin(_time * 0.6) + (0.15 * sin(_time * 33.0) if fmod(_time, 2.7) < 0.2 else 0.0))))
	_figure.express("jaw", peek * (0.7 + 0.5 * sin(_time * 1.6)))
	_figure.express("tongue", peek * maxf(0.0, sin(_time * 0.7)))
	_figure.express("wide", 1.0)
	_figure.express("angry", 0.8)
	_figure.express("blink", 1.0 if fmod(_time, 3.1) < 0.12 else 0.0)
	var into := _figure.transform.affine_inverse()
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		var feel := Vector3(x * 0.17 + sin(_time * 1.3 + i) * 0.02, lerpf(0.10, -0.10 - 0.12 * i, _show), 0.44 + cos(_time * 0.9 + i) * 0.03)
		_arms[i].target = into * Transform3D(Basis(Vector3.RIGHT, 1.2 + 0.2 * i), feel)
		_arms[i].curl = 0.45 + 0.30 * sin(_time * 2.3 + i)
		_arms[i].speed = 5.0
		_arms[i].pole = into.basis * Vector3(x, 1.0, 0.0)
		_arms[i].pose(delta, _time)
