class_name SpineMesh
extends MeshInstance3D
## A long thing bent along a line of points each frame. The bending is done by shaders/serpent.gdshader.

const MOST := 24
var look := ShaderMaterial.new()
var _knots := PackedVector4Array()
var _sides := PackedVector3Array()

func _init(shape: ArrayMesh, reach := 12.0) -> void:
	mesh = shape
	look.shader = preload("res://shaders/serpent.gdshader")
	look.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	material_override = look
	top_level = true
	custom_aabb = AABB(Vector3.ONE * -reach, Vector3.ONE * reach * 2.0)
	_knots.resize(MOST)
	_sides.resize(MOST)

## `points` run from the head to the tail, `right` is the side of the first one.
func bend(points: PackedVector3Array, radii: PackedFloat32Array, right: Vector3) -> void:
	var n := points.size()
	global_position = Vector3.ZERO
	custom_aabb.position = points[n / 2] - custom_aabb.size * 0.5
	var side := right
	for i in MOST:
		var k := mini(i, n - 1)
		var along := (points[mini(k + 1, n - 1)] - points[maxi(k - 1, 0)]).normalized()
		if along == Vector3.ZERO:
			along = Vector3.DOWN
		# Where it lies flat its back is up; where it rears, it keeps the side it had.
		var flat := along.cross(Vector3.UP)
		side = side.lerp(flat.normalized(), 0.6 * flat.length()) if flat.length() > 0.05 else side
		side = (side - along * side.dot(along)).normalized()
		_knots[i] = Vector4(points[k].x, points[k].y, points[k].z, radii[k])
		_sides[i] = side
	look.set_shader_parameter("links", n)
	look.set_shader_parameter("spine", _knots)
	look.set_shader_parameter("side", _sides)

# --- shapes

static func tool() -> SurfaceTool:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	return st

static func corner(st: SurfaceTool, at: Vector3, normal: Vector3, uv: Vector2, kind: Color) -> void:
	st.set_color(kind)
	st.set_normal(normal)
	st.set_uv(uv)
	st.add_vertex(at)

const SKIN := Color(0, 0, 0, 0)
const FIN := Color(1, 0, 0, 0)
const MOUTH := Color(0, 1, 0, 0)
const BONE := Color(0, 0, 1, 0)

static func pipe(st: SurfaceTool, rings: int, round_: int) -> void:
	for i in rings:
		for j in round_:
			for c: Array in [[0, 0], [0, 1], [1, 1], [0, 0], [1, 1], [1, 0]]:
				var a: float = TAU * (j + c[1]) / round_
				var n := Vector3(cos(a), sin(a), 0)
				corner(st, n, n, Vector2(float(j + c[1]) / round_, float(i + c[0]) / rings), SKIN)

## Skin between rays, from `root` outward; `tips` are its far ends.
static func fan(st: SurfaceTool, root: Array[Vector3], tips: Array[Vector3], along: float, kind := FIN) -> void:
	for i in root.size() - 1:
		var u := float(i) / (root.size() - 1)
		var w := float(i + 1) / (root.size() - 1)
		var n := (tips[i] - root[i]).cross(root[i + 1] - root[i]).normalized()
		for c: Array in [[root[i], u], [tips[i], u], [tips[i + 1], w], [root[i], u], [tips[i + 1], w], [root[i + 1], w]]:
			corner(st, c[0], n, Vector2(c[1] * 0.35, along), Color(kind, 1.0 if c[0] in tips else 0.0))

static func spike(st: SurfaceTool, at: Vector3, tip: Vector3, wide: float, kind := BONE) -> void:
	var up := (tip - at).normalized()
	var x := up.cross(Vector3(0.3, 0.2, 0.9)).normalized()
	var z := x.cross(up)
	for i in 5:
		var a := TAU * i / 5.0
		var b := TAU * (i + 1) / 5.0
		var p := x * cos(a) + z * sin(a)
		var q := x * cos(b) + z * sin(b)
		corner(st, at + p * wide, p, Vector2(0.1, 0), kind)
		corner(st, tip, up, Vector2(0.1, 0), kind)
		corner(st, at + q * wide, q, Vector2(0.1, 0), kind)

## Rounded slices joined front to back: [z, half width, top, bottom]. `mouth` is the side the inside of the mouth is on.
static func loft(st: SurfaceTool, slices: Array, mouth: float, round_ := 16) -> void:
	var ring := func(s: Array, j: int) -> Vector3:
		var a := TAU * j / round_
		var c := cos(a)
		var d := sin(a)
		return Vector3(signf(c) * pow(absf(c), 0.8) * s[1], (s[2] + s[3]) * 0.5 + signf(d) * pow(absf(d), 0.8) * (s[2] - s[3]) * 0.5, s[0])
	for i in slices.size() - 1:
		for j in round_:
			var p: Array = []
			for c: Array in [[0, 0], [0, 1], [1, 1], [1, 0]]:
				var a: float = TAU * (j + c[1]) / round_
				var s: Array = slices[i + c[0]]
				p.append([ring.call(s, j + c[1]), Vector3(cos(a) / maxf(s[1], 0.02), sin(a) / maxf((s[2] - s[3]) * 0.5, 0.02), 0).normalized(), Vector2(float(j + c[1]) / round_, s[0] * 0.12)])
			var middle := sin(TAU * (j + 0.5) / round_)
			for k: int in [0, 2, 1, 0, 3, 2]:
				corner(st, p[k][0], p[k][1], p[k][2], MOUTH if middle * mouth > 0.35 and i > 0 else SKIN)
	for e: Array in [[slices[0], -1.0], [slices[-1], 1.0]]:
		for j in round_:
			var mid := Vector3(0, (e[0][2] + e[0][3]) * 0.5, e[0][0])
			for v: Vector3 in [mid, ring.call(e[0], j), ring.call(e[0], j + 1)]:
				corner(st, v, Vector3(0, 0, e[1]), Vector2(0.2, 0.1), SKIN)
