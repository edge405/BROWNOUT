class_name ItemMesh
extends RefCounted
## Builds the packaged goods. Labels face +Z.

static var _cache := {}

static func create(id: String) -> Node3D:
	var root := Node3D.new()
	if not _cache.has(id):
		_cache[id] = _build(id)
	for part: Array in _cache[id]:
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.material_override = part[1]
		root.add_child(node)
	return root

static func height(id: String) -> float:
	return {box = 0.15, can = 0.145, bag = 0.17, bottle = 0.27, small = 0.095}[Items.ALL[id].shape]

static func release() -> void:
	_cache.clear()

static func _build(id: String) -> Array:
	var base := SurfaceTool.new()
	var face := SurfaceTool.new()
	var parts := []
	var ground := (Materials.label(id).albedo_texture as Texture2D).get_image()
	if ground.is_compressed():
		ground.decompress()
	var color := ground.get_pixel(ground.get_width() / 2, 6)
	var batch := MeshBatch.new()
	var mat := "matte"
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	match Items.ALL[id].shape:
		"box":
			batch.box("matte", Vector3(0, 0.075, 0), Vector3(0.19, 0.15, 0.07), color, Basis.IDENTITY, 0.003)
			_flat(face, Rect2(-0.093, 0.002, 0.186, 0.146), 0.0355)
		"small":
			batch.box("matte", Vector3(0, 0.0475, 0), Vector3(0.125, 0.095, 0.05), color, Basis.IDENTITY, 0.004)
			_flat(face, Rect2(-0.061, 0.002, 0.122, 0.091), 0.0255)
		"can":
			mat = "metal"
			batch.lathe("metal", Vector3.ZERO, [[0.0, 0.0], [0.051, 0.0], [0.053, 0.004], [0.051, 0.010], [0.051, 0.135], [0.053, 0.141], [0.050, 0.145], [0.047, 0.140], [0.0, 0.140]], Color("b9bcb8"), 20)
			_round(face, 0.0517, 0.012, 0.133)
		"bottle":
			mat = "glass"
			batch.lathe("glass", Vector3.ZERO, [[0.0, 0.0], [0.040, 0.0], [0.043, 0.008], [0.043, 0.150], [0.036, 0.180], [0.016, 0.212], [0.015, 0.245]], Color("2a1610") if id == "toyo" else Color("8fa08a"), 18)
			batch.lathe("glass", Vector3.ZERO, [[0.018, 0.240], [0.018, 0.268], [0.0, 0.270]], Color("b3231c") if id == "toyo" else Color("2e7a3b"), 14)
			_round(face, 0.0437, 0.030, 0.128)
		"bag":
			_pillow(face, 0.17, 0.17, 0.052)
	batch.commit_to(parts, mat)
	face.generate_normals()
	face.index()
	parts.append([face.commit(), Materials.label(id)])
	return parts

static func _flat(st: SurfaceTool, r: Rect2, z: float) -> void:
	var c := [Vector3(r.position.x, r.position.y, z), Vector3(r.end.x, r.position.y, z), Vector3(r.end.x, r.end.y, z), Vector3(r.position.x, r.end.y, z)]
	var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i: int in [0, 2, 1, 0, 3, 2]:
		st.set_uv(uv[i])
		st.add_vertex(c[i])

static func _round(st: SurfaceTool, r: float, y0: float, y1: float) -> void:
	# The label wraps twice so the word is readable from any side.
	st.set_smooth_group(0)
	for s in 24:
		var a := TAU * s / 24.0
		var b := TAU * (s + 1) / 24.0
		var q := [Vector3(sin(a) * r, y0, cos(a) * r), Vector3(sin(b) * r, y0, cos(b) * r), Vector3(sin(b) * r, y1, cos(b) * r), Vector3(sin(a) * r, y1, cos(a) * r)]
		var u0 := s / 12.0 + 0.5
		var u1 := (s + 1) / 12.0 + 0.5
		var uv := [Vector2(u0, 1), Vector2(u1, 1), Vector2(u1, 0), Vector2(u0, 0)]
		for i: int in [0, 2, 1, 0, 3, 2]:
			st.set_uv(uv[i])
			st.add_vertex(q[i])

static func _pillow(st: SurfaceTool, w: float, h: float, depth: float) -> void:
	const N := 10
	st.set_smooth_group(0)
	for side: float in [1.0, -1.0]:
		var p := func(i: int, j: int) -> Vector3:
			var u := float(i) / N
			var v := float(j) / N
			var bulge := pow(sin(u * PI), 0.45) * pow(sin(v * PI), 0.38)
			var crimp := 0.004 * sin(u * 44.0) * (1.0 - sin(v * PI))
			return Vector3((u - 0.5) * w * (1.0 - 0.06 * sin(v * PI)), v * h, side * (bulge * depth * 0.5 + 0.001) + crimp)
		for i in N:
			for j in N:
				var q := [p.call(i, j), p.call(i + 1, j), p.call(i + 1, j + 1), p.call(i, j + 1)]
				var uv := []
				for k: Array in [[0, 0], [1, 0], [1, 1], [0, 1]]:
					var uu: float = float(i + k[0]) / N
					uv.append(Vector2(uu if side > 0.0 else 1.0 - uu, 1.0 - float(j + k[1]) / N))
				for m: int in ([0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]):
					st.set_uv(uv[m])
					st.add_vertex(q[m])
