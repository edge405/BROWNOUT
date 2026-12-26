class_name Haunts
extends Node3D
## Small things that are only there to be noticed: a step too many behind you, a hooded shape at the edge of the
## light. They cannot hurt, never come closer in the barangay, and never appear while something real is hunting.

var _watcher := MournerBody.new()
var _wait := 0.0
var _left := 0.0
var _seen_for := 0.0
var _steps := 0
var _step_in := 0.0
var _walked := 0.0
var _rng := RandomNumberGenerator.new()

func _ready() -> void:
	_rng.randomize()
	_wait = _rng.randf_range(45.0, 80.0)
	_watcher.candle = false
	add_child(_watcher)
	_watcher.appear(1.0)                        # drawn once behind the title card
	_watcher.position = Vector3(-2.0, 0, -4.0)

func update(s: Dictionary, own: Vector2, eye: Player, night: int, delta: float) -> void:
	var me: Dictionary = s.me
	var calm: bool = me.hide < 0 and me.down <= 0.0 and me.watch < 0 and not me.get("chased", false) and TownSounds.hush(s, own) < 0.2 and (s.omen as Array).is_empty()
	_follow_steps(own, eye, calm, delta)
	if _left > 0.0:
		_stand(own, eye, calm, delta)
		return
	_watcher.appear(0.0)
	_watcher.visible = false
	_wait -= delta
	if _wait > 0.0 or not calm or TownMap.shared().roofed(own):
		return
	_wait = _rng.randf_range(50.0, 110.0) / (0.8 + 0.12 * night)
	if _rng.randf() < 0.45:
		_steps = -1
	else:
		_place(own, eye)

## Waits until you walk, then takes a few steps more than you did.
func _follow_steps(own: Vector2, eye: Player, calm: bool, delta: float) -> void:
	if _steps == 0:
		return
	var pace := Vector2(eye.velocity.x, eye.velocity.z).length()
	if _steps < 0:
		_walked = _walked + delta if pace > 1.2 and calm else (0.0 if pace > 0.4 or not calm else _walked)
		if _walked > 2.5 and pace < 0.4:
			_steps = _rng.randi_range(2, 4)
			_step_in = 0.38
			_walked = 0.0
		return
	_step_in -= delta
	if _step_in <= 0.0:
		_step_in = _rng.randf_range(0.44, 0.52)
		_steps -= 1
		var back := eye.camera.global_basis.z
		Sfx.any("mud" if absf(own.y + 4.6) > 3.2 else "splash", 3, eye.position + Vector3(back.x, 0, back.z).normalized() * (2.6 + _steps * 0.5), -6.0)

func _place(own: Vector2, eye: Player) -> void:
	var map := TownMap.shared()
	var ahead := -eye.camera.global_basis.z
	for i in 14:
		var a := atan2(ahead.x, ahead.z) + _rng.randf_range(0.35, 0.95) * (1.0 if _rng.randf() < 0.5 else -1.0)
		var p := own + Vector2(sin(a), cos(a)) * _rng.randf_range(11.0, 15.5)
		if TownMap.BOUNDS.has_point(p) and map.walkable(p) and not map.roofed(p) and map.sight(own, p):
			_watcher.position = Vector3(p.x, 0, p.y)
			_watcher.rotation.y = atan2(own.x - p.x, own.y - p.y) + _rng.randf_range(-0.5, 0.5)
			_watcher.watch = eye.camera
			_watcher.stare = 1.0
			_left = _rng.randf_range(9.0, 16.0)
			_seen_for = 0.0
			return
	_wait = 6.0

func _stand(own: Vector2, eye: Player, calm: bool, delta: float) -> void:
	_left -= delta
	var at := Vector2(_watcher.position.x, _watcher.position.z)
	var to := (_watcher.position + Vector3(0, 1.4, 0) - eye.camera.global_position).normalized()
	var angle := rad_to_deg(to.angle_to(-eye.camera.global_basis.z))
	var lamp := eye.beam.visible and angle < 12.0
	_seen_for += delta if angle < 28.0 else 0.0
	# It is gone the moment you look away, or while you are still deciding whether it was there.
	var stay := calm and at.distance_to(own) > 9.0 and not (_seen_for > 0.5 and angle > 50.0) and _seen_for < (0.8 if lamp else 4.0)
	_watcher.visible = true
	_watcher.appear(move_toward(_watcher.seen_amount(), 0.9 if stay else 0.0, delta * (1.2 if stay else 3.0)))
	if not stay and _watcher.seen_amount() <= 0.01 or _left <= 0.0 and angle > 50.0:
		_left = 0.0
		_watcher.visible = false
