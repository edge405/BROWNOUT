class_name DogBody
extends FigureBody
## The aswang running as a dog: someone's bones, bent to the job. While luring it wears a neighbour instead.

var _gait: Prowl
var _person: Visitor
var _stood := 0.0

func _ready() -> void:
	wear("aso", Color("3a2a22"), {cloth = "14100d", hair = "100c0a"})
	figure.tell("wet", 0.75)
	figure.tell("age", 0.8)
	eyes_like(Color("d8a02e"), 1.3, 0.0, 0.10)
	_gait = Prowl.new(figure)

func show_state(data: Array) -> void:
	super(data)
	var lure := state == "lure"
	if lure and not _person:
		_person = Visitor.new()
		add_child(_person)
		_person.setup(data[7], data[8] != "dry")
		_person.position = Vector3.ZERO
		_person.set_process(true)
		_person.hands = Visitor.Hands.BEG
		if data[8] == "hands":
			_person.grow_third("wrong")
	elif not lure and _person:
		_person.queue_free()
		_person = null
	figure.visible = not lure

func pose(delta: float) -> void:
	if _person:
		_person.gaze_target = watch
		return
	# When it loses you it stands up to look. That is when it is easiest to remember what it is.
	var upright := 0.0
	if state == "pound":
		upright = 1.0
	elif state == "stalk" and pace < 0.3:
		upright = 1.0                       # You turned round. It does not pretend.
	elif state in ["search", "prowl"] and pace < 0.3 and fmod(time, 5.0) > 1.6:
		upright = 0.92
	_stood = lerpf(_stood, upright, 1.0 - exp(-(5.0 if upright > _stood else 9.0) * delta))
	_gait.stand = _stood
	_gait.low = lerpf(_gait.low, {"howl": 0.06, "search": 0.12, "prowl": 0.07, "stalk": 0.10, "stun": 0.36, "chase": 0.05}.get(state, 0.03), 1.0 - exp(-6.0 * delta))
	_gait.pose(delta, arms, pace, time)
	if state == "pound":
		for i in 2:
			var hit := maxf(0.0, sin(time * 5.2 + i * PI))
			var x := 1.0 if i == 0 else -1.0
			grip(i, Basis(Vector3.RIGHT, -1.1), figure.at("chest").origin + Vector3(x * 0.16, 0.34, 0.30 + 0.26 * hit), 0.5, delta, 16.0)
	if state == "howl":
		var keep := watch
		watch = null
		aim(delta, 0.4, 9.0, -1.9, 0.4, Vector2(0, -1.85), 0.0)
		watch = keep
	else:
		aim(delta, 0.9, 6.0, -1.5, 0.5, Vector2(0, lerpf(-1.15, 0.0, _stood)), 0.30 * sin(time * 0.9) * _stood)
	figure.express("jaw", {"howl": 1.7, "chase": 1.1 + 0.3 * sin(time * 11.0), "pound": 1.3, "stun": 0.8}.get(state, 0.20 + 0.10 * sin(time * 5.0)))
	figure.express("tongue", 0.35 if state == "chase" else 0.0)
	figure.express("angry", 1.0)
