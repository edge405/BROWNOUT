class_name Roadside
extends RefCounted
## The lane between the houses: open drains and their covers, what is parked, the wires, weeds and litter.

const JEEP := Vector3(25.6, 0, -2.2)      ## Matches the parked block in TownMap.
const TRIKE := Vector3(6.6, 0, -1.95)
const NORTH := -8.42
const SOUTH := -0.92

static func build(scene: Node3D, b: MeshBatch) -> void:
	_drains(b)
	_weeds(b)
	_wires(b)
	_litter(b)
	_cameras(b)
	jeepney(b, JEEP, scene)
	tricycle(b, TRIKE)

# --- drainage

static func _drains(b: MeshBatch) -> void:
	for z: float in [NORTH, SOUTH]:
		var doors: Array[float] = [0.0]
		for h in TownMap.HOUSES:
			if (h.face > 0) == (z < -5.0) and absf(h.door.y - z) < 3.0:
				doors.append(h.door.x)
		if z < -5.0:
			doors.append_array([-3.5, 2.4])
		drain(b, z, 33.0, doors)

## An open drain along X with cement covers: always at a door, elsewhere only where nobody took them.
static func drain(b: MeshBatch, z: float, half: float, doors: Array[float]) -> void:
	b.box("dark", Vector3(0, 0.0, z), Vector3(half * 2.0, 0.012, 0.40), Color("0d1112"), Basis.IDENTITY, 0.0)
	b.box("glass", Vector3(0, 0.004, z), Vector3(half * 2.0, 0.012, 0.34), Color("141a18"), Basis.IDENTITY, 0.0)
	for s: float in [-1.0, 1.0]:
		b.box("cement", Vector3(0, 0.022, z + s * 0.22), Vector3(half * 2.0, 0.045, 0.07), Color("7f7d75"), Basis.IDENTITY, 0.008)
	var x := -half + 0.3
	var i := 0
	while x < half - 0.3:
		var need := false
		for d in doors:
			need = need or absf(d - x) < (3.4 if d == 0.0 and z > -5.0 else 0.9)
		if need or (i * 7 + int(z)) % 5 > 1:
			var tip := Basis.IDENTITY if need else Basis(Vector3.UP, 0.05 * sin(i * 2.3)) * Basis(Vector3.BACK, 0.05 * sin(i * 5.1))
			b.box("cement", Vector3(x, 0.050, z), Vector3(0.60, 0.035, 0.46), Color("8e8b82").darkened(0.18 * absf(sin(i * 1.9))), tip, 0.006)
		x += 0.64
		i += 1

# --- weeds

static func _weeds(b: MeshBatch) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var map := TownMap.shared()
	for i in 96:   # along curbs and drains, never in a doorway
		var north := i % 2 == 0
		var p := Vector3(rng.randf_range(-32, 32), 0, (NORTH - 0.32 if north else SOUTH + 0.30) + rng.randf_range(-0.05, 0.05))
		if absf(p.x) < 3.6 or _by_door(p.x, north):
			continue
		Plants.tuft(b, p, rng.randf_range(0.18, 0.46), i, Plants.GRASS, Color.WHITE.darkened(rng.randf() * 0.3))
	for w in map.walls:   # and where walls meet mud
		if w.size.x < 2.0 and w.size.y < 2.0 or w.position.x < -33.0 or w.position.x > 32.0 or TownMap.in_plot(w.get_center()):
			continue
		for k in int((w.size.x + w.size.y) * 0.55):
			var flat := rng.randf() < w.size.x / (w.size.x + w.size.y)
			var side := 1.0 if rng.randf() < 0.5 else -1.0
			var p := w.get_center() + (Vector2(rng.randf_range(-0.5, 0.5) * w.size.x, side * (w.size.y * 0.5 + 0.10)) if flat else Vector2(side * (w.size.x * 0.5 + 0.10), rng.randf_range(-0.5, 0.5) * w.size.y))
			if map.roofed(p) or not TownMap.BOUNDS.has_point(p) or p.y > -9.2 and p.y < 0.7:
				continue
			if rng.randf() < 0.25:
				Plants.gabi(b, Vector3(p.x, 0, p.y), rng.randf_range(0.5, 0.95), k + int(p.x * 3.0), 6)
			else:
				Plants.tuft(b, Vector3(p.x, 0, p.y), rng.randf_range(0.3, 0.9), k + int(p.y), Plants.GRASS, Color.WHITE.darkened(rng.randf() * 0.35))
	for x: float in [-32.9, 32.9]:   # vines have the outer fences
		for i in 26:
			var turn := Basis(Vector3.UP, PI * 0.5 if x < 0.0 else -PI * 0.5)
			if rng.randf() < 0.6:
				Plants.blade(b, Plants.VINE, Vector3(x - signf(x) * 0.32, 1.95, -34 + i * 2.2), turn, Vector2(1.5, rng.randf_range(1.0, 1.9)), -PI * 0.5 + 0.03, 0.0, Color.WHITE.darkened(rng.randf() * 0.3), 0.25, 0.0, 3)
	for i in 15:   # palms standing over everything, past the last fence
		var a := TAU * i / 15.0 + rng.randf() * 0.3
		Plants.coconut(b, Vector3(cos(a) * 37.5, 0, -5.0 + sin(a) * 33.5), rng.randf_range(7.0, 10.5), i)

