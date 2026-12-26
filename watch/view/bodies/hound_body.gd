class_name HoundBody
extends FightBody
## The aswang as a dog. Drops low before it leaps, stands up before it grabs.

var size := 1.0
var _gait: Prowl
var _stood := 0.0
var _low := 0.0

func _ready() -> void:
	_wear()
	ready_seen()
	_gait = Prowl.new(figure)

func _wear() -> void:
	wear("aso", Color("4a372c"), {cloth = "1b1512", hair = "15100d"}, false, true)
	figure.tell("wet", 0.75)
	figure.tell("age", 0.8)
	eyes_like(Color("ffb02e"), 2.6, 0.0, 0.10)

func pose(delta: float) -> void:
	settle(delta)
	var stand := 0.0
	var low := 0.05
	var leap := 0.0
	var reach := 0.0
	var wide := 0.0
	match state:
		"wind":
			match blow:
				"kagat": low = 0.16 * p; stand = 0.32 * p; reach = 0.0
				"sunggab": stand = smoothstep(0.0, 0.6, p); wide = stand
				_: low = 0.10 + 0.24 * smoothstep(0.0, 0.7, p)
		"strike":
			match blow:
				"kagat": stand = 0.30; reach = sin(p * PI)
				"sunggab": stand = 0.75; reach = p; wide = 1.0 - p; leap = sin(p * PI) * 0.25
				_: leap = sin(p * PI) * 0.75; reach = 0.6 + 0.4 * p
		"rest": low = 0.14 * (1.0 - p)
		"stun": low = 0.34
		"cower": low = 0.30; stand = 0.25
		"flinch": low = 0.16
		"lie": low = 0.36
		"feed", "break": stand = 0.9; reach = maxf(0.0, sin(time * 7.0))
		"guard": stand = 0.92 if fmod(time, 6.0) > 3.4 and pace < 0.3 else 0.0
		"circle": low = 0.10
	_stood = lerpf(_stood, stand, 1.0 - exp(-(16.0 if state in ["strike", "wind"] else 7.0) * delta))
	_low = lerpf(_low, low, 1.0 - exp(-14.0 * delta))
	_gait.stand = _stood
	_gait.low = _low
	_gait.pose(delta, arms, pace / size, time)
	_lift = lerpf(_lift, leap, 1.0 - exp(-24.0 * delta))
	if gone == 0.0:
		figure.position.y = _lift
	var chest := figure.at("chest").origin
	for i in 2:
		var x := 1.0 if i == 0 else -1.0
		if wide > 0.05:
			claw(i, chest + Vector3(x * (0.24 + 0.38 * wide), 0.18 + 0.16 * wide, 0.20 + 0.45 * reach), delta, 1.8)
		elif reach > 0.05:
			claw(i, chest + Vector3(x * 0.17, 0.05 + 0.05 * sin(time * 7.0 + i * PI), 0.30 + 0.32 * reach), delta)
		elif state == "cower":
			claw(i, figure.at("head").origin + Vector3(x * 0.07, 0.02, 0.17), delta, 0.6, 16.0, 0.2)
	figure.turn("spine", Quaternion.from_euler(Vector3(0.10, 0, 0) + bend() + (Vector3(0, 0.25 * sin(time * 8.0), 0.2 * sin(time * 5.0)) if state == "stun" else Vector3.ZERO)))
	var down := state in ["stun", "cower"]
	aim(delta, 0.9, 9.0, -1.5, 0.5, Vector2(0, lerpf(-1.15, 0.0, _stood)), 0.4 * sin(time * 6.0) if down else 0.12 * sin(time * 0.9))
	figure.express("jaw", {"wind": 1.3, "strike": 2.0, "stun": 0.9, "circle": 0.5 + 0.2 * sin(time * 6.0), "feed": 1.4}.get(state, 0.3 + 0.1 * sin(time * 5.0)))
	figure.express("angry", 1.0)
	figure.express("tongue", 0.4 if state == "stun" else 0.0)
