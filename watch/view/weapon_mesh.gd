class_name WeaponMesh
extends RefCounted
## Things held in the watch. The grip is at the origin, the blade or barrel runs along +Y and its edge faces -Z.

static func build(id: String) -> Node3D:
	var root := Node3D.new()
	var b := MeshBatch.new()
	match id:
		"itak":
			_itak(b)
		"sibat":
			b.rod("wood", Vector3(0, -0.72, 0), Vector3(0, 0.98, 0), 0.0165, Color("a98a52"), 10)
			for i in 7:
				b.tube("wood", Vector3(0, -0.60 + i * 0.24, 0), 0.0195, 0.012, Color("7d6334"), Basis.IDENTITY, 10)
			for i in 5:
				b.tube("matte", Vector3(0, 0.93 + i * 0.013, 0), 0.0215, 0.010, Color("5a2e1c"), Basis.IDENTITY, 10)
			b.plate("metal", Vector3(-0.030, 1.02, 0), Vector3(0.0, 1.30, 0), Vector3(0.0, 1.02, -0.007), Vector3(-0.012, 0.97, 0), Color("b9bcba"))
			for z: float in [-1.0, 1.0]:
				for s: float in [-1.0, 1.0]:
					b.plate("metal", Vector3(0, 0.96, z * 0.009), Vector3(s * 0.032, 1.05, 0), Vector3(0, 1.32, 0), Vector3(0, 1.05, z * 0.010), Color("c2c5c2") if s > 0 else Color("9da19e"))
		"buntot":
			b.rod("wood", Vector3(0, -0.11, 0), Vector3(0, 0.11, 0), 0.019, Color("3f2a1c"), 10)
			for i in 6:
				b.tube("matte", Vector3(0, -0.08 + i * 0.032, 0), 0.0215, 0.012, Color("8a5a2c") if i % 2 else Color("2a1c14"), Basis.IDENTITY, 10)
		"tirador":
			b.rod("wood", Vector3(0, -0.12, 0), Vector3(0, 0.035, 0), 0.0155, Color("6b4a2f"), 10)
			for s: float in [-1.0, 1.0]:
				b.rod("wood", Vector3(0, 0.03, 0), Vector3(s * 0.040, 0.075, 0), 0.0135, Color("6b4a2f"), 9)
				b.rod("wood", Vector3(s * 0.040, 0.075, 0), Vector3(s * 0.048, 0.145, 0), 0.0115, Color("73503a"), 9)
				b.tube("dark", Vector3(s * 0.047, 0.134, 0), 0.0145, 0.016, Color("20201f"), Basis.IDENTITY, 9)
			for i in 5:
				b.tube("matte", Vector3(0, -0.105 + i * 0.022, 0), 0.018, 0.012, Color("8c3325"), Basis.IDENTITY, 9)
		"sumpak":
			b.rod("metal", Vector3(0, -0.02, -0.022), Vector3(0, 0.62, -0.022), 0.0185, Color("6d6f6c"), 14)
			b.rod("dark", Vector3(0, 0.615, -0.022), Vector3(0, 0.6215, -0.022), 0.0135, Color("050505"), 12)
			b.rod("metal", Vector3(0, -0.06, -0.022), Vector3(0, 0.12, -0.022), 0.0245, Color("4d4f4d"), 14)
			b.box("wood", Vector3(0, 0.20, 0.012), Vector3(0.036, 0.30, 0.040), Color("6d4a30"))
			b.box("wood", Vector3(0, -0.10, 0.030), Vector3(0.036, 0.15, 0.062), Color("60402a"), Basis(Vector3.RIGHT, -0.5))
			for y: float in [0.09, 0.30]:
				b.box("matte", Vector3(0, y, -0.006), Vector3(0.047, 0.026, 0.064), Color("1b1c1d"))
			b.box("metal", Vector3(0, -0.075, -0.05), Vector3(0.010, 0.034, 0.018), Color("8c8e8a"), Basis(Vector3.RIGHT, 0.4))
		"asin":
			for i in 9:
				b.box("matte", Vector3(sin(i * 2.4) * 0.018, 0.012 + 0.006 * (i % 3), cos(i * 2.4) * 0.018), Vector3.ONE * 0.017, Color("f1efe8"), Basis(Vector3.UP, i))
		"bote":
			b.lathe("glass", Vector3(0, -0.08, 0), [[0.0, 0.0], [0.031, 0.004], [0.032, 0.11], [0.013, 0.155], [0.013, 0.20], [0.0, 0.20]], Color("5a3a1a"), 16)
			b.rod("matte", Vector3(0, 0.115, 0), Vector3(0.012, 0.17, 0.004), 0.010, Color("d8cfb8"), 7)
		"salabat":
			b.lathe("metal", Vector3(0, -0.06, 0), [[0.0, 0.0], [0.030, 0.003], [0.034, 0.10], [0.031, 0.10], [0.028, 0.02], [0.0, 0.02]], Color("c9ccc8"), 18)
			b.tube("matte", Vector3(0, 0.02, 0), 0.031, 0.004, Color("a8641f"), Basis.IDENTITY, 16)
		"ilaw":
			b.rod("metal", Vector3(0, -0.07, 0), Vector3(0, 0.06, 0), 0.0165, Color("2f3438"), 14)
			b.lathe("metal", Vector3(0, 0.06, 0), [[0.017, 0.0], [0.028, 0.035], [0.028, 0.058], [0.0, 0.058]], Color("393f44"), 16)
			b.tube("glow", Vector3(0, 0.1185, 0), 0.0245, 0.002, Color("fff1cf"), Basis.IDENTITY, 16)
	b.commit(root, false)
	return root