static func _by_door(x: float, north: bool) -> bool:
	for h in TownMap.HOUSES:
		if (h.face > 0) == north and absf(h.door.x - x) < 0.9:
			return true
	return north and (absf(x + 3.5) < 1.1 or absf(x - 2.4) < 1.0)

# --- wires

static func _sag(b: MeshBatch, from: Vector3, to: Vector3, drop: float, r := 0.009, n := 9) -> void:
	for i in n:
		var p := func(k: int) -> Vector3: return from.lerp(to, float(k) / n) - Vector3(0, sin(PI * k / n) * drop, 0)
		b.rod("dark", p.call(i), p.call(i + 1), r, Color("0c0d0f"), 4)

static func _wires(b: MeshBatch) -> void:
	for i in TownMap.HOUSES.size():
		var h: Dictionary = TownMap.HOUSES[i]
		var best := 0
		for k in TownMap.LAMPS.size():
			if TownMap.LAMPS[k].distance_to(h.door) < TownMap.LAMPS[best].distance_to(h.door):
				best = k
		var pole := Vector3(TownMap.LAMPS[best].x, 5.55, TownMap.LAMPS[best].y)
		var eave := Vector3(h.door.x + 0.9 * (1 if i % 2 else -1), 2.75, h.door.y - 0.2 * h.face)
		if pole.distance_to(eave) > 14.0:
			continue
		for w in 2:
			_sag(b, pole + Vector3(0.1 * w, -0.12 * w, 0), eave + Vector3(0.12 * w, 0, 0), 0.35 + 0.18 * w)
	for i in TownMap.LAMPS.size():   # spare loops nobody came back for
		var p := TownMap.LAMPS[i]
		for k in 3:
			var r := 0.22 + 0.05 * k
			for q in 14:
				var a := TAU * q / 14.0
				var e := TAU * (q + 1) / 14.0
				b.rod("dark", Vector3(p.x + 0.13 + 0.02 * k, 4.95 + cos(a) * r - 0.05 * k, p.y + sin(a) * r * 0.8), Vector3(p.x + 0.13 + 0.02 * k, 4.95 + cos(e) * r - 0.05 * k, p.y + sin(e) * r * 0.8), 0.007, Color("101114"), 3)

# --- litter and small things

