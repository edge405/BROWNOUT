class_name Shutter
extends Node3D
## Roll-down cover. Purely visual state; the night decides when it moves.

const OPEN_Y := 2.98
const SHUT_Y := 1.68
var closed := false
var paint := Color("86a09a")
var _panel := Node3D.new()
var _shake := 0.0

func _ready() -> void:
	add_child(_panel)
	_panel.position = Vector3(0, OPEN_Y, -0.20)
	var b := MeshBatch.new()
	b.box("gi", Vector3.ZERO, Vector3(2.60, 1.34, 0.018), paint, Basis.IDENTITY, 0.0)
	for i in 14:
		b.box("metal", Vector3(0, -0.64 + i * 0.098, 0.012), Vector3(2.60, 0.018, 0.016), paint.darkened(0.19))
	b.box("wood", Vector3(0, -0.66, 0.012), Vector3(2.62, 0.05, 0.05), Color("7d4f35"))
	b.commit(_panel)

func set_closed(value: bool, instant := false) -> void:
	closed = value
	if instant:
		_panel.position.y = SHUT_Y if closed else OPEN_Y

func shake(amount := 1.0) -> void:
	_shake = amount

func shut_amount() -> float:
	return inverse_lerp(OPEN_Y, SHUT_Y, _panel.position.y)

func _process(delta: float) -> void:
	_panel.position.y = move_toward(_panel.position.y, SHUT_Y if closed else OPEN_Y, delta * (4.6 if closed else 1.9))
	_shake = move_toward(_shake, 0.0, delta * 3.0)
	_panel.position.z = -0.20 + sin(Time.get_ticks_msec() * 0.07) * 0.022 * _shake
	_panel.rotation.z = sin(Time.get_ticks_msec() * 0.053) * 0.008 * _shake
