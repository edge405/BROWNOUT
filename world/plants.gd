class_name Plants
extends RefCounted
## Everything green. Each plant is a few curved cards from one sheet, moved by one wind.

enum {BANANA, DRY, GRASS, GABI, PALM, SHRUB, VINE, PAPAYA}

static func _cell(kind: int) -> Rect2:
	return Rect2(kind / 8.0 + 0.002, 0.004, 0.121, 0.992)

## A blade rising from `at`, leaning along +Z of `turn` and bending down by `fall`. `slack` is how freely it moves.
static func blade(b: MeshBatch, kind: int, at: Vector3, turn: Basis, size: Vector2, rise: float, fall: float, tint := Color.WHITE, slack := 1.0, fold := 0.0, steps := 7) -> void:
	var rows: Array[PackedVector3Array] = []
	var p := at
	var a := rise
	for j in steps + 1:
		var side := turn.x * size.x * 0.5
		var lift := turn * Vector3(0, cos(a), -sin(a)) * size.x * fold
		rows.push_front(PackedVector3Array([p - side + lift, p, p + side + lift]) if fold != 0.0 else PackedVector3Array([p - side, p + side]))
		p += turn * Vector3(0, sin(a), cos(a)) * size.y / steps
		a -= fall / steps
	b.patch("plants", rows, _cell(kind), Color(tint, slack))

static func tuft(b: MeshBatch, at: Vector3, high: float, salt: int, kind := GRASS, tint := Color.WHITE) -> void:
	for k in 3:
		blade(b, kind, at, Basis(Vector3.UP, salt * 1.3 + k * PI / 3.0), Vector2(high * 0.62, high), PI * 0.5 - 0.10, 0.25, tint.darkened(0.12 * k), 0.9 if kind == GRASS else 0.35, 0.0, 3)

static func gabi(b: MeshBatch, at: Vector3, high: float, salt: int, n := 7) -> void:
	for k in n:
		var a := k * 2.399 + salt
		blade(b, GABI, at + Vector3(cos(a), 0, sin(a)) * 0.05, Basis(Vector3.UP, a), Vector2(high * 0.46, high * (0.75 + 0.35 * absf(sin(k * 1.7 + salt)))), 1.38, 1.15, Color.WHITE.darkened(0.08 * (k % 4)), 0.8)

static func banana(b: MeshBatch, at: Vector3, salt: int) -> void:
	var tall := 1.9 + 0.5 * absf(sin(salt * 1.7))
	b.lathe("bark", at, [[0.16, 0.0], [0.13, tall * 0.4], [0.105, tall * 0.8], [0.06, tall + 0.05]], Color("8d9560"), 10)
	for i in 3:   # old sheaths peeling off the stem
		var a := i * 2.1 + salt
		blade(b, DRY, at + Vector3(cos(a) * 0.11, tall * (0.95 - i * 0.12), sin(a) * 0.11), Basis(Vector3.UP, PI * 0.5 - a), Vector2(0.34, 1.35 + 0.2 * i), 0.5, 2.6, Color(0.72, 0.68, 0.62), 0.6)
	for i in 9:
		var a := i * 2.399 + salt
		var young := i / 9.0
		blade(b, BANANA, at + Vector3(0, tall - 0.05, 0), Basis(Vector3.UP, a), Vector2(0.62, 1.9 + 0.35 * sin(salt + i * 1.9)), lerpf(0.55, 1.35, young), lerpf(2.0, 1.25, young), Color.WHITE.darkened(0.07 * (i % 4)), 1.0, 0.16, 8)

static func papaya(b: MeshBatch, at: Vector3, tall: float, salt: int) -> void:
	b.rod("bark", at, at + Vector3(0.05, tall, 0.03), 0.055, Color("9a9a84"), 8)
	for i in 5:
		var a := i * 1.3 + salt
		b.lathe("plastic", at + Vector3(cos(a) * 0.10, tall - 0.42 - 0.07 * (i % 3), sin(a) * 0.10), [[0.0, 0.0], [0.05, 0.05], [0.062, 0.12], [0.03, 0.20], [0.0, 0.21]], Color("5b7a34") if i % 3 else Color("b58a2e"), 9)
	for i in 11:
		blade(b, PAPAYA, at + Vector3(0.05, tall - 0.04, 0.03), Basis(Vector3.UP, i * 2.399 + salt), Vector2(0.62, 1.15), lerpf(0.25, 1.25, i / 11.0), 0.9, Color.WHITE.darkened(0.06 * (i % 4)), 0.8)

static func coconut(b: MeshBatch, at: Vector3, tall: float, salt: int) -> void:
	var lean := Vector3(sin(salt * 1.7), 0, cos(salt * 2.3)) * tall * 0.16
	var last := at
	for i in 7:
		var t := (i + 1) / 7.0
		var next := at + Vector3(0, tall * t, 0) + lean * t * t
		b.rod("bark", last, next, lerpf(0.17, 0.10, t), Color("7f7668"), 8)
		last = next
	for i in 15:
		blade(b, PALM, last, Basis(Vector3.UP, i * 2.399 + salt), Vector2(0.95, 3.0 + 0.4 * sin(i * 1.3)), lerpf(0.0, 1.3, i / 15.0), lerpf(1.1, 1.7, i / 15.0), Color.WHITE.darkened(0.06 * (i % 5)), 1.6, 0.0, 6)

## In a clay pot, a paint tin or a halved bottle, whatever was to hand.
static func potted(b: MeshBatch, at: Vector3, salt: int, scale := 1.0) -> void:
	var tins := [Color("c9c4b4"), Color("2f6fa8"), Color("b8842c"), Color("9c3a2c"), Color("4a7a52")]
	if salt % 3 == 0:
		b.lathe("matte", at, [[0.0, 0.0], [0.10 * scale, 0.0], [0.14 * scale, 0.20 * scale], [0.155 * scale, 0.21 * scale], [0.15 * scale, 0.24 * scale], [0.12 * scale, 0.21 * scale], [0.0, 0.20 * scale]], Color("8a5238"), 12)
	else:
		b.lathe("metal" if salt % 3 == 1 else "plastic", at, [[0.095 * scale, 0.0], [0.095 * scale, 0.21 * scale], [0.085 * scale, 0.21 * scale], [0.0, 0.19 * scale]], tins[salt % 5], 12)
	var top := at + Vector3(0, 0.19 * scale, 0)
	match salt % 4:
		0: gabi(b, top, 0.55 * scale, salt, 6)
		1: tuft(b, top, 0.62 * scale, salt, SHRUB)
		2: tuft(b, top, 0.42 * scale, salt, GRASS)
		3:
			for k in 7:
				blade(b, PALM, top, Basis(Vector3.UP, k * 0.9 + salt), Vector2(0.17, 0.5) * scale, 1.25, 1.7, Color(0.85, 1.0, 0.85), 0.5, 0.0, 5)
