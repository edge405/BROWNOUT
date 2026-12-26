class_name KapreBody
extends TownBody
## Sits in whichever tree he likes. The ember is the first thing anyone sees.

var _body := Node3D.new()
var _head: Node3D
var _arm: Node3D
var _ember := OmniLight3D.new()
var _coal := MeshInstance3D.new()
var _smoke := CPUParticles3D.new()
var _lids: Array[MeshInstance3D] = []
var _heat := 0.3

func _ready() -> void:
	var m := skin(Color(0.16, 0.115, 0.09), 0.6)
	add_child(_body)
	part("kapre", "body", _body, m)
	_head = pivot(_body, Vector3(0, 1.12, 0.09))
	part("kapre", "head", _head, m)
	part("kapre", "hair", _head, hair(Color(0.035, 0.03, 0.03)))
	_lids = eyes(_head, [Vector3(-0.058, 0.108, 0.140), Vector3(0.058, 0.108, 0.140)], 0.017, Color("f0b04a"), 1.6)
	for side: float in [-1.0, 1.0]:
		var a := pivot(_body, Vector3(side * 0.42, 0.88, 0.0))
		part("kapre", "arm", a, m, Vector3.ZERO, side > 0.0)
		if side < 0.0:
			_arm = a
		else:
			a.rotation = Vector3(0.18, 0.10, 0.0)
	var b := MeshBatch.new()
	b.rod("matte", Vector3(0.02, -0.028, 0.170), Vector3(0.05, -0.055, 0.345), 0.017, Color("4a3322"))
	b.commit(_head, false)
	var ball := SphereMesh.new()
	ball.radius = 0.019
	ball.height = 0.038
	_coal.mesh = ball
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("1a0a05")
	cm.emission_enabled = true
	cm.emission = Color("ff6a1e")
	_coal.material_override = cm
	_head.add_child(_coal)
	_coal.position = Vector3(0.051, -0.056, 0.352)
	_ember.light_color = Color("ff7a30")
	_ember.omni_range = 5.0
	_ember.light_specular = 0.2
	_head.add_child(_ember)
	_ember.position = Vector3(0.05, 0.0, 0.52)
	_smoke.amount = 22
	_smoke.lifetime = 4.5
	_smoke.direction = Vector3(0.2, 1, 0.3)
	_smoke.spread = 14.0
	_smoke.gravity = Vector3(0.05, 0.12, 0)
	_smoke.initial_velocity_min = 0.12
	_smoke.initial_velocity_max = 0.30
	_smoke.scale_amount_min = 0.5
	_smoke.scale_amount_max = 1.0
	var grow := Curve.new()
	grow.add_point(Vector2(0, 0.15))
	grow.add_point(Vector2(1, 1.0))
	_smoke.scale_amount_curve = grow
	_smoke.mesh = Puff.quad(0.55, Color(0.55, 0.52, 0.50, 0.10))
	_head.add_child(_smoke)
	_smoke.position = Vector3(0.05, -0.02, 0.36)

func pose(delta: float) -> void:
	var anger: float = row[7] if row.size() > 7 else 0.0
	var draw := maxf(0.0, sin(time * 0.55)) ** 6.0
	_heat = lerpf(_heat, 0.35 + draw * 1.2 + anger * 3.0, 1.0 - exp(-4.0 * delta))
	_ember.light_energy = _heat * 1.5
	(_coal.material_override as StandardMaterial3D).emission_energy_multiplier = 2.0 + _heat * 6.0
	_body.rotation.x = 0.03 * sin(time * 0.7) + anger * 0.30
	_arm.rotation = Vector3(-0.30 * draw - anger * 0.5, -0.12, 0.06 * sin(time * 0.4))
	aim_head(_head, 1.0, delta, 1.6)
	_head.rotation.x += 0.12