static func _litter(b: MeshBatch) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 90
	for at: Vector3 in [Vector3(-10.5, 0, -8.72), Vector3(12.9, 0, -8.72), Vector3(-17.2, 0, 0.35), Vector3(15.6, 0, 0.35)]:
		for i in 3:   # rubbish bags out for a truck that comes on Thursdays
			var r := rng.randf_range(0.12, 0.17)
			b.lathe("dark", at + Vector3(i * 0.27, 0, rng.randf_range(-0.06, 0.06)), [[0.0, 0.0], [r, 0.02], [r * 1.1, r * 0.7], [r * 0.7, r * 1.5], [r * 0.30, r * 1.75], [r * 0.16, r * 1.85], [r * 0.30, r * 2.05], [0.0, r * 2.0]], Color("17181b") if i % 2 else Color("23282e"), 9)
	for i in 60:
		var p := Vector3(rng.randf_range(-31, 31), 0.006, -1.62 if i % 2 else -7.56) + Vector3(0, 0, rng.randf_range(-0.10, 0.10))
		var turn := Basis(Vector3.UP, rng.randf() * TAU)
		match i % 4:
			0: Goods.packet(b, Goods.SNACKS[rng.randi() % 8], p + Vector3(0, 0.008, 0), Vector3(0.12, 0.16, 0.012), turn * Basis(Vector3.RIGHT, -PI * 0.5), 2, Color(0.6, 0.6, 0.6))
			1: Goods.packet(b, Goods.SHAMPOO[rng.randi() % 5], p, Vector3(0.06, 0.08, 0.0), turn * Basis(Vector3.RIGHT, -PI * 0.5), 1, Color(0.6, 0.6, 0.6))
			_:
				for k in 3:
					b.box("matte", p + Vector3(rng.randf_range(-0.3, 0.3), 0.002, rng.randf_range(-0.06, 0.06)), Vector3(0.07, 0.003, 0.04), Color("5a5234").darkened(rng.randf() * 0.4), Basis(Vector3.UP, rng.randf() * TAU), 0.0)

static func _cameras(b: MeshBatch) -> void:
	var steel := Color("63666a")
	var c: Vector3 = TownMap.CAMS[0].at
	b.rod("metal", Vector3(-3.25, 2.80, -1.0), c + Vector3(0, -0.03, 0.05), 0.016, steel)
	c = TownMap.CAMS[1].at
	b.rod("metal", Vector3(3.25, 2.80, -1.0), c + Vector3(0, -0.03, 0.05), 0.016, steel)
	c = TownMap.CAMS[2].at
	b.rod("metal", Vector3(3.52, 1.9, 8.85), Vector3(3.52, 3.02, 8.85), 0.02, steel)
	b.rod("metal", Vector3(3.52, 3.0, 8.85), c, 0.014, steel)
	c = TownMap.CAMS[3].at
	b.rod("metal", Vector3(-10.17, 4.05, -20.4), c + Vector3(0, -0.02, 0), 0.016, steel)

# --- vehicles

static func _wheel(b: MeshBatch, at: Vector3, r: float, w: float, across: Basis) -> void:
	b.lathe("dark", at, [[r * 0.55, -w * 0.5], [r * 0.88, -w * 0.55], [r, -w * 0.30], [r, w * 0.30], [r * 0.88, w * 0.55], [r * 0.55, w * 0.5]], Color("161719"), 20, across)
	b.lathe("metal", at, [[0.0, -w * 0.42], [r * 0.30, -w * 0.46], [r * 0.56, -w * 0.30], [r * 0.56, w * 0.30], [r * 0.30, w * 0.46], [0.0, w * 0.42]], Color("8f9192"), 16, across)

