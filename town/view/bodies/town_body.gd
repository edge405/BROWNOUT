class_name TownBody
extends Node3D
## Base for creature bodies: parts from sculpted models, posed in code. Knows nothing about rules.
## `show_state` receives the row the simulation published; `pose` runs every frame.

var state := ""
var pace := 0.0              ## Ground speed, for gait.
var time := randf() * 10.0
var phase := 0.0
var row: Array = []
var watch: Node3D            ## What the head turns to.
var mats: Array[ShaderMaterial] = []

static func skin(tone: Color, wet := 0.5, pallor := 0.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/skin.gdshader")
	m.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	m.set_shader_parameter("drops_tex", preload("res://assets/textures/drops.png"))
	m.set_shader_parameter("tone", tone)
	m.set_shader_parameter("wet", wet)
	m.set_shader_parameter("pallor", pallor)
	return m

static func cloth(tint: Color, wet := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/coat.gdshader")
	m.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	m.set_shader_parameter("drops_tex", preload("res://assets/textures/drops.png"))
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("wet", wet)
	return m

static func hair(tint: Color, wet := 1.0) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/hair.gdshader")
	m.set_shader_parameter("tint", tint)
	m.set_shader_parameter("wet", wet)
	return m

## Pulls one named mesh out of a model file and hangs it on `to`.
static func part(file: String, mesh: String, to: Node3D, material: Material, at := Vector3.ZERO, flip := false) -> MeshInstance3D:
	var scene: Node = load("res://assets/models/%s.glb" % file).instantiate()
	for m: MeshInstance3D in scene.find_children("*", "MeshInstance3D", true, false):
		if String(m.name).rstrip("0123456789") == mesh or String(m.name) == mesh:
			var node := MeshInstance3D.new()
			node.name = mesh
			node.mesh = m.mesh
			node.material_override = material
			to.add_child(node)
			node.position = at
			if flip:
				node.scale.x = -1.0
			scene.free()
			return node
	scene.free()
	push_error("No part %s in %s" % [mesh, file])
	return null

static func pivot(to: Node3D, at := Vector3.ZERO) -> Node3D:
	var n := Node3D.new()
	to.add_child(n)
	n.position = at
	return n

static func eyes(to: Node3D, spots: Array, size: float, iris: Color, glow: float) -> Array[MeshInstance3D]:
	var ball := SphereMesh.new()
	ball.radius = 1.0
	ball.height = 2.0
	ball.radial_segments = 16
	ball.rings = 8
	var out: Array[MeshInstance3D] = []
	for at: Vector3 in spots:
		var e := MeshInstance3D.new()
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/eye.gdshader")
		m.set_shader_parameter("iris", iris)
		m.set_shader_parameter("glow", glow)
		e.mesh = ball
		e.material_override = m
		e.scale = Vector3.ONE * size
		e.position = at
		e.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		to.add_child(e)
		out.append(e)
	return out

func show_state(data: Array) -> void:
	row = data
	state = data[5]
	pace = data[6]

func _process(delta: float) -> void:
	time += delta
	phase = fposmod(phase + delta * maxf(pace, 0.0) * 2.1, TAU)
	pose(delta)

func pose(_delta: float) -> void:
	pass

func aim_head(head: Node3D, limit: float, delta: float, speed := 5.0) -> void:
	var want := Vector2.ZERO
	if watch:
		var l := (head.get_parent() as Node3D).to_local(watch.global_position) - head.position
		want = Vector2(clampf(atan2(l.x, l.z), -limit, limit), clampf(-atan2(l.y, Vector2(l.x, l.z).length()), -0.7, 0.6))
	var k := 1.0 - exp(-speed * delta)
	head.rotation.y = lerp_angle(head.rotation.y, want.x, k)
	head.rotation.x = lerp_angle(head.rotation.x, want.y, k)
