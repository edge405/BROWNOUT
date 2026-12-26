class_name TownEye
extends Player
## First person in the barangay. Turns keys into commands and draws the body the simulation reports.
## Looking is immediate; everything else waits for the authority.

const HIDE_EYE := {counter = 0.62, drum = 0.80, tricycle = 0.98, cabinet = 1.36, bush = 0.92}
const TABLE_SLOTS := ["slot1", "slot2", "slot3", "slot4", "slot5"]

var session: Session
var aim := {}
var slot := 0
var hunter := false
var auto: Callable           ## Tests and demos may drive instead of the keyboard: func(snapshot) -> Cmd
var replaying := false       ## Watching a tape: the mouse and keys do nothing.
var dread := 0.0             ## How close a hunter is, for the flashlight's nerves.
var _edges := 0
var _shown := "?"
var _fall := 0.0
var _swing := 0.0
var _hide_seen := -1

func _ready() -> void:
	super()
	collision_layer = 0
	collision_mask = 0
	_ray.enabled = false
	camera.far = 64.0
	beam.spot_range = 24.0
	beam.light_energy = 12.5
	beam.spot_attenuation = 0.45
	beam.light_volumetric_fog_energy = 0.22
	place(position, _yaw, _pitch)

func _physics_process(_delta: float) -> void:
	pass

func _process(_delta: float) -> void:
	pass

func _unhandled_input(event: InputEvent) -> void:
	if not active or replaying:
		return
	if event is InputEventMouseMotion:
		super(event)
		return
	if event.is_echo() or not event.is_pressed():
		return
	for i in TABLE_SLOTS.size():
		if event.is_action_pressed(TABLE_SLOTS[i]):
			slot = i
			if hunter and i < 3:
				_edges |= Cmd.FORM
	var slots: int = session.now.me.get("slots", 4)
	if event.is_action_pressed("slot_next"):
		slot = (slot + 1) % slots
	elif event.is_action_pressed("slot_prev"):
		slot = posmod(slot - 1, slots)
	elif event.is_action_pressed("use"):
		_edges |= Cmd.USE
	elif event.is_action_pressed("light"):
		_edges |= Cmd.CUT if hunter else Cmd.LIGHT
	elif event.is_action_pressed("spend"):
		_edges |= Cmd.HOWL if hunter else Cmd.APPLY
	elif event.is_action_pressed("drop") and not hunter:
		_edges |= Cmd.DROP
	elif event.is_action_pressed("calm") and hunter:
		_edges |= Cmd.FACE

## One tick of input. Presses made since the last tick are spent here.
func sample() -> Cmd:
	if auto.is_valid():
		var driven: Cmd = auto.call(session.now)
		_yaw = driven.yaw
		_pitch = driven.pitch
		slot = driven.slot
		return driven
	var c := Cmd.new()
	c.yaw = _yaw
	c.pitch = _pitch
	c.slot = slot
	if not active:
		_edges = 0
		return c
	var m := Input.get_vector("left", "right", "forward", "back")
	c.move = Vector2(signf(m.x) if absf(m.x) > 0.3 else 0.0, signf(m.y) if absf(m.y) > 0.3 else 0.0).normalized()
	c.buttons = _edges
	_edges = 0
	for held_key: Array in [["run", Cmd.RUN], ["crouch", Cmd.CROUCH], ["refuse", Cmd.REFUSE], ["calm", Cmd.CALM]]:
		if Input.is_action_pressed(held_key[0]) and not (hunter and held_key[0] in ["refuse", "calm"]):
			c.buttons |= held_key[1]
	c.target = aim.get("id", Cmd.NONE)
	return c

func press(bit: int) -> void:
	_edges |= bit

