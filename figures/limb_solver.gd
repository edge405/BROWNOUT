class_name LimbSolver
extends RefCounted
## Two-bone reach for an arm or a leg on a figure's skeleton. Bones rest unrotated, so a bone's rotation is simply
## how far it has turned from the modelled pose.

const FINGERS := ["thumb", "index", "middle", "ring", "pinky"]

var skeleton: Skeleton3D
var a: int
var b: int
var end: int
var long_a: float
var long_b: float
var elbow := Vector3.ZERO              ## Last solved middle joint, in skeleton space.
var _rest_a: Basis
var _rest_b: Basis
var _rest_end: Basis
var _axis_b: Vector3
var _fingers: Array = []               ## [bone, curl axis, fan axis, share] per finger joint.

func _init(skel: Skeleton3D, upper: String, lower: String, tip: String, side: String, leg := false) -> void:
	skeleton = skel
	a = skel.find_bone(upper + side)
	b = skel.find_bone(lower + side)
	end = skel.find_bone(tip + side)
	var pa := rest(a)
	var pb := rest(b)
	var pe := rest(end)
	long_a = pa.distance_to(pb)
	long_b = pb.distance_to(pe)
	var bends := Vector3.FORWARD if leg else Vector3.BACK
	var hinge := (pb - pa).normalized().cross(bends)
	_rest_a = frame(pb - pa, hinge)
	_rest_b = frame(pe - pb, hinge)
	_axis_b = (pe - pb).normalized()
	if leg:
		_rest_end = Basis.IDENTITY
		return
	var along := (rest(skel.find_bone("middle1" + side)) - pe).normalized()
	var across := rest(skel.find_bone("index1" + side)) - rest(skel.find_bone("pinky1" + side))
	var back := along.cross(across).normalized() * (-1.0 if side == "_l" else 1.0)
	_rest_end = Basis(back.cross(along).normalized(), back, along).orthonormalized()
	for f in FINGERS:
		for i in 3:
			var bone := skel.find_bone(f + str(i + 1) + side)
			var next := skel.find_bone((f + str(i + 2) if i < 2 else f + "_tip") + side)
			var d := (rest(next) - rest(bone)).normalized()
			var share: float = [0.75, 1.0, 0.7][i] if f != "thumb" else [0.25, 0.45, 0.5][i]
			_fingers.append([bone, d.cross(-back).normalized(), back, share])

func rest(bone: int) -> Vector3:
	return skeleton.get_bone_global_rest(bone).origin

static func frame(z: Vector3, x: Vector3) -> Basis:
	z = z.normalized()
	x = (x - z * x.dot(z)).normalized()
	return Basis(x, z.cross(x), z)

## `target` and `pole` are in skeleton space. A hand's +Z runs along the fingers and +Y out of its back.
func solve(target: Transform3D, pole: Vector3, twist := 0.55) -> void:
	var parent := skeleton.get_bone_global_pose(skeleton.get_bone_parent(a)) if skeleton.get_bone_parent(a) >= 0 else Transform3D.IDENTITY
	var root := parent * skeleton.get_bone_rest(a).origin
	var to := target.origin - root
	var reach := clampf(to.length(), absf(long_a - long_b) + 0.02, (long_a + long_b) * 0.998)
	var dir := to.normalized()
	var angle := acos(clampf((long_a * long_a + reach * reach - long_b * long_b) / (2.0 * long_a * reach), -1.0, 1.0))
	var side := pole - dir * pole.dot(dir)
	side = side.normalized() if side.length_squared() > 0.00001 else dir.cross(Vector3.RIGHT).normalized()
	elbow = root + (dir * cos(angle) + side * sin(angle)) * long_a
	var stop := root + dir * reach
	# The limb bends away from its pole.
	var hinge := dir.cross(-side).normalized()
	var upper := frame(elbow - root, hinge) * _rest_a.transposed()
	var lower := frame(stop - elbow, hinge) * _rest_b.transposed()
	var hand := target.basis.orthonormalized() * _rest_end.transposed()
	var turn := (lower.transposed() * hand).get_rotation_quaternion()
	var roll := 2.0 * atan2(Vector3(turn.x, turn.y, turn.z).dot(_axis_b), turn.w)
	lower = lower * Basis(_axis_b, wrapf(roll, -PI, PI) * twist)
	_turn(a, parent.basis, upper)
	_turn(b, upper, lower)
	_turn(end, lower, hand)

func _turn(bone: int, from: Basis, to: Basis) -> void:
	skeleton.set_bone_pose_rotation(bone, (from.orthonormalized().transposed() * to).get_rotation_quaternion())

func curl(amount: float, spread: float, time: float, phase: float) -> void:
	for i in _fingers.size():
		var f: Array = _fingers[i]
		var finger := i / 3
		var c: float = (amount + 0.035 * sin(time * 0.9 + finger * 0.8 + phase)) * f[3] * 1.5
		var q := Quaternion(f[1], c)
		if i % 3 == 0 and finger > 0:
			q = Quaternion(f[2], spread * (finger - 2.4) * 0.09) * q
		skeleton.set_bone_pose_rotation(f[0], q)
