class_name StoreHome
extends RefCounted
## What makes the store Lola's: goods hung within reach, prices on scraps of card, and the things of a house that
## has no wall between shop and home. Nothing here may cover a clue: the middle of the window, hands, hatch and holes.

static func build(b: MeshBatch, rng: RandomNumberGenerator, town: bool) -> void:
	_window(b)
	_ceiling(b, rng)
	_jars(b, rng)
	_counter(b)
	_walls(b, town)
	_floor(b, rng)

## Sachets on a wire above the counter. Long strips only at the sides, clear of any face.
static func _window(b: MeshBatch) -> void:
	b.rod("metal", Vector3(-1.27, 2.315, 0.075), Vector3(1.27, 2.315, 0.075), 0.0025, Color("8a8c88"), 5)
	var row := [["gugo", 7], ["gugo", 6], ["lunti", 7], ["rosas", 5], ["barako", 5], ["tsoko", 4], ["dalandan", 3], ["bula", 2], ["mangga", 2], ["sinigang", 2], ["adobo", 2], ["kislap", 2], ["ngiti", 2], ["gata", 3], ["kislap", 4], ["linis", 5], ["niyog", 5]]
	var x := -1.225
	for i in row.size():
		Goods.strip(b, row[i][0], Vector3(x, 2.312, 0.082 + 0.006 * (i % 2)), row[i][1], Basis(Vector3.UP, 0.10 * sin(i * 2.7)))
		x += 0.076 if i < 6 or i > 11 else 0.150
	Goods.packet(b, "p1", Vector3(-0.665, 2.275, 0.10), Vector3(0.075, 0.095, 0.0), Basis(Vector3.BACK, 0.06), 1)
	Goods.packet(b, "p5", Vector3(0.52, 2.275, 0.10), Vector3(0.075, 0.095, 0.0), Basis(Vector3.BACK, -0.05), 1)

## Snacks strung from the rafters along both side walls.
static func _ceiling(b: MeshBatch, rng: RandomNumberGenerator) -> void:
	for side: float in [-1.0, 1.0]:
		var face := Basis(Vector3.UP, -side * PI * 0.5)
		var z := 0.62 if side < 0.0 else 1.18
		var n := 5 if side < 0.0 else 2
		b.rod("wood", Vector3(side * 3.02, 2.66, z - 0.12), Vector3(side * 3.02, 2.66, z + (n - 1) * 0.20 + 0.10), 0.014, Color("a58a5c"), 6)
		for i in n:
			var ids := []
			for k in 4 + (i + 1) % 2:
				ids.append(Goods.SNACKS[(i * 3 + k / 2 + (3 if side > 0.0 else 0)) % Goods.SNACKS.size()])
			Goods.garland(b, ids, Vector3(side * 3.02, 2.64, z + i * 0.20), face, rng)
	# Rolls of plastic bags on a nail, for whatever is bought by the scoop.
	for i in 3:
		b.lathe("plastic", Vector3(-1.52 - i * 0.012, 1.98 - i * 0.02, 0.05 + i * 0.012), [[0.0, 0.0], [0.018, 0.02], [0.030, -0.12], [0.052, -0.27], [0.0, -0.26]], [Color("c9d6d8"), Color("d9a0a8"), Color("a9c7dd")][i], 9)

