class_name MournerBody
extends LadyBody
## One of the procession: veiled, upright, a candle held in both hands. The head turns only when you are rude.

var last := false
var stare := 0.0
var flame: MeshInstance3D

func _mat(tint: Color, glow: float, flow: float) -> ShaderMaterial:
	return super(tint if last else tint.darkened(0.72), glow * 0.9, flow)

func _ready() -> void:
	super()
	var b := MeshBatch.new()
	b.lathe("plastic", Vector3.ZERO, [[0.0, 0.0], [0.014, 0.0], [0.013, 0.17], [0.0, 0.17]], Color("e8dfc6"), 8)
	var stick := TownBody.pivot(self, Vector3(0, 1.045, 0.352))
	b.commit(stick, false)
	flame = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.10)
	flame.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flame.gdshader")
	flame.material_override = m
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	stick.add_child(flame)
	flame.position.y = 0.215

func pose(delta: float) -> void:
	for m in _ghost:
		m.set_shader_parameter("seen", _seen)
	visible = _seen > 0.01
	flame.visible = _seen > 0.4
	if stare > 0.25:
		aim_head(_head, 1.5, delta, 1.6)
	else:
		_head.rotation.y = lerp_angle(_head.rotation.y, 0.0, 1.0 - exp(-1.5 * delta))
		_head.rotation.x = lerp_angle(_head.rotation.x, 0.22, 1.0 - exp(-1.5 * delta))
	for i in 2:
		var x := -1.0 if i == 0 else 1.0
		_arms[i].target = Transform3D(Basis(Vector3.BACK, -x * PI * 0.5) * Basis(Vector3.RIGHT, 0.0), Vector3(x * 0.042, 1.085 + 0.004 * sin(time * 1.3), 0.272))
		_arms[i].curl = 0.85
		_arms[i].pose(delta, time)

func appear(amount: float) -> void:
	_seen = amount
