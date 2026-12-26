class_name WatchMate
extends MateBody
## The other watchman as you see them: the same strokes the owner sees in front of the camera, played by a whole body.

const EYE := 1.50                 ## Where the camera's keys hang from, in the figure's own space.
const SHOWN := ["wind", "charge", "strike", "rest", "guard"]

var _weapons := {}
var _grip := Transform3D.IDENTITY
var _from := Transform3D.IDENTITY
var _act := ""
var _move := ""

func arm(f: Fighter, delta: float) -> void:
	for id: String in _weapons:
		_weapons[id].visible = id == f.weapon
	if not _weapons.has(f.weapon):
		var w := WeaponMesh.build(f.weapon)
		if f.weapon == "buntot":
			_lash(w)
		_v.figure.add_child(w)
		_weapons[f.weapon] = w
	if not f.alive():
		_weapons[f.weapon].visible = false
		_v.grips = []
		return
	var keys: Dictionary = WatchHands.KEYS[f.weapon]
	if _act != f.act or _move != f.move_id:
		_act = f.act
		_move = f.move_id
		_from = _grip
	var p := clampf(f.act_t / maxf(f.act_len, 0.01), 0.0, 1.0)
	var blow: Array = keys.get(f.move_id, [])
	var rest := WatchHands.key(keys.run if f.vel.length() > 4.4 else keys.idle)
	rest.origin.y -= 0.10
	if f.act in SHOWN and f.act != "guard" and not blow.is_empty():
		match f.act:
			"wind": _grip = _from.interpolate_with(WatchHands.key(blow[0]), ease(p, 0.45))
			"charge": _grip = _grip.interpolate_with(WatchHands.key((keys.heavy as Array)[0]), 1.0 - exp(-11.0 * delta))
			"strike": _grip = _from.interpolate_with(WatchHands.key(blow[1]), p * 2.0) if p < 0.5 else WatchHands.key(blow[1]).interpolate_with(WatchHands.key(blow[2]), p * 2.0 - 1.0)
			"rest": _grip = _grip.interpolate_with(rest if p > 0.4 else WatchHands.key(blow[2]), 1.0 - exp(-10.0 * delta))
	else:
		_grip = _grip.interpolate_with(WatchHands.key(keys.guard) if f.act == "guard" else rest, 1.0 - exp(-14.0 * delta))
	# The camera looks along -Z and the figure along +Z.
	var g := Transform3D(Basis(Vector3.UP, PI), Vector3(0, EYE, 0)) * _grip
	g.origin.z += 0.05
	if f.weapon == "sumpak":
		g.origin.x = -0.05          # nearer the middle, where both hands reach it
	_weapons[f.weapon].transform = g
	var right := _fist(g.origin, g.basis.y, -g.basis.z, 1.0)
	var left: Transform3D
	var both: float = {"sibat": 0.42, "sumpak": 0.20}.get(f.weapon, 0.0)
	if f.weapon == "tirador":
		# The fork is in the left hand; the right draws the pouch back.
		left = right
		var back := 0.10 + 0.30 * (p if f.act == "draw" else 0.0)
		right = _fist(g.origin + Vector3(-0.05, 0.10, -back), Vector3.UP, Vector3(0, 0, 1), 1.0)
	elif both > 0.0:
		left = _fist(g.origin + g.basis.y * both, g.basis.y, -g.basis.z, -1.0)
	else:
		# The free hand hangs, a little out for balance.
		var down := Vector3(0.18, -1.0, 0.32).normalized()
		var back := (Vector3.RIGHT - down * down.x).normalized()
		left = Transform3D(Basis(back.cross(down), back, down), Vector3(0.30, 0.90, 0.10))
	_v.grips = [[left, 0.92 if both > 0.0 or f.weapon == "tirador" else 0.35], [right, 0.92]]

## A stingray's tail, hanging in a curve from the handle.
static func _lash(w: Node3D) -> void:
	var b := MeshBatch.new()
	var was := Vector3(0, 0.11, 0)
	for i in 10:
		var turn := 0.30 + i * 0.27
		var next := was + Vector3(0, cos(turn), -sin(turn)) * 0.125
		b.rod("matte", was, next, lerpf(0.012, 0.004, i / 9.0), Color("2b2622"), 6)
		was = next
	b.commit(w, false)

## Wrist for a fist round a shaft that runs out past the thumb along `tip`, knuckles towards `out`.
static func _fist(at: Vector3, tip: Vector3, out: Vector3, side: float) -> Transform3D:
	out = (out - tip * out.dot(tip)).normalized()
	var back := out.cross(tip) * side
	return Transform3D(Basis(back.cross(out), back, out), at - out * 0.072 + back * 0.030 - tip * 0.012)
