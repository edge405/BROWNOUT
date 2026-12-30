class_name WatchEye
extends Node3D
## The player's eyes and input. Looking around is immediate; walking follows the battle, smoothed between ticks.

signal bench_wanted

var camera := Camera3D.new()
var beam := SpotLight3D.new()
var hands := WatchHands.new()
var active := true
var torch := false
var auto := Callable()              ## A bot's hands instead of the player's: func(battle) -> Intent.
var building := ""                  ## What is being placed, or nothing.
var build_at := Vector2.ZERO
var build_ok := false
var orders: Array = []
var shake := 0.0
var _yaw := 0.0
var _pitch := 0.0
var _punch := Vector2.ZERO          ## A knock to the view that springs back.
var _roll := 0.0
var _weapon := ""
var _lost := {}                     ## Presses seen between two ticks, so a quick tap is never dropped.
var _bounce := 0.0
var _lens := 0.0
var _side := 0.0
var _height := Fighter.EYE
var _wheel := 0
var _fall := 0.0

const PRESSES := {"hit": Intent.HIT, "guard": Intent.GUARD, "dodge": Intent.DODGE, "act": Intent.USE, "salt": Intent.SALT, "fire": Intent.FIRE, "heal": Intent.HEAL}

func _ready() -> void:
	add_child(camera)
	camera.near = 0.04
	camera.far = 70.0
	camera.current = true
	camera.position.y = Fighter.EYE
	camera.add_child(hands)
	beam.top_level = true
	beam.light_color = Color("fff0d4")
	beam.light_energy = 11.0
	beam.spot_range = 22.0
	beam.spot_angle = 27.0
	beam.spot_angle_attenuation = 0.8
	beam.spot_attenuation = 0.5
	beam.shadow_enabled = true
	beam.shadow_bias = 0.03
	beam.light_volumetric_fog_energy = 0.18
	beam.light_projector = preload("res://assets/textures/beam.png")
	beam.light_cull_mask = 1
	beam.visible = false
	add_child(beam)

func face(yaw: float, pitch := 0.0) -> void:
	_yaw = yaw
	_pitch = pitch

func yaw() -> float:
	return _yaw

func _unhandled_input(event: InputEvent) -> void:
	if not active or auto.is_valid():
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k: float = 0.0042 * Settings.values.sensitivity
		_yaw -= event.screen_relative.x * k
		_pitch = clampf(_pitch - event.screen_relative.y * k * (-1.0 if Settings.values.invert_y else 1.0), -1.45, 1.45)
		hands.turn(event.screen_relative * Settings.values.sensitivity)
		return
	if event.is_echo() or not event.is_pressed():
		return
	if event.is_action("torch"):
		torch = not torch
		Sfx.play("click", -10.0)
	elif event.is_action("build"):
		building = "" if building != "" else Armory.BUILD_ORDER[0]
		Sfx.play("ui", -10.0)
	elif building != "":
		_pick_build(event)
	else:
		if event.is_action("slot_next"): _wheel = 1
		elif event.is_action("slot_prev"): _wheel = -1
		for i in 5:
			if event.is_action("slot%d" % (i + 1)):
				_wheel = 10 + i
		for a: String in PRESSES:
			if event.is_action(a):
				_lost[a] = true

func _pick_build(event: InputEvent) -> void:
	var order: Array = Armory.BUILD_ORDER
	var i := order.find(building)
	if event.is_action("slot_next"): building = order[(i + 1) % order.size()]
	elif event.is_action("slot_prev"): building = order[(i - 1 + order.size()) % order.size()]
	elif event.is_action("guard"): building = ""
	elif event.is_action("hit"): orders.append(["build", building, build_at.x, build_at.y, _yaw])
	else:
		for k in order.size():
			if event.is_action("slot%d" % (k + 1)):
				building = order[k]
		if event.is_action("dodge"):
			building = ""
			_lost["dodge"] = true

