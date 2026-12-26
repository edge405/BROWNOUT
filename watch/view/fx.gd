class_name WatchFx
extends Node3D
## Short-lived things: blood, sparks, dust, salt, fire, embers. Everything frees itself.

const RECIPES := {
	"blood": {n = 16, life = 0.55, speed = [1.5, 4.5], spread = 48.0, size = [0.012, 0.045], g = 10.0, color = Color("3a0608"), rough = 0.2},
	"ichor": {n = 26, life = 0.7, speed = [2.0, 6.0], spread = 60.0, size = [0.015, 0.06], g = 10.0, color = Color("4a0a0c"), rough = 0.15},
	"spark": {n = 22, life = 0.32, speed = [3.0, 9.0], spread = 80.0, size = [0.006, 0.016], g = 6.0, color = Color("ffd48a"), glow = 5.0},
	"dust": {n = 12, life = 0.7, speed = [0.5, 1.8], spread = 90.0, size = [0.10, 0.32], g = -0.2, color = Color(0.55, 0.52, 0.47, 0.22), puff = true},
	"salt": {n = 70, life = 0.6, speed = [6.0, 12.0], spread = 24.0, size = [0.008, 0.02], g = 7.0, color = Color("f6f4ee"), glow = 0.6},
	"mist": {n = 16, life = 0.8, speed = [0.4, 1.4], spread = 180.0, size = [0.15, 0.45], g = -0.4, color = Color(0.62, 0.74, 0.92, 0.20), puff = true},
	"embers": {n = 34, life = 1.5, speed = [0.4, 2.0], spread = 180.0, size = [0.008, 0.022], g = -1.6, color = Color("ff7a2a"), glow = 4.0},
	"chips": {n = 18, life = 0.8, speed = [2.0, 5.0], spread = 70.0, size = [0.02, 0.07], g = 11.0, color = Color("8a6a48"), rough = 0.9},
	"smoke": {n = 14, life = 0.9, speed = [0.6, 2.2], spread = 30.0, size = [0.12, 0.40], g = -0.8, color = Color(0.7, 0.68, 0.64, 0.30), puff = true},
	"splash": {n = 14, life = 0.45, speed = [1.0, 2.8], spread = 60.0, size = [0.008, 0.02], g = 9.0, color = Color("a9bdd0"), rough = 0.1},
}
static var _mesh := {}

static func release() -> void:
	_mesh.clear()

static func _look(id: String) -> Mesh:
	if _mesh.has(id):
		return _mesh[id]
	var r: Dictionary = RECIPES[id]
	var m: Mesh
	if r.get("puff", false):
		m = Puff.quad(1.0, r.color)
	else:
		var b := BoxMesh.new()
		b.size = Vector3(1, 1, 1) if id != "spark" else Vector3(0.6, 0.6, 5.0)
		var s := StandardMaterial3D.new()
		s.albedo_color = r.color
		s.roughness = r.get("rough", 0.6)
		if r.has("glow"):
			s.emission_enabled = true
			s.emission = r.color
			s.emission_energy_multiplier = r.glow
		b.material = s
		m = b
	_mesh[id] = m
	return m

func burst(id: String, at: Vector3, dir := Vector3.UP, more := 1.0) -> void:
	var r: Dictionary = RECIPES[id]
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.95
	p.amount = maxi(3, int(r.n * more))
	p.lifetime = r.life
	p.lifetime_randomness = 0.5
	p.direction = dir
	p.spread = r.spread
	p.initial_velocity_min = r.speed[0]
	p.initial_velocity_max = r.speed[1]
	p.gravity = Vector3(0, -r.g, 0)
	p.scale_amount_min = r.size[0]
	p.scale_amount_max = r.size[1]
	p.damping_min = 0.4
	p.damping_max = 1.4
	var fade := Curve.new()
	fade.add_point(Vector2(0, 0.4 if r.get("puff", false) else 1.0))
	fade.add_point(Vector2(0.35, 1.0))
	fade.add_point(Vector2(1, 0.0 if not r.get("puff", false) else 1.3))
	p.scale_amount_curve = fade
	if r.get("puff", false):
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(1, 1, 1, 0))
		p.color_ramp = g
	if id == "spark":
		p.particle_flag_align_y = false
	p.mesh = _look(id)
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(p)
	p.global_position = at
	p.emitting = true
	p.finished.connect(p.queue_free)

func flash(at: Vector3, color: Color, energy: float, reach: float, long: float) -> void:
	var l := OmniLight3D.new()
	l.light_color = color
	l.light_energy = energy
	l.omni_range = reach
	l.light_cull_mask = 3
	add_child(l)
	l.global_position = at
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, long).set_ease(Tween.EASE_OUT)
	tw.tween_callback(l.queue_free)

## Warm every recipe once so the first blow of the night does not stall.
func warm(at: Vector3) -> void:
	for id: String in RECIPES:
		burst(id, at, Vector3.UP, 0.2)

static func flames(wide: float, amount: int) -> CPUParticles3D:
	var p := CPUParticles3D.new()
	p.amount = amount
	p.lifetime = 0.65
	p.lifetime_randomness = 0.4
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = wide
	p.direction = Vector3.UP
	p.spread = 12.0
	p.initial_velocity_min = 0.8
	p.initial_velocity_max = 2.0
	p.gravity = Vector3(0, 1.2, 0)
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.2
	var c := Curve.new()
	c.add_point(Vector2(0, 0.5))
	c.add_point(Vector2(0.2, 1.0))
	c.add_point(Vector2(1, 0.0))
	p.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(1.0, 0.78, 0.36, 0.95))
	g.set_color(1, Color(0.75, 0.10, 0.03, 0.0))
	g.add_point(0.45, Color(1.0, 0.40, 0.10, 0.75))
	p.color_ramp = g
	if not _mesh.has("flame"):
		var q := Puff.quad(0.42, Color.WHITE)
		var m: StandardMaterial3D = q.material
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
		m.albedo_color = Color(1.6, 1.5, 1.4)
		_mesh["flame"] = q
	p.mesh = _mesh["flame"]
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return p
