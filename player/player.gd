class_name Player
extends CharacterBody3D
## First-person body: movement, look, crouch, flashlight and what is in hand. No game rules.

signal interacted(target: Interactable)
signal light_pressed
signal spend_pressed
signal refused

const WALK := 2.7
const RUN := 4.1
const CROUCH := 1.35
const REACH := 2.45
const STAND_EYE := 1.56
const CROUCH_EYE := 0.62
const REFUSE_HOLD := 0.38
const CARRY := 2

var camera := Camera3D.new()
var beam := SpotLight3D.new()
var held: Array[String] = []
var focus: Interactable
var crouching := false
var active := true          ## False during cutscenes. Pause is handled by the scene tree.
var speed_scale := 1.0
var quiet_steps := false
var refuse_progress := 0.0
var shake := 0.0
var moved := 0.0            ## Metres walked, for hints and tests.
var _yaw := 0.0
var _pitch := 0.0
var _eye := STAND_EYE
var _stride := 0.0
var _hand := Node3D.new()
var _hand_light := OmniLight3D.new()
var _ray := RayCast3D.new()
var _shape := CollisionShape3D.new()
var _capsule := CapsuleShape3D.new()
var _refused := false
var tension := 0.0          ## 0..1, set by the night. Narrows the view a little.
var _bounce := 0.0
var _lean := 0.0
var _lens := 0.0
var _calm := 0.0
var _turn_was := Vector2.ZERO
var _drag := Vector2.ZERO

func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	_capsule.radius = 0.24
	_capsule.height = 1.65
	_shape.shape = _capsule
	_shape.position.y = 0.825
	add_child(_shape)
	add_child(camera)
	camera.position.y = STAND_EYE
	camera.near = 0.04
	camera.far = 60.0
	camera.current = true
	_ray.target_position = Vector3(0, 0, -REACH)
	_ray.collision_mask = 3
	camera.add_child(_ray)
	beam.top_level = true
	beam.light_color = Color("fff0d4")
	beam.light_energy = 9.5
	beam.spot_range = 11.0
	beam.spot_angle = 29.0
	beam.spot_angle_attenuation = 0.85
	beam.spot_attenuation = 0.9
	beam.shadow_enabled = true
	beam.shadow_bias = 0.03
	beam.light_volumetric_fog_energy = 0.40
	beam.light_projector = preload("res://assets/textures/beam.png")
	beam.visible = false
	add_child(beam)
	camera.add_child(_hand)
	# Goods in hand live on their own light layer so the flashlight cannot bleach them.
	beam.light_cull_mask = 1
	_hand_light.light_cull_mask = 2
	_hand_light.light_color = Color("ffd9b0")
	_hand_light.light_energy = 0.5
	_hand_light.omni_range = 1.4
	camera.add_child(_hand_light)
	Settings.changed.connect(_apply)
	_apply()

func _apply() -> void:
	camera.fov = Settings.values.fov

func place(at: Vector3, yaw := 0.0, pitch := 0.0) -> void:
	position = at
	velocity = Vector3.ZERO
	_yaw = yaw
	_pitch = pitch
	_eye = STAND_EYE
	crouching = false
	_update_camera(0.0)
	beam.global_transform = _beam_goal()

func look_toward(point: Vector3) -> void:
	var d := (point - camera.global_position).normalized()
	_yaw = atan2(-d.x, -d.z)
	_pitch = asin(clampf(d.y, -1.0, 1.0))
	_update_camera(0.0)

func _unhandled_input(event: InputEvent) -> void:
	if not active:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k: float = 0.0042 * Settings.values.sensitivity
		_yaw -= event.screen_relative.x * k
		_pitch = clampf(_pitch - event.screen_relative.y * k * (-1.0 if Settings.values.invert_y else 1.0), -1.45, 1.45)
	elif event.is_action_pressed("use") and not event.is_echo():
		_find_focus()
		if focus:
			interacted.emit(focus)
	elif event.is_action_pressed("light") and not event.is_echo():
		light_pressed.emit()
	elif event.is_action_pressed("spend") and not event.is_echo():
		spend_pressed.emit()

func _physics_process(delta: float) -> void:
	var move := Vector2.ZERO
	if active:
		move = Input.get_vector("left", "right", "forward", "back")
		crouching = Input.is_action_pressed("crouch") or (crouching and _blocked_above())
	var top := CROUCH if crouching else (RUN if running() else WALK) * speed_scale
	var want := Basis(Vector3.UP, _yaw) * Vector3(move.x, 0, move.y) * top
	velocity = velocity.lerp(want, 1.0 - exp((-14.0 if want.length_squared() > 0.0 else -18.0) * delta))
	velocity.y = 0.0
	var before := position
	move_and_slide()
	position.y = 0.0
	var step := Vector2(position.x - before.x, position.z - before.z).length()
	moved += step
	_stride += step
	if _stride > (0.62 if crouching else 0.78 if not running() else 1.05):
		_stride = 0.0
		var outside := position.z > Store.ROOM_Z + 0.2
		Sfx.any("splash" if outside else "step", 3 if outside else 4, null, (-20.0 if crouching or quiet_steps else -11.0) + (3.0 if running() else 0.0))
	_capsule.height = 0.72 if crouching else 1.65
	_shape.position.y = _capsule.height * 0.5
	if active and Input.is_action_pressed("refuse"):
		if not _refused:
			refuse_progress += delta / REFUSE_HOLD
			if refuse_progress >= 1.0:
				_refused = true
				refuse_progress = 0.0
				refused.emit()
	else:
		_refused = false
		refuse_progress = 0.0