## Motorcycle with a sidecar: a roof of painted sheet, a windscreen, a name on the brow. Faces +X.
static func tricycle(b: MeshBatch, at: Vector3) -> void:
	var across := Basis(Vector3.RIGHT, PI * 0.5)
	var red := Color("a02a20")
	var steel := Color("a4a7a8")
	# Motorcycle on the road side.
	var m := at + Vector3(0.05, 0, -0.62)
	for x: float in [-0.62, 0.66]:
		_wheel(b, m + Vector3(x, 0.29, 0), 0.29, 0.10, across)
	b.rod("metal", m + Vector3(0.66, 0.29, 0.07), m + Vector3(0.44, 0.98, 0.05), 0.020, steel)
	b.rod("metal", m + Vector3(0.66, 0.29, -0.07), m + Vector3(0.44, 0.98, -0.05), 0.020, steel)
	b.rod("metal", m + Vector3(0.40, 1.02, -0.32), m + Vector3(0.40, 1.02, 0.30), 0.013, steel)
	b.lathe("metal", m + Vector3(0.55, 0.86, 0), [[0.0, -0.10], [0.07, -0.07], [0.095, 0.02], [0.085, 0.03]], Color("2a2c30"), 14, Basis(Vector3.BACK, -PI * 0.5))
	b.lathe("glass", m + Vector3(0.582, 0.86, 0), [[0.085, 0.0], [0.05, 0.018], [0.0, 0.022]], Color("c9cfca"), 14, Basis(Vector3.BACK, -PI * 0.5))
	b.box("metal", m + Vector3(0.16, 0.74, 0), Vector3(0.50, 0.22, 0.25), Color("24508a"), Basis(Vector3.BACK, 0.10), 0.07)
	b.box("dark", m + Vector3(-0.36, 0.76, 0), Vector3(0.66, 0.10, 0.26), Color("1b1b1d"), Basis(Vector3.BACK, -0.05), 0.04)
	b.box("metal", m + Vector3(0.02, 0.42, 0), Vector3(0.36, 0.30, 0.24), Color("5d6062"), Basis.IDENTITY, 0.04)
	b.rod("metal", m + Vector3(0.05, 0.24, 0.14), m + Vector3(-0.78, 0.30, 0.14), 0.032, steel)
	b.rod("metal", m + Vector3(-0.62, 0.29, 0), m + Vector3(0.05, 0.36, 0), 0.028, Color("6a6d6f"))
	for x: float in [-0.62, 0.66]:   # mudguards
		for q in 5:
			var a := lerpf(0.5, 2.6, q / 4.0)
			b.box("metal", m + Vector3(x + cos(a) * 0.33, 0.29 + sin(a) * 0.33, 0), Vector3(0.20, 0.012, 0.13), Color("24508a"), Basis(Vector3.BACK, a - PI * 0.5), 0.004)
	# Sidecar.
	var s := at + Vector3(0.0, 0, 0.22)
	_wheel(b, s + Vector3(-0.20, 0.27, 0.44), 0.27, 0.10, across)
	b.box("metal", s + Vector3(0, 0.36, 0), Vector3(1.40, 0.05, 0.86), Color("3a3c3e"))
	b.box("metal", s + Vector3(0.02, 0.62, 0.42), Vector3(1.36, 0.50, 0.03), red)
	b.box("metal", s + Vector3(0.70, 0.60, 0.0), Vector3(0.03, 0.46, 0.84), red, Basis(Vector3.BACK, 0.16))
	b.box("metal", s + Vector3(-0.68, 0.72, 0.0), Vector3(0.03, 0.70, 0.84), red)
	b.box("metal", s + Vector3(0.02, 0.74, 0.438), Vector3(1.30, 0.05, 0.006), Color("e0b63a"), Basis.IDENTITY, 0.0)
	b.box("metal", s + Vector3(0.02, 0.52, 0.438), Vector3(1.30, 0.05, 0.006), Color("e9e4d2"), Basis.IDENTITY, 0.0)
	b.box("dark", s + Vector3(-0.38, 0.62, -0.02), Vector3(0.46, 0.14, 0.74), Color("5a1f1c"), Basis.IDENTITY, 0.05)
	b.box("dark", s + Vector3(-0.61, 0.92, -0.02), Vector3(0.10, 0.50, 0.74), Color("5a1f1c"), Basis(Vector3.BACK, 0.10), 0.04)
	for x: float in [-0.68, 0.66]:
		for z: float in [-0.40, 0.42]:
			b.rod("metal", s + Vector3(x, 0.38, z), s + Vector3(x * (0.96 if x > 0.0 else 1.0), 1.60, z), 0.016, steel)
	b.box("clear", s + Vector3(0.665, 1.20, 0.0), Vector3(0.012, 0.66, 0.80), Color("cfe0e0"), Basis(Vector3.BACK, 0.03), 0.0)
	for i in 6:   # bowed roof over rider and passenger
		var a := lerpf(-1.0, 1.0, i / 5.0)
		b.box("metal", at + Vector3(-0.02, 1.68 - 0.09 * a * a, -0.18 + a * 0.62), Vector3(1.72, 0.022, 0.29), Color("8f2a20") if i % 2 else Color("c9b9a0"), Basis(Vector3.RIGHT, a * 0.24), 0.004)
	b.box("metal", at + Vector3(0.84, 1.62, -0.18), Vector3(0.03, 0.17, 1.10), Color("24508a"))
	b.box("glow", at + Vector3(-0.71, 0.55, 0.52), Vector3(0.01, 0.07, 0.10), Color("5a1210"))
	Goods.garland_beads(b, s + Vector3(0.60, 1.52, -0.1), 0.20)

