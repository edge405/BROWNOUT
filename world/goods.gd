class_name Goods
extends RefCounted
## Packages printed on the shared goods sheet: hanging sachets, bags, tins, cartons and bottles.
## Dressing only. What a customer can buy lives in Stock.

const COLS := 8
const ROWS := 6
const NAMES := ["gugo", "lunti", "rosas", "niyog", "barako", "tsoko", "dalandan", "mangga", "bula", "kislap", "linis", "ngiti", "sinigang", "adobo", "gata", "gatas",
	"kropek", "mais", "balat", "mani", "kornik", "hipon", "kulot", "ube", "karne", "tuna", "kondensada", "makerel", "pate", "gawgaw", "harina", "gatas_kahon",
	"patis", "ketsup", "mantika", "kola", "soda", "alkohol", "pamahid", "pospas", "p1", "p3", "p5", "p28", "foil", "lola", "lolo", "mag_anak"]
const SHAMPOO := ["gugo", "lunti", "rosas", "niyog", "linis"]
const DRINKS := ["barako", "tsoko", "dalandan", "mangga", "gatas"]
const WASH := ["bula", "kislap", "linis", "ngiti"]
const COOKING := ["sinigang", "adobo", "gata", "pospas"]
const SNACKS := ["kropek", "mais", "balat", "mani", "kornik", "hipon", "kulot", "ube"]
const TINS := ["karne", "tuna", "kondensada", "makerel", "pate"]
const CARTONS := ["gawgaw", "harina", "gatas_kahon"]
const BOTTLES := {patis = "6a3512", ketsup = "8f1a12", mantika = "c9a13a", kola = "2a120c", soda = "c9641c", alkohol = "b9cdd2", pamahid = "2c5a35"}

static func cell(id: String) -> Rect2:
	var i := NAMES.find(id)
	assert(i >= 0, "No such package: " + id)
	return Rect2(Vector2(i % COLS, i / COLS) / Vector2(COLS, ROWS), Vector2(1.0 / COLS, 1.0 / ROWS)).grow(-0.0012)

## A puffed bag or sachet, centred on `at`, front towards the basis' +Z.
static func packet(b: MeshBatch, id: String, at: Vector3, size: Vector3, turn := Basis.IDENTITY, detail := 4, tint := Color.WHITE) -> void:
	for side: float in [1.0, -1.0]:
		var rows: Array[PackedVector3Array] = []
		for j in detail + 1:
			var row := PackedVector3Array()
			var v := float(j) / detail
			for i in detail + 1:
				var u := float(i) / detail
				var puff := pow(sin(u * PI), 0.6) * pow(sin(v * PI), 0.5) * size.z * 0.5
				row.append(at + turn * Vector3((u - 0.5) * size.x * side, (0.5 - v) * size.y, (puff + 0.0006) * side))
			rows.append(row)
		b.patch("goods", rows, cell(id if side > 0.0 else "foil"), tint)

## Tear-off sachets hung from a wire, each folded a little against the next.
static func strip(b: MeshBatch, id: String, top: Vector3, count: int, turn := Basis.IDENTITY, wide := 0.066, sway := 0.0) -> void:
	var tall := wide * 1.33
	var hang := top
	for i in count:
		var bend := turn * Basis(Vector3.RIGHT, sway + 0.10 * sin(i * 2.4 + top.x * 9.0))
		packet(b, id, hang - bend.y * tall * 0.5, Vector3(wide, tall * 0.985, wide * 0.17), bend, 3)
		hang -= bend.y * tall

## Bags clipped one below another on a length of straw twine.
static func garland(b: MeshBatch, ids: Array, top: Vector3, turn: Basis, rng: RandomNumberGenerator, wide := 0.165) -> void:
	var step := wide * 1.02
	b.rod("matte", top, top - Vector3(0, step * ids.size() + 0.05, 0), 0.0022, Color("b5483a"), 5)
	for i in ids.size():
		var at := top - Vector3(0, 0.10 + i * step, 0)
		var lean := turn * Basis(Vector3.BACK, rng.randf_range(-0.16, 0.16)) * Basis(Vector3.RIGHT, rng.randf_range(-0.16, 0.02))
		packet(b, ids[i], at - lean.y * wide * 0.55 + turn.z * 0.03, Vector3(wide, wide * 1.33, wide * 0.34), lean, 5)
		b.box("plastic", at + turn.z * 0.022, Vector3(0.012, 0.045, 0.016), Color("3f7fae") if i % 2 else Color("d8b23a"), turn, 0.002)

## Sampaguita, or its plastic cousin, on a mirror or a frame.
static func garland_beads(b: MeshBatch, top: Vector3, drop: float) -> void:
	for i in 13:
		var a := PI * i / 12.0
		b.lathe("matte", top + Vector3(0, -sin(a) * drop, cos(a) * 0.05), [[0.0, -0.010], [0.011, 0.0], [0.0, 0.010]], Color("eee9d8"), 6)