## Glass jars of loose candy, priced by the piece.
static func _jars(b: MeshBatch, rng: RandomNumberGenerator) -> void:
	var kinds := [["c02a4a", "f2d7dc"], ["e0a32a", "f7ecc0"], ["3f8a4c", "dcefcf"], ["7a3b1c", "d8a868"], ["7b4aa8", "e2d2f0"]]
	for i in 5:
		var at := Vector3(-1.12 + i * 0.19, 1.006, 0.37 - i * 0.03) if i < 3 else Vector3(-1.52 - (i - 3) * 0.20, 1.006, 0.30)
		b.lathe("clear", at, [[0.0, 0.002], [0.070, 0.0], [0.077, 0.02], [0.077, 0.15], [0.060, 0.18]], Color("e4f0ea"), 16)
		b.lathe("plastic", at, [[0.064, 0.175], [0.066, 0.205], [0.0, 0.208]], [Color("a3271f"), Color("2b5f8f"), Color("a3271f"), Color("2f6b44"), Color("d0a02c")][i], 16)
		var full: float = [0.105, 0.075, 0.12, 0.09, 0.05][i]
		b.lathe("matte", at, [[0.0, 0.004], [0.064, 0.004], [0.064, full - 0.016], [0.0, full - 0.008]], Color(kinds[i][0]).darkened(0.35), 12)
		for k in 44:
			var layer := k / 44.0
			var r := 0.066 if k < 30 else rng.randf() * 0.058
			var a := k * 2.399
			var p := at + Vector3(cos(a) * r, 0.010 + layer * 1.45 * full if k < 30 else full - 0.004, sin(a) * r)
			var spin := Basis(Vector3(rng.randf() - 0.5, 1, rng.randf() - 0.5).normalized(), rng.randf() * TAU)
			b.box("plastic", p, Vector3(0.024, 0.013, 0.014), Color(kinds[i][k % 2]), spin, 0.003)
		Goods.packet(b, "p1" if i % 2 == 0 else "p3", at + Vector3(0, 0.075, 0.0785), Vector3(0.052, 0.062, 0.0), Basis(Vector3.BACK, 0.07 * sin(i * 3.0)), 1)

static func _counter(b: MeshBatch) -> void:
	# Weighing scale: green enamel, a pan, a needle resting just off zero.
	var s := Vector3(1.98, 1.006, 0.20)
	b.box("plastic", s + Vector3(0, 0.018, 0), Vector3(0.21, 0.036, 0.20), Color("2f5f4a"), Basis.IDENTITY, 0.008)
	b.box("plastic", s + Vector3(0, 0.125, 0), Vector3(0.18, 0.19, 0.13), Color("2f5f4a"), Basis.IDENTITY, 0.02)
	b.tube("matte", s + Vector3(0, 0.13, 0.066), 0.072, 0.004, Color("e9e4d2"), Basis(Vector3.RIGHT, PI * 0.5), 20)
	for i in 12:
		var a := TAU * i / 12.0
		b.box("dark", s + Vector3(sin(a) * 0.060, 0.13 + cos(a) * 0.060, 0.0685), Vector3(0.003, 0.012, 0.001), Color("1d1a18"), Basis(Vector3.BACK, -a), 0.0)
	b.box("plastic", s + Vector3(0.006, 0.155, 0.070), Vector3(0.004, 0.055, 0.002), Color("b3231c"), Basis(Vector3.BACK, -0.14), 0.0)
	b.rod("metal", s + Vector3(0, 0.215, 0), s + Vector3(0, 0.245, 0), 0.012, Color("8a8d8a"))
	b.lathe("metal", s + Vector3(0, 0.245, 0), [[0.0, 0.0], [0.09, 0.004], [0.135, 0.035], [0.138, 0.038], [0.088, 0.008], [0.0, 0.004]], Color("a9aeac"), 20)
	# Eggs by the tray, one missing.
	var e := Vector3(-2.18, 1.006, 0.20)
	b.box("matte", e + Vector3(0, 0.014, 0), Vector3(0.30, 0.028, 0.25), Color("8c8276"), Basis.IDENTITY, 0.006)
	for i in 30:
		if i == 13 or i == 22:
			continue
		b.lathe("matte", e + Vector3(-0.122 + (i % 6) * 0.049, 0.016, -0.098 + (i / 6) * 0.049), [[0.0, 0.0], [0.016, 0.006], [0.0205, 0.022], [0.016, 0.042], [0.007, 0.052], [0.0, 0.054]], Color("e6cdb0").lerp(Color("f1e8da"), fmod(i * 0.37, 1.0)), 8)
	Goods.packet(b, "p5", e + Vector3(0.0, 0.07, 0.135), Vector3(0.08, 0.10, 0.0), Basis(Vector3.RIGHT, -0.2), 1)
	# A thermos and Lola's enamel cup, left where she put it down.
	var t := Vector3(1.62, 1.006, 0.36)
	b.lathe("plastic", t, [[0.052, 0.0], [0.055, 0.01], [0.055, 0.20], [0.044, 0.235]], Color("8f2740"), 16)
	b.lathe("metal", t, [[0.056, 0.03], [0.0565, 0.034], [0.056, 0.038]], Color("c8c4b4"), 16)
	b.lathe("plastic", t, [[0.044, 0.232], [0.043, 0.29], [0.036, 0.30], [0.0, 0.30]], Color("d9d2bd"), 16)
	var c := Vector3(1.47, 1.006, 0.30)
	b.lathe("plastic", c, [[0.034, 0.0], [0.040, 0.004], [0.041, 0.075], [0.043, 0.078], [0.038, 0.076], [0.036, 0.055], [0.0, 0.055]], Color("e9e8de"), 14)
	b.lathe("plastic", c, [[0.0412, 0.072], [0.0436, 0.079], [0.0405, 0.080]], Color("23479a"), 14)
	b.tube("dark", c + Vector3(0, 0.056, 0), 0.036, 0.002, Color("2a140b"))
	for i in 3:
		var a := -1.1 + i * 0.73
		b.rod("plastic", c + Vector3(0.040 + cos(a) * 0.022, 0.042 + sin(a) * 0.024, 0), c + Vector3(0.040 + cos(a + 0.73) * 0.022, 0.042 + sin(a + 0.73) * 0.024, 0), 0.0045, Color("e9e8de"), 6)

