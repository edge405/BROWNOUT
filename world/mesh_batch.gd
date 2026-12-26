class_name MeshBatch
extends RefCounted
## Collects bevelled boxes and turned shapes, then commits one mesh per material.

const TILE := 1.4   ## Metres covered by one texture repeat.

var _tools := {}

func _tool(material: String) -> SurfaceTool:
	if not _tools.has(material):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		_tools[material] = st
	return _tools[material]

func box(material: String, at: Vector3, size: Vector3, color := Color.WHITE, turn := Basis.IDENTITY, bevel := 0.006) -> void:
	var st := _tool(material)
	var h := size * 0.5
	var b := minf(bevel, minf(h.x, minf(h.y, h.z)) * 0.5)
	var long := size.max_axis_index()
	var shift := Vector2(at.x * 0.37 + at.y * 0.71, at.z * 0.53 + at.y * 0.29)
	st.set_color(color)
	var p := func(n: Vector3, s: Vector3, axis: int) -> Vector3:
		# Corner `s` pulled to face `axis`.
		var v := Vector3(s.x * (h.x - b), s.y * (h.y - b), s.z * (h.z - b))
		v[axis] = s[axis] * h[axis]
		return v
	for axis in 3:
		var u := (axis + 1) % 3
		var w := (axis + 2) % 3
		for sgn: float in [-1.0, 1.0]:
			var n := Vector3.ZERO
			n[axis] = sgn
			var c: Array[Vector3] = []
			for k: Array in [[-1, -1], [1, -1], [1, 1], [-1, 1]]:
				var s := Vector3.ZERO
				s[axis] = sgn
				s[u] = k[0]
				s[w] = k[1]
				c.append(p.call(n, s, axis))
			_quad(st, c, n, turn, at, u if u == long else (w if w == long else u), axis, shift, sgn > 0.0)
	if b > 0.0:
		for axis in 3:   # twelve edges
			var u := (axis + 1) % 3
			var w := (axis + 2) % 3
			for su: float in [-1.0, 1.0]:
				for sw: float in [-1.0, 1.0]:
					var a := Vector3.ZERO
					a[axis] = -1.0
					a[u] = su
					a[w] = sw
					var e := a
					e[axis] = 1.0
					var n := Vector3.ZERO
					n[u] = su
					n[w] = sw
					_quad(st, [p.call(n, a, u), p.call(n, e, u), p.call(n, e, w), p.call(n, a, w)], n.normalized(), turn, at, axis, u, shift, su * sw < 0.0)

func _quad(st: SurfaceTool, c: Array, n: Vector3, turn: Basis, at: Vector3, along: int, face: int, shift: Vector2, flip: bool) -> void:
	var across := 3 - along - face if along != face else (face + 1) % 3
	var wn := turn * n
	for i: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
		var v: Vector3 = c[i]
		st.set_normal(wn)
		st.set_uv(Vector2(v[along], v[across]) / TILE + shift)
		st.add_vertex(at + turn * v)

## Surface of revolution around +Y. `profile` is [radius, height] pairs from bottom to top.
func lathe(material: String, at: Vector3, profile: Array, color := Color.WHITE, segments := 14, turn := Basis.IDENTITY) -> void:
	var st := _tool(material)
	st.set_color(color)
	for i in profile.size() - 1:
		var a: Array = profile[i]
		var b: Array = profile[i + 1]
		var slope := Vector2(b[1] - a[1], a[0] - b[0]).normalized()
		for s in segments:
			var t0 := TAU * s / segments
			var t1 := TAU * (s + 1) / segments
			var q: Array[Vector3] = [Vector3(cos(t0) * a[0], a[1], sin(t0) * a[0]), Vector3(cos(t1) * a[0], a[1], sin(t1) * a[0]), Vector3(cos(t1) * b[0], b[1], sin(t1) * b[0]), Vector3(cos(t0) * b[0], b[1], sin(t0) * b[0])]
			for k: int in [0, 1, 2, 0, 2, 3]:
				var ang := t0 if k in [0, 3] else t1
				st.set_normal(turn * Vector3(cos(ang) * slope.x, slope.y, sin(ang) * slope.x))
				st.set_uv(Vector2(ang / TAU * 2.0, q[k].y / TILE))
				st.add_vertex(at + turn * q[k])

func tube(material: String, at: Vector3, radius: float, height: float, color := Color.WHITE, turn := Basis.IDENTITY, segments := 12) -> void:
	var h := height * 0.5
	lathe(material, at, [[0.0, -h], [radius, -h], [radius, h], [0.0, h]], color, segments, turn)

func rod(material: String, a: Vector3, b: Vector3, radius: float, color := Color.WHITE, segments := 8) -> void:
	var y := (b - a).normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	tube(material, (a + b) * 0.5, radius, a.distance_to(b), color, Basis(x, y, x.cross(y)), segments)

