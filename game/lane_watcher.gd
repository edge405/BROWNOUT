class_name LaneWatcher
extends Node3D
## Across the lane, under the dead lamp. A little nearer each time you look away between customers, and gone when
## the next one comes. It never reaches the window and cannot harm anyone.

const FROM := Vector3(3.1, 0, -6.6)
const STOP := Vector3(0.9, 0, -2.5)

var _body := MournerBody.new()
var _come := 0.0
var _away := 0.0
var _here := false
var _chance := 0.0
var _rolled := -1

func _ready() -> void:
	_body.candle = false
	add_child(_body)
	_body.position = FROM
	_body.appear(1.0)

func update(player: Player, visits: int, idle: bool, night: int, delta: float) -> void:
	if visits != _rolled:
		_rolled = visits
		_here = night >= 1 and visits >= 2 and randf() < 0.22 + 0.06 * night
		_come = 0.0
	var on := _here and idle
	var sees := player.sees(_body.position + Vector3(0, 1.4, 0))
	_away = 0.0 if sees else _away + delta
	if on and _away > 0.8:
		_away = -0.6
		_come = minf(1.0, _come + 0.24)
	_body.position = FROM.lerp(STOP, _come)
	_body.rotation.y = atan2(player.global_position.x - _body.position.x, player.global_position.z - _body.position.z)
	_body.watch = player.camera
	_body.stare = 1.0
	_body.appear(move_toward(_body.seen_amount(), 0.92 if on else 0.0, delta * (0.7 if on else 2.5)))