static func tin(b: MeshBatch, id: String, at: Vector3, radius: float, high: float, tint := Color.WHITE) -> void:
	b.lathe("metal", at, [[radius, 0.0], [radius * 1.03, 0.004], [radius * 0.97, 0.009]], Color("b9bcb8"), 14)
	b.lathe("metal", at, [[radius * 0.97, high - 0.009], [radius * 1.03, high - 0.004], [radius * 0.96, high], [radius * 0.93, high - 0.005], [0.0, high - 0.005]], Color("b9bcb8"), 14)
	_wrap(b, id, at, radius, 0.006, high - 0.006, tint)

## Paper label around a round thing, printed twice so a word always faces out.
static func _wrap(b: MeshBatch, id: String, at: Vector3, radius: float, low: float, high: float, tint: Color) -> void:
	for half in 2:
		var top := PackedVector3Array()
		var foot := PackedVector3Array()
		for i in 9:
			var a := PI * (i / 8.0 + half) - PI * 0.5
			var out := Vector3(sin(a), 0, cos(a)) * radius
			top.append(at + out + Vector3(0, high, 0))
			foot.append(at + out + Vector3(0, low, 0))
		b.patch("goods", [top, foot], cell(id), tint)

static func carton(b: MeshBatch, id: String, at: Vector3, size: Vector3, turn := Basis.IDENTITY, tint := Color.WHITE) -> void:
	b.box("matte", at + Vector3(0, size.y * 0.5, 0), size, Color("d9d0b8"), turn, 0.002)
	for k in 4:
		var face := turn * Basis(Vector3.UP, k * PI * 0.5)
		var w := (size.x if k % 2 == 0 else size.z) * 0.5 - 0.001
		var d := (size.z if k % 2 == 0 else size.x) * 0.5 + 0.0006
		var row := func(y: float) -> PackedVector3Array: return PackedVector3Array([at + face * Vector3(-w, y, d), at + face * Vector3(w, y, d)])
		b.patch("goods", [row.call(size.y - 0.001), row.call(0.001)], cell(id), tint)

static func bottle(b: MeshBatch, id: String, at: Vector3, radius: float, high: float, tint := Color.WHITE) -> void:
	b.lathe("glass", at, [[radius * 0.9, 0.0], [radius, 0.01], [radius, high * 0.58], [radius * 0.42, high * 0.78], [radius * 0.38, high * 0.93]], Color(BOTTLES[id]), 12)
	b.lathe("metal", at, [[radius * 0.46, high * 0.92], [radius * 0.46, high * 0.995], [0.0, high]], Color("b8322a") if id != "kola" else Color("c9b45a"), 10)
	_wrap(b, id, at, radius + 0.0008, high * 0.12, high * 0.50, tint)

## Fills part of a shelf with one product and returns the width used. `f` is the shelf frame.
static func facing(b: MeshBatch, f: Transform3D, at: Vector3, room: float, head: float, rng: RandomNumberGenerator) -> float:
	var kind := rng.randi_range(0, 3)
	var pick := func(from: Array) -> String: return from[rng.randi() % from.size()]
	# Older stock sits deeper in the shade of the shelf, so the rows customers buy from stay the bright ones.
	var tint := Color.WHITE * rng.randf_range(0.62, 0.86)
	tint.a = 1.0
	var gap := rng.randf_range(0.02, 0.06)
	var step := [0.098, 0.150, 0.082, 0.158][kind] as float
	var n := mini(rng.randi_range(3, 5), int(room / step))
	if n <= 0:
		return room + 0.01
	var id: String = pick.call([TINS, CARTONS, BOTTLES.keys(), SNACKS][kind])
	for i in n:
		for deep in 2:
			var p := at + Vector3((i + 0.5) * step, 0, 0.055 - deep * 0.115 + rng.randf_range(-0.012, 0.012))
			var spin := f.basis * Basis(Vector3.UP, rng.randf_range(-0.14, 0.14))
			match kind:
				0:
					for up in (2 if (i + deep) % 4 != 3 else 1):
						tin(b, id, f * (p + Vector3(0, up * 0.108, 0)), 0.045, 0.106, tint)
				1:
					carton(b, id, f * p, Vector3(0.135, 0.205, 0.07), spin, tint)
				2:
					bottle(b, id, f * p, 0.037, minf(head - 0.05, 0.26), tint)
				3:
					packet(b, id, f * (p + Vector3(0, 0.098, 0)), Vector3(0.15, 0.20, 0.06), spin * Basis(Vector3.RIGHT, -0.12), 4, tint)
	return n * step + gap
