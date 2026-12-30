class_name Storm
extends Node3D
## The sky over the store: cloud dome, lightning and the splashes underfoot. Street drives it.

var strike := Vector2(0.6, -0.8)     ## Compass side of the current flash.
var _dome := MeshInstance3D.new()
var _mat := ShaderMaterial.new()
var _splash: GPUParticles3D

func _ready() -> void:
	var ball := SphereMesh.new()
	ball.radius = 54.0
	ball.height = 108.0
	ball.radial_segments = 32
	ball.rings = 12
	_dome.mesh = ball
	_mat.shader = preload("res://shaders/storm_sky.gdshader")
	_mat.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	_mat.render_priority = -100
	_dome.material_override = _mat
	_dome.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_dome)

func shade(rim: Color, fog: float, dawn: float, flash: float, gale: float) -> void:
	_mat.set_shader_parameter("rim_color", rim)
	_mat.set_shader_parameter("top_color", Color("0c1424"))
	_mat.set_shader_parameter("fog_density", fog)
	_mat.set_shader_parameter("dawn", dawn)
	_mat.set_shader_parameter("flash", flash)
	_mat.set_shader_parameter("strike", strike)
	_mat.set_shader_parameter("gale", gale)

## A whole moon, and how much of it has been swallowed.
func moon(full: float, eaten: float) -> void:
	_mat.set_shader_parameter("full", full)
	_mat.set_shader_parameter("eaten", eaten)

func _process(_delta: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		_dome.global_position = cam.global_position

## Small crowns where drops land, over a box centred on `at`.
func splashes(at: Vector3, half: Vector2, amount: int) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(half.x, 0.0, half.y)
	m.gravity = Vector3.ZERO
	m.scale_min = 0.6
	m.scale_max = 1.4
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.25))
	grow.add_point(Vector2(1, 1.0))
	var ct := CurveTexture.new()
	ct.curve = grow
	m.scale_curve = ct
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 1))
	fade.set_color(1, Color(1, 1, 1, 0))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	m.color_ramp = ft
	p.process_material = m
	p.amount = amount
	p.lifetime = 0.22
	p.preprocess = 0.3
	var q := QuadMesh.new()
	q.size = Vector2(0.055, 0.036)
	q.center_offset = Vector3(0, 0.018, 0)
	var sm := ShaderMaterial.new()
	sm.shader = preload("res://shaders/splash.gdshader")
	q.material = sm
	p.draw_pass_1 = q
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-half.x, -1, -half.y), Vector3(half.x * 2.0, 2, half.y * 2.0))
	add_child(p)
	p.position = at
	_splash = p
	return p