static func _itak(b: MeshBatch) -> void:
	# Hardwood grip with a hook, brass collar, and a belly that grows towards the end.
	b.rod("wood", Vector3(0, -0.075, 0.004), Vector3(0, 0.065, 0), 0.0165, Color("4a2d1c"), 12)
	b.rod("wood", Vector3(0, -0.075, 0.004), Vector3(0, -0.098, -0.018), 0.0185, Color("41271a"), 12)
	b.tube("metal", Vector3(0, 0.069, 0), 0.0185, 0.016, Color("b08a3e"), Basis.IDENTITY, 14)
	var spine := [Vector2(0.012, 0.075), Vector2(0.014, 0.20), Vector2(0.018, 0.34), Vector2(0.014, 0.45), Vector2(-0.018, 0.535)]
	var edge := [Vector2(-0.016, 0.075), Vector2(-0.024, 0.20), Vector2(-0.046, 0.34), Vector2(-0.052, 0.43), Vector2(-0.018, 0.535)]
	for i in 4:
		for s: float in [-1.0, 1.0]:
			var a := func(p: Vector2, x: float) -> Vector3: return Vector3(s * x, p.y, p.x)
			var ridge0: Vector2 = spine[i].lerp(edge[i], 0.55)
			var ridge1: Vector2 = spine[i + 1].lerp(edge[i + 1], 0.55)
			var body: Array = [a.call(spine[i], 0.0034), a.call(spine[i + 1], 0.0030), a.call(ridge1, 0.0030), a.call(ridge0, 0.0034)]
			var bevel: Array = [a.call(ridge0, 0.0034), a.call(ridge1, 0.0030), a.call(edge[i + 1], 0.0), a.call(edge[i], 0.0)]
			for q: Array in [[body, Color("6d706e")], [bevel, Color("d3d6d2")]]:
				if s > 0.0:
					b.plate("metal", q[0][0], q[0][1], q[0][2], q[0][3], q[1])
				else:
					b.plate("metal", q[0][3], q[0][2], q[0][1], q[0][0], q[1])
		b.plate("metal", Vector3(0.0034, spine[i].y, spine[i].x), Vector3(-0.0034, spine[i].y, spine[i].x), Vector3(-0.003, spine[i + 1].y, spine[i + 1].x), Vector3(0.003, spine[i + 1].y, spine[i + 1].x), Color("565957"))
