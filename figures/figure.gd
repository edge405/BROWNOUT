class_name Figure
extends Node3D
## A skinned body from assets/figures: skeleton, expressions and surfaces. Poses are set by whoever owns it.

const NOISE := preload("res://assets/textures/noise.png")
const DROPS := preload("res://assets/textures/drops.png")

var skeleton: Skeleton3D
var face: MeshInstance3D
var meshes := {}                       ## Part name to its MeshInstance3D.
var looks := {}                        ## Part name to its ShaderMaterial.
var arms: Array[LimbSolver] = []       ## Left, then right.
var legs: Array[LimbSolver] = []
var fades := false                     ## Set before setup() for things that come and go: adds seen, cold and hem.
var _bone := {}
var _keys := {}

## `id` names the model and `skin` its painted texture.
func setup(id: String, skin := "", tone := Color.WHITE, female := false) -> void:
	var model: Node = Materials.figure(id).instantiate()
	add_child(model)
	skeleton = model.find_children("*", "Skeleton3D", true, false)[0]
	for i in skeleton.get_bone_count():
		_bone[skeleton.get_bone_name(i)] = i
	for m: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
		var part := String(m.name)
		meshes[part] = m
		looks[part] = _look(part, skin if skin else id, tone, female)
		m.material_override = looks[part]
		m.extra_cull_margin = 0.8
	for part: String in ["gore", "hoof"]:                    # wet, and coloured where they were made
		if looks.has(part):
			looks[part].set_shader_parameter("tint", Color.WHITE)
			looks[part].set_shader_parameter("rubber", 1.0)
			looks[part].set_shader_parameter("wet", 1.0 if part == "gore" else 0.3)
			looks[part].set_shader_parameter("dirt", 0.0)
	face = meshes.get("face")
	if face:
		for i in face.mesh.get_blend_shape_count():
			_keys[String(face.mesh.get_blend_shape_name(i))] = i
	for s: String in ["_l", "_r"]:
		if _bone.has("upper" + s):
			arms.append(LimbSolver.new(skeleton, "upper", "fore", "hand", s))
		if _bone.has("thigh" + s):
			legs.append(LimbSolver.new(skeleton, "thigh", "shin", "foot", s, true))

func _look(part: String, skin: String, tone: Color, female: bool) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	match part.rstrip("0123456789"):
		"face", "skin":
			if looks.has("face") or looks.has("skin"):
				return looks.get("face", looks.get("skin"))
			m.shader = preload("res://shaders/figure_skin_fade.gdshader") if fades else preload("res://shaders/figure_skin.gdshader")
			m.set_shader_parameter("paint", Materials.skin(skin))
			m.set_shader_parameter("form", load("res://assets/textures/skin_%s_n.png" % ("f" if female else "m")))
			m.set_shader_parameter("lines", preload("res://assets/textures/skin_lines.png"))
			m.set_shader_parameter("tone", tone)
		"eyes":
			m.shader = preload("res://shaders/figure_eye_fade.gdshader") if fades else preload("res://shaders/figure_eye.gdshader")
		"hair":
			m.shader = preload("res://shaders/figure_hair_fade.gdshader") if fades else preload("res://shaders/figure_hair.gdshader")
			m.set_shader_parameter("strands", preload("res://assets/textures/hair.png"))
		"wing":
			m.shader = preload("res://shaders/wing.gdshader")
		_:
			m.shader = preload("res://shaders/figure_cloth_fade.gdshader") if fades else preload("res://shaders/figure_cloth.gdshader")
	m.set_shader_parameter("noise_tex", NOISE)
	m.set_shader_parameter("drops_tex", DROPS)
	return m

func tell(parameter: String, value: Variant) -> void:
	## Sets one parameter on every surface that has it.
	for m: ShaderMaterial in looks.values():
		m.set_shader_parameter(parameter, value)

func bone(part: String) -> int:
	return _bone.get(part, -1)

func turn(part: String, q: Quaternion) -> void:
	skeleton.set_bone_pose_rotation(_bone[part], q)

func shift(part: String, by: Vector3) -> void:
	var i: int = _bone[part]
	skeleton.set_bone_pose_position(i, skeleton.get_bone_rest(i).origin + by)

func at(part: String) -> Transform3D:
	## Where a bone is now, in this figure's space.
	return skeleton.get_bone_global_pose(_bone[part])

func express(key: String, amount: float) -> void:
	if _keys.has(key):
		face.set_blend_shape_value(_keys[key], amount)

## Aims the eyes, in radians right and up of straight ahead.
func gaze(yaw: float, pitch: float) -> void:
	var q := Quaternion(Vector3.UP, clampf(yaw, -0.5, 0.5)) * Quaternion(Vector3.RIGHT, clampf(pitch, -0.35, 0.35))
	for s: String in ["eye_l", "eye_r"]:
		skeleton.set_bone_pose_rotation(_bone[s], q)