static func _walls(b: MeshBatch, _town: bool) -> void:
	# The clock stopped with the current, years ago, and nobody has moved the hands.
	var c := Vector3(1.86, 2.36, 0.03)
	b.tube("plastic", c, 0.135, 0.04, Color("7c2a22"), Basis(Vector3.RIGHT, PI * 0.5), 24)
	b.tube("matte", c + Vector3(0, 0, 0.021), 0.118, 0.002, Color("e6dfc8"), Basis(Vector3.RIGHT, PI * 0.5), 24)
	for i in 12:
		var a := TAU * i / 12.0
		b.box("dark", c + Vector3(sin(a), cos(a), 0) * 0.100 + Vector3(0, 0, 0.0225), Vector3(0.006, 0.020 if i % 3 == 0 else 0.010, 0.001), Color("1d1a18"), Basis(Vector3.BACK, -a), 0.0)
	for hand: Array in [[TAU * 0.253, 0.055, 0.009], [TAU * 0.05, 0.085, 0.006]]:
		b.box("dark", c + Vector3(sin(hand[0]), cos(hand[0]), 0) * hand[1] * 0.5 + Vector3(0, 0, 0.024), Vector3(hand[2], hand[1], 0.002), Color("14110f"), Basis(Vector3.BACK, -hand[0]), 0.0)
	# The family, on the wall by the back door.
	var back := Basis(Vector3.UP, PI)
	for p: Array in [["lolo", Vector3(2.98, 2.37, 4.985), 0.20, 0.02], ["lola", Vector3(2.70, 2.38, 4.985), 0.20, -0.015], ["mag_anak", Vector3(2.85, 2.01, 4.985), 0.23, 0.05]]:
		var turn: Basis = back * Basis(Vector3.BACK, p[3])
		var high: float = p[2] * 1.33
		b.box("wood", p[1], Vector3(p[2] + 0.045, high + 0.045, 0.022), Color("4c2f20"), turn, 0.006)
		Goods.packet(b, p[0], p[1] + turn.z * 0.0125, Vector3(p[2], high, 0.0), turn, 1)
	# Nail, towel, and a fly swatter.
	b.rod("metal", Vector3(-1.86, 1.62, 4.99), Vector3(-1.86, 1.62, 4.94), 0.004, Color("8a8a86"), 5)
	var rows: Array[PackedVector3Array] = []
	for j in 7:
		var v := j / 6.0
		var row := PackedVector3Array()
		for i in 9:
			var u := i / 8.0 - 0.5
			row.append(Vector3(-1.86 - u * lerpf(0.05, 0.26, sqrt(v)), 1.62 - v * 0.52 - absf(u) * 0.05, 4.955 - 0.018 * sin(u * 17.0) * v))
		rows.append(row)
	b.patch("floral", rows, Rect2(0, 0, 0.5, 0.9), Color("d9c7b4"))

