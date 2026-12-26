class_name KapreBody
extends FigureBody
## Sits in whichever tree he likes. The ember is the first thing anyone sees.

const SIZE := 1.62

var _cigar := Node3D.new()
var _ember := OmniLight3D.new()
var _coal := MeshInstance3D.new()
var _smoke := CPUParticles3D.new()
var _heat := 0.3
var _draw := 0.0
var _seat := 0.0

func _ready() -> void:
	wear("kapre", Color("4a3527"), {cloth = "4a3520", hair = "15100d"})
	figure.scale = Vector3.ONE * SIZE
	_seat = figure.legs[0].rest(figure.legs[0].a).y
	figure.position.y = -(_seat - 0.12) * SIZE
	figure.tell("wet", 0.35)
	figure.tell("age", 1.1)
	eyes_like(Color("e0922e"), 0.9, 0.0, 0.12)
	add_child(_cigar)
	var b := MeshBatch.new()
	b.rod("matte", Vector3.ZERO, Vector3(0, 0, 0.21), 0.019, Color("4a3322"))
	b.commit(_cigar, false)
	var ball := SphereMesh.new()
	ball.radius = 0.020
	ball.height = 0.040
	_coal.mesh = ball
	var cm := StandardMaterial3D.new()
	cm.albedo_color = Color("1a0a05")
	cm.emission_enabled = true
	cm.emission = Color("ff6a1e")
	_coal.material_override = cm
	_cigar.add_child(_coal)
	_coal.position.z = 0.212
	_ember.light_color = Color("ff7a30")
	_ember.omni_range = 5.0
	_ember.light_specular = 0.2
	_cigar.add_child(_ember)
	_ember.position = Vector3(0, 0.05, 0.34)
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
	_cigar.add_child(_smoke)
	_smoke.position.z = 0.22

func pose(delta: float) -> void:
	var anger: float = row[7] if row.size() > 7 else 0.0
	# He takes his time: hand to mouth, a long draw, and down again.
	var pull := smoothstep(0.55, 0.85, sin(time * 0.55))
	_draw = lerpf(_draw, maxf(pull, 0.0) * (1.0 - anger), 1.0 - exp(-3.0 * delta))
	_heat = lerpf(_heat, 0.30 + _draw * 1.3 + anger * 3.0, 1.0 - exp(-4.0 * delta))
	_ember.light_energy = _heat * 1.5
	(_coal.material_override as StandardMaterial3D).emission_energy_multiplier = 2.0 + _heat * 6.0
	figure.turn("hips", Quaternion.from_euler(Vector3(-0.10 + anger * 0.25, 0, 0)))
	figure.turn("spine", Quaternion.from_euler(Vector3(0.26 + 0.02 * sin(time * 0.7) + anger * 0.25, 0, 0.03 * sin(time * 0.3))))
	figure.turn("chest", Quaternion.from_euler(Vector3(0.16 + 0.025 * sin(time * 0.7) + anger * 0.15, 0, 0)))
	# One foot up on the branch, the other hanging in the dark above your head.
	figure.legs[0].solve(Transform3D(Basis(Vector3.RIGHT, 0.15), Vector3(0.20, _seat - 0.10, 0.42)), Vector3(0.55, 0.9, 0.5), 0.0)
	figure.legs[1].solve(Transform3D(Basis(Vector3.RIGHT, 0.55 + 0.1 * sin(time * 0.8)), Vector3(-0.17, _seat - 0.47, 0.40 + 0.05 * sin(time * 0.8))), Vector3(-0.2, 0.6, 1.0), 0.0)
	var knee := figure.legs[0].elbow
	grip(0, Basis(Vector3.UP, -0.35) * Basis(Vector3.RIGHT, 0.95), knee + Vector3(0.02, 0.10, 0.02), 0.35, delta, 4.0)
	var mouth := figure.at("head") * Vector3(0.0, -0.005, 0.13)
	var idle := figure.legs[1].elbow + Vector3(-0.05, 0.13, -0.02)
	grip(1, (Basis(Vector3.UP, 0.4) * Basis(Vector3.RIGHT, 0.7)).slerp(Basis(Vector3.UP, 0.75) * Basis(Vector3.BACK, -0.9) * Basis(Vector3.RIGHT, -0.75), _draw), idle.lerp(mouth + Vector3(-0.09, -0.11, 0.03), _draw), 0.42, delta, 5.0)
	# Between the fingers when he rests, at his lips when he draws.
	var hand := figure.transform * figure.at("index1_r")
	var held := Transform3D(Basis(Vector3.UP, 0.5) * Basis(Vector3.RIGHT, -0.15), hand.origin + Vector3(0.01, 0.03, -0.03))
	var lips := Transform3D(Basis(Vector3.UP, 0.18) * Basis(Vector3.RIGHT, 0.12), figure.transform * mouth + Vector3(0, 0, -0.02))
	_cigar.transform = held.interpolate_with(lips, smoothstep(0.7, 1.0, _draw))
	aim(delta, 1.1, 1.4, -0.4, 0.95, Vector2(0, 0.3), 0.10 * sin(time * 0.4))
	figure.express("angry", 0.35 + anger)
	figure.express("jaw", anger * 1.2)
	figure.express("smile", 0.5 * (1.0 - anger) * smoothstep(0.6, 1.0, sin(time * 0.21)))
