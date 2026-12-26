class_name GiantBody
extends FightBody
## The kapre on his feet, with half a tree in his hand. While he is only minding his own business the seated one stands in.

const SIZE := 1.62

var friend := false
var _gait: Gait
var _sitting: KapreBody
var _club := Node3D.new()
var _slump := 0.0
var _bow := 0.0

func _ready() -> void:
	wear("kapre", Color("5a4231"), {cloth = "38281a", hair = "1a130f"}, false, true)
	ready_seen()
	figure.scale = Vector3.ONE * SIZE
	figure.tell("wet", 0.35)
	figure.tell("age", 1.1)
	eyes_like(Color("ff9a2e"), 2.2, 0.0, 0.12)
	_gait = Gait.new(figure)
	_gait.length = 1.25
	add_child(_club)
	var b := MeshBatch.new()
	b.rod("bark", Vector3(0, -0.25, 0), Vector3(0, 0.55, 0), 0.055, Color("6b5a48"), 9)
	b.rod("bark", Vector3(0, 0.55, 0), Vector3(0.05, 1.45, 0.03), 0.095, Color("5f5040"), 9)
	for i in 5:
		var a := i * 2.1
		b.rod("bark", Vector3(0.03, 0.7 + i * 0.15, 0), Vector3(0.03 + cos(a) * 0.26, 0.84 + i * 0.15, sin(a) * 0.26), 0.028, Color("57493b"), 6)
	b.commit(_club)

func pose(delta: float) -> void:
	settle(delta)
	var seat := state == "lie"
	if seat and not _sitting:
		_sitting = KapreBody.new()
		add_child(_sitting)
	elif not seat and _sitting:
		_sitting.queue_free()
		_sitting = null
	figure.visible = not seat
	_club.visible = not seat
	if seat:
		_sitting.watch = watch
		_sitting.pace = 0.0
		return
	_slump = lerpf(_slump, 1.0 if state == "stun" else 0.0, 1.0 - exp(-7.0 * delta))
	var slam := blow == "bagsak"
	var toss := blow == "bato"
	var up := 0.0
	var across := 0.0
	if state == "wind":
		up = ease(p, 0.5) if slam or toss else 0.0
		across = 0.0 if slam or toss else ease(p, 0.5)
	elif state == "strike":
		up = 1.0 - ease(minf(p * 1.5, 1.0), 0.5) if slam or toss else 0.0
		across = lerpf(1.0, -1.0, ease(minf(p * 1.3, 1.0), 0.6)) if not slam and not toss else 0.0
	elif state == "rest":
		across = 0.0 if slam or toss else -1.0 + p
	_bow = lerpf(_bow, (0.75 if slam and state in ["strike", "rest"] and p < 0.6 else 0.0) - 0.35 * up, 1.0 - exp(-18.0 * delta))
	_gait.crouch = 0.04 + 0.30 * _slump + 0.16 * maxf(_bow, 0.0)
	_gait.pose(delta, pace / SIZE, Vector3(0.02 * sin(time * 0.6), 0, 0), Vector3(0.14 + _bow + 0.4 * _slump, -0.65 * across + 0.05 * sin(time * 0.4), 0.0) + bend() * 0.5)
	var at := Vector3(-0.30, 1.02, 0.30)
	var tilt := Basis(Vector3.RIGHT, 0.55)
	if up > 0.01 or slam and state in ["strike", "rest"]:
		at = Vector3(-0.14, 1.02, 0.42).lerp(Vector3(-0.14, 1.86, 0.02), up)
		tilt = Basis(Vector3.RIGHT, lerpf(1.75, -0.45, up))
	elif across != 0.0:
		at = Vector3(-0.34 * across - 0.05, 1.12, 0.40 - 0.15 * absf(across))
		tilt = Basis(Vector3.UP, across * -1.35) * Basis(Vector3.RIGHT, 1.35)
	arms[1].pole = Vector3(-0.8, -0.3, -0.7)
	grip(1, tilt * Basis(Vector3.BACK, 0.0) * Basis(Vector3.RIGHT, -0.2), at, 0.85, delta, 17.0)
	if slam or toss and state != "rest":
		grip(0, tilt, at + Vector3(0.22, 0.05, 0.02), 0.8, delta, 17.0)
	else:
		grip(0, Basis(Vector3.BACK, 1.1) * Basis(Vector3.RIGHT, 1.2), Vector3(0.34, 0.86, 0.12 - _gait.swing * 0.25), 0.4, delta, 8.0)
		arms[0].pole = Vector3(0.7, 0.0, -1.0)
	var hand := figure.transform * figure.at("middle1_r")
	_club.transform = Transform3D(figure.basis.orthonormalized() * tilt, hand.origin) if not toss or state == "wind" else Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * 0.001), hand.origin)
	aim(delta, 1.0, 4.0, -0.6, 0.95, Vector2(0, 0.3), 0.4 * sin(time * 4.0) * _slump)
	figure.express("angry", 0.2 if friend else 1.3)
	figure.express("smile", 0.8 if friend else 0.0)
	figure.express("jaw", 1.6 if state in ["wind", "strike"] else (0.8 if state == "stun" else 0.1))

func dying(amount: float) -> void:
	super(amount)
	_club.scale = Vector3.ONE * maxf(0.001, 1.0 - amount * 1.6)
