class_name TitleStage
extends Node3D
## Living backdrop for the menus: the dark store, the rain, and someone at the window. After the last night, the same
## window in the morning with the power back.

var morning := false

var _camera := Camera3D.new()
var _time := 0.0
var _visitor := Visitor.new()

func _init(day := false) -> void:
	morning = day

func _ready() -> void:
	var street := Street.new()
	var store := Store.new()
	store.looks = TownLooks.clean(Profile.town.looks, Profile.data.achievements)
	add_child(street)
	add_child(store)
	street.set_town_power(false)
	store.set_bulb(0.0)
	if morning:
		street.set_town_power(true)
		store.set_bulb(1.0)
		store.set_fan(true)
		street.dawn()
		street.skip_to_morning()
	add_child(_camera)
	_camera.fov = 58
	_camera.current = true
	if morning:
		Sfx.loop("radio", -14.0)
		_process(0.0)
		return
	add_child(_visitor)
	_visitor.setup("berto", false)
	_visitor.stand_now()
	_visitor.place_hands()
	_visitor.grow_third("wrong")
	_visitor.gaze_target = _camera
	var lamp := SpotLight3D.new()
	lamp.light_color = Color("ffd9a0")
	lamp.light_energy = 5.0
	lamp.spot_range = 7.0
	lamp.spot_angle = 25.0
	lamp.shadow_enabled = true
	add_child(lamp)
	lamp.position = Vector3(1.0, 1.25, 2.6)
	lamp.look_at(Vector3(0.0, 1.30, -0.5))
	Sfx.loop("rain_roof", -8.0)
	Sfx.loop("drone", -20.0, null, "Music")
	_process(0.0)

func _process(delta: float) -> void:
	_time += delta
	_camera.position = Vector3(-0.62 + sin(_time * 0.11) * 0.10, 1.50 + sin(_time * 0.17) * 0.02, 1.95)
	_camera.look_at(Vector3(-0.58 + sin(_time * 0.09) * 0.05, 1.34, -0.4))