## A jeepney asleep at the end of its route. Faces -X.
static func jeepney(b: MeshBatch, at: Vector3, scene: Node3D) -> void:
	var across := Basis(Vector3.RIGHT, PI * 0.5)
	var body := Color("b9bdbf")
	var red := Color("9c2a22")
	var blue := Color("22487c")
	var p := func(x: float, y: float, z: float) -> Vector3: return at + Vector3(x, y, z)
	for x: float in [-1.55, 1.35]:
		for z: float in [-0.70, 0.70]:
			_wheel(b, p.call(x, 0.36, z), 0.36, 0.22, across)
	b.box("dark", p.call(0.0, 0.50, 0), Vector3(4.3, 0.14, 1.2), Color("1c1d1f"))
	# Nose.
	b.box("metal", p.call(-1.62, 0.92, 0), Vector3(1.05, 0.56, 1.06), body, Basis(Vector3.BACK, 0.05), 0.09)
	b.box("dark", p.call(-2.155, 0.88, 0), Vector3(0.03, 0.44, 0.74), Color("121314"))
	for i in 9:
		b.rod("metal", p.call(-2.18, 0.68, -0.32 + i * 0.08), p.call(-2.16, 1.10, -0.32 + i * 0.08), 0.012, Color("d2d5d6"))
	for z: float in [-0.60, 0.60]:
		b.box("metal", p.call(-1.62, 0.78, z), Vector3(1.0, 0.07, 0.34), red, Basis(Vector3.BACK, 0.06), 0.03)
		b.lathe("metal", p.call(-2.08, 0.98, z * 0.86), [[0.05, -0.10], [0.105, -0.04], [0.115, 0.03]], Color("d2d5d6"), 14, Basis(Vector3.BACK, PI * 0.5))
		b.lathe("glass", p.call(-2.105, 0.98, z * 0.86), [[0.108, 0.0], [0.07, 0.02], [0.0, 0.026]], Color("a8ada6"), 14, Basis(Vector3.BACK, PI * 0.5))
		# A little horse on each fender, as is proper.
		var h: Vector3 = p.call(-1.80, 0.86, z)
		b.box("metal", h + Vector3(0, 0.13, 0), Vector3(0.17, 0.07, 0.045), Color("d2d5d6"), Basis.IDENTITY, 0.02)
		b.rod("metal", h + Vector3(-0.07, 0.15, 0), h + Vector3(-0.13, 0.25, 0), 0.022, Color("d2d5d6"))
		b.rod("metal", h + Vector3(-0.13, 0.25, 0), h + Vector3(-0.19, 0.22, 0), 0.017, Color("d2d5d6"))
		for k: float in [-0.06, 0.06]:
			b.rod("metal", h + Vector3(k, 0.12, 0), h + Vector3(k * 1.5, 0.0, 0), 0.010, Color("d2d5d6"), 5)
	b.rod("metal", p.call(-2.25, 0.52, -0.80), p.call(-2.25, 0.52, 0.80), 0.055, Color("c9cccd"), 10)
	# Cab and the long body with its open sides.
	b.box("clear", p.call(-1.08, 1.52, 0), Vector3(0.02, 0.56, 1.40), Color("cfe0e0"), Basis(Vector3.BACK, 0.10), 0.0)
	b.rod("metal", p.call(-1.05, 1.24, 0), p.call(-1.11, 1.82, 0), 0.016, body)
	b.box("metal", p.call(-1.05, 1.16, 0), Vector3(0.10, 0.12, 1.52), body)
	for z: float in [-0.78, 0.78]:
		var s := signf(z)
		b.box("metal", p.call(0.68, 0.88, z), Vector3(3.10, 0.66, 0.05), body, Basis.IDENTITY, 0.015)
		for k in 3:
			b.box("metal", p.call(0.68, 0.68 + k * 0.17, z + s * 0.03), Vector3(3.06, 0.07, 0.012), [red, Color("e0b63a"), blue][k], Basis.IDENTITY, 0.0)
		for k in 6:
			b.lathe("metal", p.call(-0.60 + k * 0.52, 1.07, z + s * 0.035), [[0.075, 0.0], [0.05, 0.012], [0.0, 0.016]], Color("e0b63a") if k % 2 else red, 10, Basis(Vector3.RIGHT, s * PI * 0.5))
		for k in 5:
			b.rod("metal", p.call(-1.05 + k * 0.80, 1.18, z), p.call(-1.05 + k * 0.80, 1.88, z), 0.020, body)
		b.box("metal", p.call(0.60, 1.90, z), Vector3(3.40, 0.14, 0.05), blue)
		b.box("dark", p.call(0.80, 0.98, z - s * 0.24), Vector3(2.6, 0.10, 0.40), Color("5a2320"), Basis.IDENTITY, 0.04)
		b.rod("metal", p.call(-0.4, 1.80, z - s * 0.30), p.call(2.0, 1.80, z - s * 0.30), 0.013, Color("c9cccd"))
	b.box("metal", p.call(0.50, 2.00, 0), Vector3(3.70, 0.06, 1.64), body, Basis.IDENTITY, 0.02)
	b.box("metal", p.call(-1.40, 2.06, 0), Vector3(0.05, 0.24, 1.46), red)
	for x: float in [-0.9, 2.1]:   # roof rack
		b.rod("metal", p.call(x, 2.20, -0.72), p.call(x, 2.20, 0.72), 0.014, Color("c9cccd"))
	for z: float in [-0.72, 0.72]:
		b.rod("metal", p.call(-0.9, 2.20, z), p.call(2.1, 2.20, z), 0.014, Color("c9cccd"))
	b.lathe("cement", p.call(0.9, 2.03, 0.2), [[0.0, 0.0], [0.26, 0.02], [0.30, 0.12], [0.20, 0.24], [0.0, 0.26]], Color("b8a982"), 12)
	b.box("metal", p.call(2.26, 0.56, 0), Vector3(0.24, 0.05, 1.0), Color("6d7072"))
	_wheel(b, p.call(2.30, 1.02, -0.62), 0.30, 0.16, Basis(Vector3.BACK, PI * 0.5))
	for z: float in [-0.74, 0.74]:
		b.box("glow", p.call(2.25, 0.86, z), Vector3(0.012, 0.10, 0.08), Color("4a0f0d"))
		b.box("dark", p.call(1.80, 0.30, z), Vector3(0.012, 0.32, 0.26), Color("151617"))
	MeshBatch.sheet(scene, "ruta", p.call(-1.43, 2.06, 0), Vector2(1.36, 0.21), Basis(Vector3.UP, -PI * 0.5))
	for s: float in [-1.0, 1.0]:
		MeshBatch.sheet(scene, "dasal", p.call(0.60, 1.90, s * 0.809), Vector2(0.80, 0.13), Basis(Vector3.UP, 0.0 if s > 0.0 else PI))
