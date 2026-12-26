class_name VisitorArm
extends Node3D
## One skinned arm solved with two-bone IK. Origin is the shoulder.

const UPPER := 0.255
const FORE := 0.240
const FINGERS := ["thumb", "index", "middle", "ring", "pinky"]

var skeleton: Skeleton3D
var target := Transform3D.IDENTITY   ## Wrist in the parent's space, +Z along the fingers, +Y back of the hand.
var wrist := Transform3D.IDENTITY    ## Smoothed wrist actually posed.
var pole := Vector3(0.6, -1.0, -0.2)
var speed := 7.0
var curl := 0.18
var spread := 0.0
var _curl := 0.18
var _bones := {}
var _phase := randf() * TAU

func setup(kind: String, left: bool, skin: Material, cloth: Material) -> void:
	var model: Node = load("res://assets/models/arm_%s_%s.glb" % [kind, "l" if left else "r"]).instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for mesh: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		mesh.material_override = skin if mesh.name.begins_with("skin") else cloth
		mesh.extra_cull_margin = 0.6
	for i in skeleton.get_bone_count():
		_bones[skeleton.get_bone_name(i)] = i

func snap() -> void:
	wrist = target
	_curl = curl

func pose(delta: float, time: float) -> void:
	var k := 1.0 - exp(-speed * delta)
	wrist = wrist.interpolate_with(target, k)
	_curl = lerpf(_curl, curl, k)
	_solve(global_transform.affine_inverse() * (get_parent() as Node3D).global_transform * wrist)
	for f in 5:
		var idle := 0.035 * sin(time * 0.9 + f * 0.8 + _phase)
		var c := (_curl + idle) * (0.55 if f == 0 else 1.0)
		var fan := spread * (f - 2.4) * 0.09
		skeleton.set_bone_pose_rotation(_bones[FINGERS[f] + "1"], Quaternion(Vector3.UP, fan) * Quaternion(Vector3.RIGHT, c * 0.8))
		skeleton.set_bone_pose_rotation(_bones[FINGERS[f] + "2"], Quaternion(Vector3.RIGHT, c * 1.35))

func _solve(hand: Transform3D) -> void:
	var to := hand.origin
	var reach := clampf(to.length(), 0.08, (UPPER + FORE) * 0.998)
	var dir := to.normalized()
	var a := acos(clampf((UPPER * UPPER + reach * reach - FORE * FORE) / (2.0 * UPPER * reach), -1.0, 1.0))
	var side := (pole - dir * pole.dot(dir)).normalized()
	var elbow := (dir * cos(a) + side * sin(a)) * UPPER
	var end := dir * reach
	var up := hand.basis.orthonormalized().y
	skeleton.set_bone_global_pose(_bones.upper, Transform3D(_aim(elbow, Vector3.UP.lerp(up, 0.3)), Vector3.ZERO))
	skeleton.set_bone_global_pose(_bones.fore, Transform3D(_aim(end - elbow, up), elbow))
	skeleton.set_bone_global_pose(_bones.hand, Transform3D(hand.basis.orthonormalized(), end))

static func _aim(z: Vector3, up: Vector3) -> Basis:
	z = z.normalized()
	var x := up.cross(z)
	if x.length_squared() < 0.0001:
		x = Vector3.RIGHT
	x = x.normalized()
	return Basis(x, z.cross(x), z)

func palm_position() -> Vector3:
	return (get_parent() as Node3D).global_transform * (wrist * Vector3(0, 0, 0.07))
