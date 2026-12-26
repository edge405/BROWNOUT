class_name Walker
extends RefCounted
## Anything that follows the ground: neighbours and creatures. Finds paths and opens doors.

var pos := Vector2.ZERO
var yaw := 0.0
var moving := 0.0            ## Current speed, for animation and footsteps.
var blocked := -1            ## Index of a barred door in the way.
var _path := PackedVector2Array()
var _at := 0
var _goal := Vector2.INF
var _age := 0.0

## Follows a route toward `to`. Returns true on arrival.
func walk_to(sim: TownSim, to: Vector2, speed: float, dt: float, near := 0.35) -> bool:
	blocked = -1
	if pos.distance_to(to) <= near:
		moving = 0.0
		return true
	_age += dt
	if _goal.distance_to(to) > 0.8 or _at >= _path.size() or _age > 4.0:
		_goal = to
		_path = sim.map.path(pos, to)
		_at = 1 if _path.size() > 1 else 0
		_age = 0.0
	if _path.is_empty():
		moving = 0.0
		return true
	var next := _path[mini(_at, _path.size() - 1)]
	var i := sim.door_between(pos, next)
	if i >= 0:
		if sim.bars[i] > 0:
			blocked = i
			moving = 0.0
			face(next, dt)
			return false
		sim.set_door(i, true, pos)
	var step := speed * dt
	face(next, dt)
	moving = speed
	if pos.distance_to(next) <= step:
		pos = next
		_at += 1
		return _at >= _path.size() and pos.distance_to(to) < maxf(near, 1.0)
	pos += (next - pos).normalized() * step
	return false

func stop() -> void:
	moving = 0.0

func reroute() -> void:
	_goal = Vector2.INF
	_path = PackedVector2Array()
	_at = 0

func face(to: Vector2, dt := 1.0) -> void:
	var d := to - pos
	if d.length_squared() > 0.0004:
		yaw = lerp_angle(yaw, atan2(-d.x, -d.y), 1.0 - exp(-9.0 * dt))

## Facing in (x, z). Yaw 0 looks north, like the camera.
func heading() -> Vector2:
	return Vector2(-sin(yaw), -cos(yaw))