static func _floor(b: MeshBatch, rng: RandomNumberGenerator) -> void:
	# Bottles in the red crates by the counter.
	for i in 15:
		Goods.bottle(b, "kola" if i % 4 else "soda", Vector3(2.58 + (i % 5) * 0.098, 0.70, 0.87 + (i / 5) * 0.105), 0.032, 0.23)
	# Rice: a tin for measuring, stuck in the open sack.
	b.lathe("metal", Vector3(-2.70, 0.60, 0.94), [[0.0, 0.004], [0.050, 0.0], [0.051, 0.11], [0.048, 0.11], [0.047, 0.05], [0.0, 0.05]], Color("a9aca8"), 14, Basis(Vector3.RIGHT, 0.5))
	Goods.packet(b, "p28", Vector3(-2.72, 0.52, 1.275), Vector3(0.12, 0.15, 0.0), Basis(Vector3.RIGHT, -0.25), 1)
	# Back corner: empties waiting for the truck, a gas tank, the night's water.
	for i in 3:
		var at := Vector3(-2.95 + 0.012 * i, 0.03 + i * 0.27, 4.76)
		var red := Color("8f241c") if i != 1 else Color("22507c")
		b.box("plastic", at, Vector3(0.44, 0.03, 0.32), red)
		for s: float in [-1.0, 1.0]:
			b.box("plastic", at + Vector3(0, 0.12, s * 0.15), Vector3(0.44, 0.22, 0.02), red)
			b.box("plastic", at + Vector3(s * 0.21, 0.12, 0), Vector3(0.02, 0.22, 0.32), red)
	for i in 8:
		Goods.bottle(b, "kola", Vector3(-3.08 + (i % 4) * 0.095, 0.59, 4.70 + (i / 4) * 0.11), 0.031, 0.22, Color(0.7, 0.7, 0.7))
	b.lathe("plastic", Vector3(-2.60, 0, 4.60), [[0.0, 0.0], [0.11, 0.0], [0.115, 0.01], [0.115, 0.27], [0.05, 0.33], [0.05, 0.37], [0.0, 0.37]], Color("6f9fc0"), 16)
	# Brooms by the door: one soft, one of coconut ribs.
	b.rod("wood", Vector3(3.10, 0.42, 4.82), Vector3(3.15, 1.28, 4.93), 0.011, Color("b89a5c"), 7)
	for i in 22:
		var a := i * 2.4
		var spread := 0.02 + 0.10 * (i / 22.0)
		b.rod("matte", Vector3(3.10, 0.46, 4.82), Vector3(3.08 + cos(a) * spread * 0.9, 0.02, 4.80 + sin(a) * spread * 0.4), 0.007, Color("c9a86a").darkened(rng.randf() * 0.35), 4)
	for i in 26:
		var a := i * 2.4
		var lean := Vector3(cos(a) * 0.045, 0, sin(a) * 0.03)
		b.rod("wood", Vector3(2.93, 0.03, 4.90) + lean, Vector3(2.95, 0.92, 4.96) + lean * 0.35, 0.0026, Color("8a6a3c").darkened(rng.randf() * 0.4), 3)
	b.tube("matte", Vector3(2.945, 0.62, 4.94), 0.024, 0.05, Color("a3281f"))
	# Lola's slippers, side by side, pointing at the door.
	for s: float in [-1.0, 1.0]:
		var at := Vector3(1.24 + s * 0.055, 0.012, 4.80)
		b.box("plastic", at, Vector3(0.085, 0.018, 0.23), Color("2f6b8f"), Basis(Vector3.UP, s * 0.05), 0.008)
		for k: float in [-1.0, 1.0]:
			b.rod("plastic", at + Vector3(0, 0.012, 0.055), at + Vector3(k * 0.038, 0.012, -0.015), 0.0055, Color("e9e4d4"), 5)