## What the hands and feet ask for in this tick.
func sample(b: Battle, f: Fighter) -> Intent:
	if auto.is_valid():
		var made: Intent = auto.call(b)
		_yaw = made.yaw
		_pitch = made.pitch
		torch = made.has(Intent.TORCH)
		return made
	var c := Intent.new()
	c.yaw = _yaw
	c.pitch = _pitch
	c.orders = orders
	orders = []
	if torch:
		c.bits |= Intent.TORCH
	if not active:
		_lost.clear()
		return c
	c.move = Input.get_vector("left", "right", "forward", "back")
	if Input.is_action_pressed("run"):
		c.bits |= Intent.RUN
	for a: String in PRESSES:
		if building != "" and a in ["hit", "guard"]:
			continue
		if Input.is_action_pressed(a) or _lost.has(a):
			c.bits |= PRESSES[a]
	_lost.clear()
	if _wheel != 0:
		c.weapon = _choose(f)
		_wheel = 0
	return c

func _choose(f: Fighter) -> String:
	if _wheel >= 10:
		return f.owned[_wheel - 10] if _wheel - 10 < f.owned.size() else ""
	return f.owned[(f.owned.find(f.weapon) + _wheel + f.owned.size()) % f.owned.size()]

func punch(by: Vector2, roll := 0.0) -> void:
	if Settings.values.shake:
		_punch += by
		_roll += roll

func jar(by: float) -> void:
	if Settings.values.shake:
		shake = maxf(shake, by)

## Where the camera is now. `at` is the smoothed place of the feet.
func follow(f: Fighter, at: Vector3, delta: float) -> void:
	position = at
	var pace := f.vel.length() if f.act != "dodge" else 0.0
	_bounce += pace * delta * 2.05
	var bob: bool = Settings.values.bob
	var stride := _bounce
	_punch *= exp(-11.0 * delta)
	_roll *= exp(-9.0 * delta)
	shake = maxf(0.0, shake - delta * 2.4)
	var side := Basis(Vector3.UP, _yaw).x
	var drift := f.vel.dot(Vector2(side.x, side.z))
	_side = lerpf(_side, -drift / Fighter.WALK * 0.014 if bob else 0.0, 1.0 - exp(-8.0 * delta))
	var want := Fighter.EYE - f.stoop()
	if f.act == "dodge": want -= 0.34 * sin(clampf(f.act_t / f.act_len, 0.0, 1.0) * PI)
	if f.act == "search" or f.act == "build": want -= 0.45
	_fall = move_toward(_fall, 1.0 if f.act == "down" else 0.0, delta * (2.6 if f.act == "down" else 9.0))
	_height = lerpf(_height, lerpf(want, 0.35, _fall), 1.0 - exp(-16.0 * delta))
	var up := absf(sin(stride * PI * 0.5)) * 0.030 * minf(pace / Fighter.WALK, 1.5) if bob else 0.0
	camera.position = Vector3(0, _height + up, 0)
	var rattle := Vector3.ZERO
	if shake > 0.0:
		var t := Time.get_ticks_msec() * 0.001
		rattle = Vector3(sin(t * 61.0), sin(t * 53.0 + 1.0), sin(t * 47.0 + 2.0)) * 0.022 * shake * shake
	camera.rotation = Vector3(_pitch + _punch.y, _yaw + _punch.x, _side + _roll + _fall * 0.9) + rattle
	var wide := 0.0
	if f.act == "" and pace > 4.4: wide = 6.0
	elif f.act == "dodge": wide = 7.0
	elif f.act == "draw": wide = -9.0 * f.draw
	elif f.act == "charge": wide = -4.0
	_lens = lerpf(_lens, wide if bob else minf(wide, 0.0), 1.0 - exp(-9.0 * delta))
	camera.fov = Settings.values.fov + _lens
	camera.force_update_transform()
	hands.pose(f, delta, pace, stride)
	hands.visible = _fall < 0.7
	beam.visible = f.torch and _fall < 0.5
	var goal := camera.global_transform
	goal.origin += goal.basis * Vector3(-0.22, -0.16, -0.1)
	goal = goal.looking_at(camera.global_transform * Vector3(0, 0, -7.0), goal.basis.y)
	beam.global_transform = beam.global_transform.interpolate_with(goal, 1.0 - exp(-22.0 * delta)) if beam.global_position.distance_to(goal.origin) < 1.5 else goal

## Ground under the crosshair, for placing things.
func aim_ground(f: Fighter) -> Vector2:
	var a := f.aim()
	var reach := 2.6
	if a.y < -0.05:
		reach = clampf(Fighter.EYE / -a.y * Vector2(a.x, a.z).length(), 1.1, 3.4)
	return f.pos + f.facing() * reach
