class_name DogBody
extends TownBody
## The aswang running as a dog. While luring it wears a neighbour instead.

var _spine := Node3D.new()
var _head: Node3D
var _jaw: Node3D
var _legs: Array[Limb] = []
var _person: Visitor
var _low := 0.0

func _ready() -> void:
	var fur := skin(Color(0.115, 0.095, 0.085), 0.75)
	add_child(_spine)
	_spine.position.y = 0.72
	part("dog", "body", _spine, fur)
	_head = pivot(_spine, Vector3(0, 0.17, 0.68))
	part("dog", "head", _head, fur)
	_jaw = pivot(_head, Vector3(0, -0.028, 0.075))
	part("dog", "jaw", _jaw, fur)
	eyes(_head, [Vector3(-0.043, 0.047, 0.090), Vector3(0.043, 0.047, 0.090)], 0.0135, Color("d8a23a"), 2.2)
	for z: float in [0.36, -0.42]:
		for x: float in [-0.095, 0.095]:
			_legs.append(Limb.create(_spine, Vector3(x, -0.02 if z > 0.0 else 0.0, z), "dog", "upper", "lower", Vector3(0, -0.30, -0.035), fur))

func show_state(data: Array) -> void:
	super(data)
	var lure := state == "lure"
	if lure and not _person:
		_person = Visitor.new()
		add_child(_person)
		_person.setup(data[7], data[8] != "dry")
		_person.position = Vector3.ZERO
		_person.set_process(true)
		_person.give_legs()
		if data[8] == "hands":
			_person.hands = Visitor.Hands.BEG
			_person.grow_third("wrong")
		else:
			_person.hands = Visitor.Hands.BEG
	elif not lure and _person:
		_person.queue_free()
		_person = null
	_spine.visible = not lure

func pose(delta: float) -> void:
	if _person:
		_person.gaze_target = watch
		return
	var run := clampf(pace / 4.0, 0.0, 1.3)
	var crouch: float = {"howl": 0.10, "search": 0.10, "stun": 0.34, "pound": 0.0}.get(state, 0.03)
	_low = lerpf(_low, crouch, 1.0 - exp(-6.0 * delta))
	phase = fposmod(phase + delta * pace * 0.9, TAU)
	var bound := sin(phase) * run
	_spine.position.y = 0.70 - _low + absf(bound) * 0.07 + sin(time * 2.2) * 0.006
	_spine.rotation = Vector3(bound * 0.11 + (-0.24 if state == "howl" else 0.0) + (-0.5 if state == "pound" and fmod(time, 1.6) < 0.35 else 0.0), 0, sin(time * 1.3) * 0.02)
	for i in 4:
		var front := i < 2
		var off := (0.0 if i % 2 == 0 else 0.7) + (0.0 if front else PI * 0.85)
		var s := sin(phase + off)
		var fold := maxf(0.0, cos(phase + off))
		_legs[i].pose(-s * 0.75 * run + (0.10 if front else -0.18) + _low * (0.9 if front else 1.4), (fold * 1.0 * run + 0.12 + _low * 1.4) * (-1.0 if front else 1.0) * (0.55 if front else 1.0))
	aim_head(_head, 0.9, delta, 7.0)
	if state == "howl":
		_head.rotation.x = lerp_angle(_head.rotation.x, -0.95, 1.0 - exp(-10.0 * delta))
	_jaw.rotation.x = lerpf(_jaw.rotation.x, {"howl": 0.75, "chase": 0.42 + 0.12 * sin(time * 11.0), "pound": 0.5}.get(state, 0.10 + 0.05 * sin(time * 5.0)), 1.0 - exp(-9.0 * delta))