## A leaf or strap: `points` along its length, `widths` at each, bending around `side`. Seen from both faces.
func ribbon(material: String, points: Array[Vector3], widths: Array[float], side: Vector3, color := Color.WHITE, fold := 0.0) -> void:
	var st := _tool(material)
	st.set_color(color)
	for i in points.size() - 1:
		var up := side.cross(points[i + 1] - points[i]).normalized()
		if up.y < 0.0:
			up = -up
		for half: float in [-1.0, 1.0]:
			var a := points[i]
			var b := points[i + 1]
			var c := b + side * half * widths[i + 1] + up * widths[i + 1] * fold
			var d := a + side * half * widths[i] + up * widths[i] * fold
			var n := (up - side * half * fold).normalized()
			for face: Array in [[a, b, c, a, c, d, 1.0], [a, c, b, a, d, c, -1.0]]:
				for k in 6:
					st.set_normal(n * face[6])
					st.set_uv(Vector2(float(i) / points.size(), 0.5 + half * 0.4 * float(k % 3)))
					st.add_vertex(face[k])

## A curved sheet. `rows` run top to bottom, each point left to right as seen from its front.
func patch(material: String, rows: Array[PackedVector3Array], uv: Rect2, color := Color.WHITE) -> void:
	var st := _tool(material)
	st.set_color(color)
	var h := rows.size()
	var w := rows[0].size()
	for j in h - 1:
		for i in w - 1:
			for k: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var x := i + k.x
				var y := j + k.y
				var right := rows[y][mini(x + 1, w - 1)] - rows[y][maxi(x - 1, 0)]
				var up := rows[maxi(y - 1, 0)][x] - rows[mini(y + 1, h - 1)][x]
				st.set_normal(right.cross(up).normalized())
				st.set_uv(uv.position + uv.size * Vector2(float(x) / (w - 1), float(y) / (h - 1)))
				st.add_vertex(rows[y][x])

## A flat sheet with two faces, corners clockwise from its top left. The texture's U runs along the top edge at real scale.
func plate(material: String, a: Vector3, b_: Vector3, c: Vector3, d: Vector3, color := Color.WHITE, shift := Vector2.ZERO) -> void:
	var size := Vector2(maxf(a.distance_to(b_), d.distance_to(c)), a.distance_to(d)) / TILE
	patch(material, [PackedVector3Array([a, b_]), PackedVector3Array([d, c])], Rect2(shift, size), color)
	var back := (b_ - a).cross(a - d).normalized() * -0.006
	patch(material, [PackedVector3Array([b_ + back, a + back]), PackedVector3Array([c + back, d + back])], Rect2(shift + Vector2(size.x, 0), size * Vector2(-1, 1)), color)

## Flat card carrying a whole texture once, for sprays of leaves.
func card(material: String, at: Vector3, size: float, turn: Basis, color := Color.WHITE) -> void:
	var st := _tool(material)
	st.set_color(color)
	var h := size * 0.5
	for k: int in [0, 1, 2, 0, 2, 3]:
		var uv: Vector2 = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][k]
		# A crown is lit as one mass, not sheet by sheet.
		st.set_normal((Vector3.UP + turn.y * signf(turn.y.y + 0.001) * 0.35).normalized())
		st.set_uv(uv)
		st.add_vertex(at + turn * Vector3((uv.x - 0.5) * size, h * 0.12 * (1.0 if k == 0 or k == 2 else -1.0), (uv.y - 0.5) * size))

## Triangular wall under a pitched roof, facing along Z.
func gable(material: String, at: Vector3, width: float, rise: float, thick: float, color := Color.WHITE) -> void:
	var st := _tool(material)
	st.set_color(color)
	for s: float in [-1.0, 1.0]:
		var z := Vector3(0, 0, s * thick * 0.5)
		var v: Array[Vector3] = [at + z + Vector3(-width * 0.5, 0, 0), at + z + Vector3(width * 0.5, 0, 0), at + z + Vector3(0, rise, 0)]
		for k: int in ([0, 2, 1] if s > 0.0 else [0, 1, 2]):
			st.set_normal(Vector3(0, 0, s))
			st.set_uv(Vector2(v[k].x, v[k].y) / TILE)
			st.add_vertex(v[k])

func commit(parent: Node3D, shadows := true) -> void:
	for id: String in _tools:
		var st: SurfaceTool = _tools[id]
		st.generate_tangents()
		st.index()
		var node := MeshInstance3D.new()
		node.name = "Batch_" + id
		node.mesh = st.commit()
		node.material_override = Materials.surface(id)
		if not shadows:
			node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(node)
	_tools.clear()

## For small props: append [mesh, material] pairs instead of spawning nodes.
func commit_to(parts: Array, _hint := "") -> void:
	for id: String in _tools:
		var st: SurfaceTool = _tools[id]
		st.index()
		parts.append([st.commit(), Materials.surface(id)])
	_tools.clear()

static func sheet(parent: Node3D, label: String, at: Vector3, size: Vector2, turn := Basis.IDENTITY) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = size
	node.mesh = quad
	node.material_override = Materials.label(label)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	parent.add_child(node)
	node.transform = Transform3D(turn, at)
	return node
