class_name DollBody
extends TownBody
## A straw doll as tall as a child, tied to a stake with red thread. It bleeds light where his wounds went.

var p := 0.0
var since := 0.0
var blow := ""
var lit := 0.0
var _hang := Node3D.new()
var _jolt := 0.0
var _heart: StandardMaterial3D

func _ready() -> void:
	var b := MeshBatch.new()
	b.rod("wood", Vector3(0, -0.05, -0.05), Vector3(0.03, 1.85, -0.06), 0.032, Color("3a2a1c"), 7)
	b.rod("wood", Vector3(-0.42, 1.36, -0.05), Vector3(0.44, 1.40, -0.05), 0.022, Color("3a2a1c"), 6)
	b.commit(self)
	var straw := Color("6f5a33")
	var d := MeshBatch.new()
	d.lathe("matte", Vector3(0, 0.66, 0), [[0.0, 0.0], [0.11, 0.02], [0.13, 0.20], [0.10, 0.48], [0.12, 0.62], [0.05, 0.70], [0.0, 0.70]], straw, 9)
	d.lathe("matte", Vector3(0, 1.37, 0.01), [[0.0, 0.0], [0.07, 0.03], [0.105, 0.12], [0.08, 0.22], [0.0, 0.27]], straw.lightened(0.08), 9)
	for s: float in [-1.0, 1.0]:
		d.rod("matte", Vector3(s * 0.08, 1.28, 0), Vector3(s * 0.40, 1.38, 0), 0.040, straw.darkened(0.08), 7)
		d.rod("matte", Vector3(s * 0.06, 0.72, 0), Vector3(s * 0.10, 0.34, 0.02), 0.048, straw.darkened(0.12), 7)
		d.box("dark", Vector3(s * 0.038, 1.50, 0.095), Vector3(0.022, 0.030, 0.012), Color("0c0a08"))
	for i in 5:
		d.tube("matte", Vector3(0, 0.80 + i * 0.12, 0), 0.136 - 0.006 * i, 0.016, Color("5e1512"), Basis(Vector3.BACK, 0.18 * (1.0 if i % 2 else -1.0)), 10)
	for i in 14:
		var a := i * 0.9
		d.rod("matte", Vector3(cos(a) * 0.07, 0.68, sin(a) * 0.07), Vector3(cos(a) * 0.16, 0.50 - 0.03 * (i % 4), sin(a) * 0.16), 0.008, straw.darkened(0.05 * (i % 5)), 4)
	for i in 4:
		d.rod("metal", Vector3(-0.05 + i * 0.035, 1.02 + 0.05 * (i % 2), 0.10), Vector3(-0.09 + i * 0.06, 1.06 + 0.06 * (i % 2), 0.30), 0.004, Color("b8b8b0"), 4)
	add_child(_hang)
	d.commit(_hang)
	var heart := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.055
	ball.height = 0.11
	_heart = StandardMaterial3D.new()
	_heart.albedo_color = Color("3a0c08")
	_heart.emission_enabled = true
	_heart.emission = Color("ff4a20")
	heart.mesh = ball
	heart.material_override = _heart
	_hang.add_child(heart)
	heart.position = Vector3(0, 1.10, 0.105)

func struck(_dir: Vector3, power: float) -> void:
	_jolt = minf(1.0, _jolt + power)

func dying(amount: float) -> void:
	_hang.scale = Vector3.ONE * maxf(0.02, 1.0 - smoothstep(0.2, 1.0, amount))
	_hang.rotation.z = amount * 1.4

func pose(delta: float) -> void:
	_jolt *= exp(-5.0 * delta)
	_hang.rotation = Vector3(0.05 * sin(time * 0.9) - 0.5 * _jolt, 0.10 * sin(time * 0.7), 0.05 * sin(time * 1.3) + 0.25 * _jolt * sin(time * 30.0))
	_heart.emission_energy_multiplier = 2.2 + 1.8 * pow(maxf(0.0, sin(time * 3.2)), 5.0) + 6.0 * _jolt
