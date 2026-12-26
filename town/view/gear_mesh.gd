class_name GearMesh
extends RefCounted
## Tools for the barangay, built once and shared. Goods come from ItemMesh.

static var _cache := {}

static func create(id: String) -> Node3D:
	if not Gear.TOOLS.has(id) and id != "bayong":
		return ItemMesh.create(id)
	if not _cache.has(id):
		var parts: Array = []
		var b := MeshBatch.new()
		match id:
			"piyus":
				b.tube("cement", Vector3(0, 0.055, 0), 0.026, 0.085, Color("e6dccb"), Basis.IDENTITY, 16)
				for y: float in [0.008, 0.102]:
					b.tube("metal", Vector3(0, y, 0), 0.029, 0.022, Color("c08a4a"), Basis.IDENTITY, 16)
				b.box("matte", Vector3(0, 0.055, 0.0262), Vector3(0.022, 0.035, 0.001), Color("a3241b"))
			"tabla":
				b.box("wood", Vector3(0, 0.11, 0), Vector3(0.46, 0.115, 0.024), Color("b48a5d"))
				for x: float in [-0.19, 0.19]:
					b.tube("metal", Vector3(x, 0.11, 0.013), 0.005, 0.006, Color("8d8d88"), Basis(Vector3.RIGHT, PI * 0.5), 8)
			"tabako":
				for i in 5:
					b.tube("matte", Vector3(-0.036 + i * 0.018, 0.075, 0.004 * (i % 2)), 0.0085, 0.15, Color("5b3a22").lightened(0.05 * (i % 3)), Basis(Vector3.BACK, 0.03 * (i - 2)), 9)
				b.box("matte", Vector3(0, 0.068, 0.002), Vector3(0.094, 0.018, 0.026), Color("b2281f"), Basis.IDENTITY, 0.004)
			"pagi":
				var last := Vector3(0, 0.02, 0)
				b.rod("wood", Vector3(0, -0.09, 0.01), last, 0.017, Color("3a261a"), 10)
				for i in 14:
					var t := (i + 1) / 14.0
					var next := Vector3(sin(t * 2.0) * 0.07, 0.02 + t * 0.56, -t * t * 0.18)
					b.rod("matte", last, next, lerpf(0.013, 0.002, t), Color("2b2622"), 7)
					if i < 11:
						for s: float in [-1.0, 1.0]:
							b.box("matte", next + Vector3(s * lerpf(0.014, 0.004, t), 0, 0), Vector3(0.012, 0.004, 0.004), Color("bdb39c"), Basis(Vector3.BACK, s * 0.6), 0.0)
					last = next
			"bayong":
				b.box("matte", Vector3(0, 0.13, 0), Vector3(0.34, 0.26, 0.17), Color("b0925c"), Basis.IDENTITY, 0.02)
				for i in 5:
					b.box("matte", Vector3(0, 0.03 + i * 0.05, 0), Vector3(0.346, 0.018, 0.176), [Color("8c3b2a"), Color("3f6b4a")][i % 2], Basis.IDENTITY, 0.004)
				for z: float in [-0.05, 0.05]:
					for i in 6:
						var a0 := PI * i / 6.0
						var a1 := PI * (i + 1) / 6.0
						b.rod("matte", Vector3(cos(a0) * 0.1, 0.25 + sin(a0) * 0.12, z), Vector3(cos(a1) * 0.1, 0.25 + sin(a1) * 0.12, z), 0.007, Color("8a6f42"), 6)
		b.commit_to(parts)
		_cache[id] = parts
	var root := Node3D.new()
	for part: Array in _cache[id]:
		var node := MeshInstance3D.new()
		node.mesh = part[0]
		node.material_override = part[1]
		root.add_child(node)
	return root

static func release() -> void:
	_cache.clear()