func running() -> bool:
	return active and not crouching and Input.is_action_pressed("run") and Input.get_vector("left", "right", "forward", "back") != Vector2.ZERO

func _blocked_above() -> bool:
	return position.z < 0.86

func under_counter() -> bool:
	return crouching and position.z < 0.80 and absf(position.x) < 1.42

func _process(delta: float) -> void:
	_update_camera(delta)
	_find_focus()
	var goal := _beam_goal()
	beam.global_transform = beam.global_transform.interpolate_with(goal, 1.0 - exp(-16.0 * delta)) if beam.global_position.distance_to(goal.origin) < 1.0 else goal
	_hand.position = _hand.position.lerp(Vector3(_drag.x, -0.02 * sin(_stride * 4.0) - _drag.y, 0), 1.0 - exp(-8.0 * delta))

func _beam_goal() -> Transform3D:
	var t := camera.global_transform
	t.origin += t.basis * Vector3(0.16, -0.14, 0.0)
	return t.looking_at(camera.global_transform * Vector3(0, 0, -3.2), t.basis.y)

func _update_camera(delta: float) -> void:
	_eye = lerpf(_eye, CROUCH_EYE if crouching else STAND_EYE, 1.0 - exp(-11.0 * delta))
	shake = maxf(0.0, shake - delta * 1.6)
	var pace := Vector2(velocity.x, velocity.z).length()
	_bounce += pace * delta * 4.0
	var bob: float = sin(_bounce) * 0.016 * minf(pace / WALK, 1.3) if Settings.values.bob else 0.0
	var rattle := Vector3.ZERO
	if shake > 0.0 and Settings.values.shake:
		var t := Time.get_ticks_msec() * 0.001
		rattle = Vector3(sin(t * 47.0), sin(t * 53.0 + 1.0), sin(t * 39.0 + 2.0)) * 0.020 * shake
	var body: bool = Settings.values.bob
	# Weight goes from foot to foot, the head tips into a sidestep, and a still body keeps breathing.
	var side := Basis(Vector3.UP, _yaw).x
	_lean = lerpf(_lean, -velocity.dot(side) / WALK * 0.012 if body else 0.0, 1.0 - exp(-7.0 * delta))
	_calm += delta
	var breath := sin(_calm * (1.5 + 1.6 * tension)) * (0.0035 + 0.004 * tension) * (1.0 - minf(pace, 1.0)) if body else 0.0
	var sway := sin(_bounce * 0.5) * 0.010 * minf(pace / WALK, 1.3) if body else 0.0
	_lens = lerpf(_lens, (3.0 if pace > WALK + 0.5 else 0.0) - 4.0 * tension if body else 0.0, 1.0 - exp(-4.0 * delta))
	camera.fov = Settings.values.fov + _lens
	camera.position = Vector3(0, _eye + bob + breath, 0) + side * sway
	camera.rotation = Vector3(_pitch, _yaw, _lean) + rattle
	# What is in hand arrives a moment after the eyes do.
	if delta > 0.0:
		var turn := Vector2(wrapf(_yaw - _turn_was.x, -PI, PI), _pitch - _turn_was.y) / delta
		_drag = _drag.lerp((turn * 0.012).limit_length(0.05), 1.0 - exp(-12.0 * delta))
	_turn_was = Vector2(_yaw, _pitch)
	if is_inside_tree():
		camera.force_update_transform()

func _find_focus() -> void:
	_ray.force_raycast_update()
	var hit := _ray.get_collider() as Interactable
	focus = hit if hit and hit.prompt.call() != "" else null

## True when the camera points within `degrees` of a world point.
func aims_at(point: Vector3, degrees: float) -> bool:
	return (-camera.global_basis.z).angle_to(point - camera.global_position) < deg_to_rad(degrees)

func sees(point: Vector3) -> bool:
	return aims_at(point, 52.0)

# --- things in hand

func give(id: String) -> bool:
	if held.size() >= CARRY:
		return false
	held.append(id)
	_redraw()
	return true

func drop(id: String) -> bool:
	var i := held.find(id)
	if i < 0:
		return false
	held.remove_at(i)
	_redraw()
	return true

func empty_hands() -> void:
	held.clear()
	_redraw()

func _redraw() -> void:
	for c in _hand.get_children():
		c.free()
	for i in held.size():
		var item := ItemMesh.create(held[i])
		_hand.add_child(item)
		item.position = Vector3(0.40 if i == 0 else -0.40, -0.36, -0.58)
		item.rotation = Vector3(0.12, -0.22 if i == 0 else 0.22, -0.06 if i == 0 else 0.06)
		for m: MeshInstance3D in item.get_children():
			m.layers = 2
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_hand.position.y = -0.12
