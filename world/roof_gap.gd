class_name RoofGap
extends Node3D
## An opening between roof sheets, and what looks through it.

var _eyes := Node3D.new()
var _arm: VisitorArm
var _salt: MeshInstance3D
var _show := 0.0
var _want := 0.0
var _time := 0.0
var _dust := CPUParticles3D.new()

func _ready() -> void:
	var b := MeshBatch.new()
	b.box("gi", Vector3(0.22, 0.10, 0.0), Vector3(0.30, 0.012, 0.70), Color("8c6a52"), Basis(Vector3.BACK, 0.62), 0.0)
	b.box("wood", Vector3(-0.24, 0.02, 0), Vector3(0.05, 0.06, 0.86), Color("5d3b29"))
	b.commit(self)
	add_child(_eyes)
	var dot := SphereMesh.new()
	dot.radius = 0.013
	dot.height = 0.020
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color(1.9, 1.75, 1.1)
	for x: float in [-0.034, 0.034]:
		var e := MeshInstance3D.new()
		e.mesh = dot
		e.material_override = glow
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_eyes.add_child(e)
		e.position = Vector3(x, 0, 0)
	_eyes.visible = false
	var skin := ShaderMaterial.new()
	skin.shader = preload("res://shaders/skin.gdshader")
	skin.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	skin.set_shader_parameter("drops_tex", preload("res://assets/textures/drops.png"))
	skin.set_shader_parameter("tone", Color("5d5048"))
	skin.set_shader_parameter("pallor", 0.8)
	_arm = VisitorArm.new()
	add_child(_arm)
	_arm.setup("wrong", false, skin, skin)
	_arm.position = Vector3(-0.05, 0.42, 0)
	_arm.pole = Vector3(-1, 0.2, 0.3)
	_arm.speed = 3.0
	_arm.visible = false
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

func _process(delta: float) -> void:
	_time += delta
	_show = move_toward(_show, _want, delta * (0.9 if _want > _show else 4.0))
	_eyes.visible = _show > 0.25
	_arm.visible = _show > 0.02
	if not _arm.visible:
		return
	_eyes.position = Vector3(0.02 + sin(_time * 0.8) * 0.02, lerpf(0.36, 0.05, _show), 0.06)
	_eyes.scale.y = 0.1 if fmod(_time, 3.1) < 0.09 else 1.0
	var tip := Vector3(-0.10 + sin(_time * 1.3) * 0.03, lerpf(0.30, -0.12, _show), 0.02 + cos(_time * 0.9) * 0.04)
	_arm.target = Transform3D(Basis(Vector3.RIGHT, 1.35), tip)
	_arm.curl = 0.35 + 0.35 * sin(_time * 2.3)
	_arm.pose(delta, _time)
