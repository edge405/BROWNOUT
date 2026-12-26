class_name Neighbours
extends Node
## The people behind the lit windows, by ear. A videoke through two walls, a television, dogs that answer each
## other. When something hunts nearby they all stop at once and stay quiet for a while, as people do.

const VIDEOKE := Vector3(11.0, 1.4, 3.5)
const TV := Vector3(7.0, 1.4, -11.0)
const LEAKS: Array[Vector3] = [Vector3(-1.95, 0.05, 1.35), Vector3(-0.35, 0.05, 4.05), Vector3(2.05, 0.05, 2.45)]

var _nerve := 1.0            ## 0 while the street holds its breath.
var _next := 9.0
var _drip := 1.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()

## `hour` runs 0..1 over the night: the singing gives up first, then the television.
func update(grid: bool, hour: float, hush: float, own: Vector2, ending: bool, delta: float) -> void:
	if hush > 0.35:
		_nerve = 0.0
	else:
		_nerve = move_toward(_nerve, 1.0, delta / 24.0)
	var brave := _nerve >= 0.98 and not ending
	Sfx.loop("videoke", -5.0 if grid and brave and hour < 0.45 else -60.0, VIDEOKE, "Muffled")
	Sfx.loop("tv", -9.0 if grid and brave and hour < 0.75 else -60.0, TV, "Muffled")
	_drip -= delta
	if _drip <= 0.0:
		_drip = _rng.randf_range(0.5, 2.4)
		if TownMap.in_store(own):
			Sfx.any("drip", 3, LEAKS[_rng.randi() % 3], -15.0)
	if ending or not brave:
		return
	_next -= delta
	if _next > 0.0:
		return
	_next = _rng.randf_range(16.0, 38.0)
	var far := Vector3(own.x, 1.0, own.y) + Vector3.FORWARD.rotated(Vector3.UP, _rng.randf() * TAU) * 13.0
	match _rng.randi_range(0, 4):
		0, 1: Sfx.at("dog_far", far, -5.0, _rng.randf_range(0.85, 1.12))
		2: Sfx.at("tuko", far + Vector3(0, 3, 0), -9.0, _rng.randf_range(0.92, 1.05))
		3: Sfx.at("jeep_far", Vector3(own.x + 9.0, 1.0, -13.0), -8.0)
		4: Sfx.at("bata", Vector3(-14.0, 1.4, -11.0), -7.0)
