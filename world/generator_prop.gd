class_name GeneratorProp
extends Node3D
## The generator's model, its shake, smoke and spare fuel cans.

var running := false
var _body := Node3D.new()
var _cans: Array[Node3D] = []
var _cord: Node3D
var _smoke := CPUParticles3D.new()
var _lamp := OmniLight3D.new()
var _time := 0.0

func _ready() -> void:
	add_child(_body)
	var b := MeshBatch.new()
	for x: float in [-0.36, 0.36]:
		for z: float in [-0.20, 0.20]:
			b.rod("metal", Vector3(x, 0.05, z), Vector3(x, 0.66, z), 0.016, Color("26282a"))
	for y: float in [0.06, 0.66]:
		for z: float in [-0.20, 0.20]:
			b.rod("metal", Vector3(-0.36, y, z), Vector3(0.36, y, z), 0.016, Color("26282a"))
		for x: float in [-0.36, 0.36]:
			b.rod("metal", Vector3(x, y, -0.20), Vector3(x, y, 0.20), 0.016, Color("26282a"))
	b.box("metal", Vector3(0, 0.62, 0), Vector3(0.62, 0.16, 0.36), Color("a92b1e"), Basis.IDENTITY, 0.03)
	b.tube("dark", Vector3(0.12, 0.715, 0), 0.045, 0.04, Color("181818"))
	b.box("metal", Vector3(-0.12, 0.30, 0), Vector3(0.34, 0.34, 0.30), Color("5b5e5f"), Basis.IDENTITY, 0.02)
	for i in 6:
		b.box("metal", Vector3(-0.12, 0.18 + i * 0.045, 0), Vector3(0.38, 0.012, 0.34), Color("47494a"), Basis.IDENTITY, 0.002)
	b.tube("metal", Vector3(0.20, 0.30, 0), 0.14, 0.24, Color("707476"), Basis(Vector3.BACK, PI * 0.5), 18)
	b.tube("dark", Vector3(-0.12, 0.30, -0.185), 0.12, 0.05, Color("1d1e1f"), Basis(Vector3.RIGHT, PI * 0.5), 18)
	b.commit(_body)
	_cord = Node3D.new()
	_body.add_child(_cord)
	_cord.position = Vector3(-0.12, 0.34, -0.23)
	var h := MeshBatch.new()
	h.box("plastic", Vector3.ZERO, Vector3(0.12, 0.028, 0.028), Color("e0b52c"), Basis.IDENTITY, 0.01)
	h.commit(_cord)
	for i in 2:
		var can := Node3D.new()
		add_child(can)
		can.position = Vector3(-0.72 - i * 0.30, 0, 0.45)
		var c := MeshBatch.new()
		c.box("plastic", Vector3(0, 0.17, 0), Vector3(0.24, 0.34, 0.15), Color("b98d1c"), Basis.IDENTITY, 0.02)
		c.box("plastic", Vector3(0, 0.37, 0), Vector3(0.14, 0.03, 0.03), Color("b98d1c"))
		c.tube("dark", Vector3(0.08, 0.37, 0), 0.024, 0.05, Color("222222"))
		c.commit(can)
		_cans.append(can)
	var puff := SphereMesh.new()
	puff.radius = 0.05
	puff.height = 0.1
	puff.radial_segments = 8
	puff.rings = 4
	var pm := StandardMaterial3D.new()
	pm.albedo_color = Color(0.5, 0.5, 0.52, 0.10)
	pm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	puff.material = pm
	_smoke.mesh = puff
	_smoke.amount = 14
	_smoke.lifetime = 1.6
	_smoke.gravity = Vector3(0, 0.6, 0)
	_smoke.scale_amount_max = 2.4
	_smoke.position = Vector3(0.40, 0.4, 0)
	_smoke.emitting = false
	add_child(_smoke)
	_lamp.position = Vector3(0, 1.75, -0.35)
	_lamp.light_color = Color("ffb676")
	_lamp.omni_range = 3.8
	_lamp.light_energy = 0.9
	_lamp.visible = false
	add_child(_lamp)

func set_running(on: bool) -> void:
	running = on
	_smoke.emitting = on
	_lamp.visible = on

func set_cans(n: int) -> void:
	for i in _cans.size():
		_cans[i].visible = i < n

func pull(amount: float) -> void:
	_cord.position.z = -0.23 - amount * 0.34

func _process(delta: float) -> void:
	_time += delta
	_body.position = Vector3(sin(_time * 71.0), 0, cos(_time * 83.0)) * (0.0035 if running else 0.0)
