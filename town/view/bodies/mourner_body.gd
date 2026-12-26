class_name MournerBody
extends LadyBody
## One of the procession: hooded, upright, a candle held in both hands. The head turns only when you are rude.

var last := false
var candle := true
var stare := 0.0
var flame: MeshInstance3D
var _stick: Node3D
var _gait: Gait
var _was := Vector3.INF

func _dress() -> void:
	if last:
		super()
	else:
		wear("mourner", Color("8f8a82"), {cloth = "121116" if candle else "6d7076"}, true, true)
		figure.tell("pallor", 0.8)
		figure.tell("wet", 0.5)
		figure.tell("age", 1.2)
		figure.tell("cold", 0.10 if candle else 0.30)
		figure.looks.cloth.set_shader_parameter("dirt", 0.4)
		eyes_like(Color("0a0b0c"), 0.0, 1.0, 0.03)
	_gait = Gait.new(figure)
	_gait.length = 0.6
	if not candle:
		return
	var b := MeshBatch.new()
	b.lathe("plastic", Vector3.ZERO, [[0.0, 0.0], [0.014, 0.0], [0.013, 0.17], [0.0, 0.17]], Color("e8dfc6"), 8)
	_stick = TownBody.pivot(self)
	b.commit(_stick, false)
	flame = MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.10)
	flame.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flame.gdshader")
	flame.material_override = m
	flame.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_stick.add_child(flame)
	flame.position.y = 0.215

func pose(delta: float) -> void:
	figure.tell("seen", _seen)
	visible = _seen > 0.01
	if candle:
		flame.visible = _seen > 0.4
	var speed := 0.0
	if _was != Vector3.INF and delta > 0.0:
		speed = minf(_was.distance_to(global_position) / delta, 1.6)
	_was = global_position
	_gait.pose(delta, speed, Vector3.ZERO, Vector3(0.10, 0, 0))
	if stare > 0.25:
		aim(delta, 1.55, 1.6)
	else:
		var keep := watch
		watch = null
		aim(delta, 0.5, 1.5, -0.5, 0.5, Vector2(0, 0.42))
		watch = keep
	figure.express("jaw", 0.10 + 0.10 * absf(sin(time * 3.1)) + smoothstep(0.25, 1.0, stare) * 0.9)
	if not candle:
		for i in 2:
			_hang(i, delta, 0.0)
		return
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		grip(i, Basis(Vector3.UP, -x * 0.55) * Basis(Vector3.BACK, -x * PI * 0.5), Vector3(x * 0.040, 1.060 + i * 0.045 + 0.004 * sin(time * 1.3), 0.235), 0.95, delta)
	_stick.position = Vector3(0, 1.03 + figure.position.y, 0.315)

func appear(amount: float) -> void:
	_seen = amount