## Called every frame after the session has advanced.
func follow(delta: float) -> void:
	var me: Dictionary = session.now.me
	velocity = Vector3(session.own_velocity.x, 0, session.own_velocity.y)
	var hide: int = me.hide
	if hide != _hide_seen:
		_hide_seen = hide
		if hide >= 0:
			var h: Dictionary = TownMap.HIDES[hide]
			var d: Vector2 = h.out - h.at
			_yaw = atan2(-d.x, -d.y)
			_pitch = 0.0
	var at := session.own
	if hide >= 0:
		var h: Dictionary = TownMap.HIDES[hide]
		at = (h.at as Vector2).lerp(h.out, 0.0 if h.kind == "counter" else 0.66)
	position = Vector3(at.x, 0, at.y)
	crouching = me.get("crouch", false) or hide >= 0
	_fall = move_toward(_fall, 1.0 if me.down > 0.0 else 0.0, delta * (2.6 if me.down > 0.0 else 1.4))
	refuse_progress = me.get("refuse", 0.0)
	_update_camera(delta)
	if hide >= 0:
		camera.position.y = lerpf(camera.position.y, HIDE_EYE[TownMap.HIDES[hide].kind], 1.0)
		camera.position += Vector3(sin(Time.get_ticks_msec() * 0.0013) * 0.004, sin(Time.get_ticks_msec() * 0.0021) * 0.006, 0)
	if hunter and me.form == "aso":
		camera.position.y = 0.82
	if _fall > 0.0:
		var f := _fall * _fall
		camera.position.y = lerpf(camera.position.y, 0.22, f)
		camera.rotation.z = f * 1.1
	_steps(delta, me)
	beam.visible = me.get("light", false)
	tension = lerpf(tension, 0.0 if hunter else clampf(maxf(me.get("seen", 0.0), 0.8 if me.get("chased", false) else 0.0), 0.0, 1.0), 1.0 - exp(-2.5 * delta))
	# A dying battery stutters, and so does a good one when something stands close.
	var t := Time.get_ticks_msec() * 0.001
	var weak: float = 0.5 + 0.35 * absf(sin(t * 7.0)) if float(me.get("battery", 1.0)) < 0.14 else 1.0
	if dread > 0.7 and fmod(t, 3.7) < 0.16:
		weak *= 0.3 + 0.7 * absf(sin(t * 61.0))
	beam.light_energy = 12.5 * weak
	var goal := _beam_goal()
	beam.global_transform = beam.global_transform.interpolate_with(goal, 1.0 - exp(-16.0 * delta)) if beam.global_position.distance_to(goal.origin) < 1.0 else goal
	_carry(delta, me)
	camera.force_update_transform()
	_choose(me)

func _steps(delta: float, me: Dictionary) -> void:
	var pace := velocity.length()
	_stride += pace * delta
	moved += pace * delta
	if _stride < (0.62 if crouching else 0.78 if pace < 3.4 else 1.05):
		return
	_stride = 0.0
	var soft := crouching or quiet_steps
	if TownMap.shared().roofed(session.own):
		Sfx.any("step", 4, null, -20.0 if soft else -11.0)
	elif absf(session.own.y + 4.6) < 3.2:
		Sfx.any("splash", 3, null, -20.0 if soft else -11.0)
	else:
		Sfx.any("mud", 3, null, -19.0 if soft else -9.0)

## Only the chosen thing is in hand; the rest is in the bag.
func _carry(delta: float, me: Dictionary) -> void:
	if hunter:
		return
	var bag: Array = me.bag
	var id: String = bag[me.slot][0] if me.slot < bag.size() else ""
	if id != _shown:
		_shown = id
		for c in _hand.get_children():
			c.free()
		if id != "":
			var item := GearMesh.create(id)
			_hand.add_child(item)
			var tool := id in ["pagi", "tabla"]
			item.position = Vector3(0.36, -0.40 if tool else -0.36, -0.60)
			item.rotation = Vector3(-0.25, -0.35, -0.10) if tool else Vector3(0.12, -0.22, -0.06)
			for m: MeshInstance3D in item.get_children():
				m.layers = 2
				m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_hand.position.y = -0.14
	_swing = maxf(0.0, _swing - delta * 2.6)
	var s := sin((1.0 - _swing) * PI) if _swing > 0.0 else 0.0
	_hand.rotation = Vector3(-1.1 * s, 0.7 * s, 0.4 * s)
	_hand.position = _hand.position.lerp(Vector3(-0.10 * s + _drag.x, -_drag.y - 0.02 * sin(_bounce * 0.5) - (0.5 if me.hide >= 0 else 0.0), -0.12 * s), 1.0 - exp(-9.0 * delta))

func swing() -> void:
	_swing = 1.0

func _choose(me: Dictionary) -> void:
	aim = {}
	if not active or me.down > 0.0 or me.hide >= 0 or me.watch >= 0 or hunter:
		return
	var s := session.now
	aim = Aim.pick(s, camera.global_position, -camera.global_basis.z, Snapshot.shut_rects(s), func(g: Dictionary) -> String: return Aim.words(s, g))

func _find_focus() -> void:
	focus = null
