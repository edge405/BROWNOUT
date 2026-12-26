class_name Store
extends Node3D
## The sari-sari store and its back yard. Builds geometry, exposes the parts the night needs.

const ROOM_X := 3.2
const ROOM_Z := 5.0
const YARD_Z := 8.8
const DOOR := Vector2(1.45, 2.40)      ## Back door, x range.
const CEILING := 2.92
const GAPS: Array[Vector3] = [Vector3(-1.95, 2.86, 1.35), Vector3(-0.35, 2.86, 4.05), Vector3(2.05, 2.86, 2.45)]
const BAYS := {
	"kape": [0, 0, 0], "gatas": [0, 1, 0], "noodles": [0, 0, 1], "pancit": [0, 1, 1],
	"suka": [1, 0, 0], "toyo": [1, 1, 0], "sardinas": [1, 0, 1], "asin": [1, 1, 1],
	"kandila": [2, 0, 0], "posporo": [2, 1, 0], "sabon": [2, 0, 1], "baterya": [2, 1, 1],
}
const WOODS := ["84664a", "775a40", "8e7052", "7e6246", "6d533b"]

var town := false            ## In the barangay the yard has a gate and the back door really shuts.
var looks := TownLooks.DEFAULTS   ## Earned decoration.
var shutter: Shutter
var stock: Stock
var altar: Altar
var generator: GeneratorProp
var bulb := OmniLight3D.new()
var gaps: Array[RoofGap] = []
var radio_at := Vector3(2.55, 1.10, 0.42)
var _rng := RandomNumberGenerator.new()
var _bulb_glass: MeshInstance3D
var _served_marks: Label3D
var _fan: Node3D
var _fan_speed := 0.0

func _ready() -> void:
	_rng.seed = 5120
	_wall = Color(TownLooks.PAINT[looks.paint].wall)
	var b := MeshBatch.new()
	_shell(b)
	_charm(b)
	_counter(b)
	_shelves(b)
	_clutter(b)
	_yard(b)
	b.commit(self)
	_paper()
	if not town:
		_bodies()
	shutter = Shutter.new()
	shutter.paint = Color(TownLooks.PAINT[looks.paint].metal)
	add_child(shutter)
	stock = Stock.new()
	add_child(stock)
	altar = Altar.new()
	add_child(altar)
	altar.position = Vector3(-2.05, 1.42, 0.16)
	generator = GeneratorProp.new()
	add_child(generator)
	generator.position = Vector3(2.55, 0, 7.55)
	for i in GAPS.size():
		var g := RoofGap.new()
		add_child(g)
		g.position = GAPS[i]
		gaps.append(g)
	_lamp()

var _wall := Color("64877b")

func _wood(k := -1) -> Color:
	return Color(WOODS[_rng.randi_range(0, 4) if k < 0 else k])

func _shell(b: MeshBatch) -> void:
	b.box("lino", Vector3(0, -0.05, 2.35), Vector3(6.6, 0.1, 5.4), Color.WHITE, Basis.IDENTITY, 0.0)
	# Side walls: painted plywood over hollow blocks, with battens.
	for side: float in [-1.0, 1.0]:
		b.box("block", Vector3(side * 3.27, 0.5, 2.4), Vector3(0.14, 1.0, 5.3), Color("b9b4a8"), Basis.IDENTITY, 0.0)
		b.box("paint", Vector3(side * 3.27, 1.96, 2.4), Vector3(0.12, 1.92, 5.3), _wall, Basis.IDENTITY, 0.0)
		for i in 5:
			b.box("wood", Vector3(side * 3.19, 1.96, 0.25 + i * 1.18), Vector3(0.035, 1.92, 0.07), _wood())
	# Back wall around the door.
	b.box("paint", Vector3(-0.92, 1.46, ROOM_Z + 0.06), Vector3(4.74, 2.92, 0.12), _wall.lightened(0.05), Basis.IDENTITY, 0.0)
	b.box("paint", Vector3(2.83, 1.46, ROOM_Z + 0.06), Vector3(0.86, 2.92, 0.12), _wall.lightened(0.05), Basis.IDENTITY, 0.0)
	b.box("paint", Vector3(1.925, 2.52, ROOM_Z + 0.06), Vector3(0.96, 0.8, 0.12), _wall.lightened(0.05), Basis.IDENTITY, 0.0)
	for x: float in [DOOR.x - 0.04, DOOR.y + 0.04]:
		b.box("wood", Vector3(x, 1.07, ROOM_Z + 0.05), Vector3(0.08, 2.14, 0.19), _wood(1))
	b.box("wood", Vector3(1.925, 2.16, ROOM_Z + 0.05), Vector3(1.12, 0.09, 0.19), _wood(1))
	if not town:
		b.box("paint", Vector3(1.40, 1.05, 5.55), Vector3(0.045, 2.05, 0.90), Color("4c6e78"))
	# Front wall around the window.
	for side: float in [-1.0, 1.0]:
		b.box("paint", Vector3(side * 2.27, 1.95, -0.05), Vector3(1.96, 1.96, 0.12), _wall, Basis.IDENTITY, 0.0)
		b.box("wood", Vector3(side * 1.31, 1.66, -0.04), Vector3(0.10, 1.40, 0.20), _wood(4))
		b.box("block", Vector3(side * 2.4, 0.48, -0.30), Vector3(1.9, 0.96, 0.12), Color("a8a49a"), Basis.IDENTITY, 0.0)
	b.box("paint", Vector3(0, 2.66, -0.05), Vector3(2.72, 0.56, 0.12), _wall, Basis.IDENTITY, 0.0)
	b.box("wood", Vector3(0, 2.37, -0.04), Vector3(2.74, 0.10, 0.20), _wood(4))
	b.box("block", Vector3(0, 0.48, -0.30), Vector3(3.0, 0.96, 0.10), Color("a8a49a"), Basis.IDENTITY, 0.0)
	# Grille across the top of the opening, clear of faces and hands.
	for i in 14:
		b.rod("metal", Vector3(-1.2 + i * 0.185, 2.05, -0.09), Vector3(-1.2 + i * 0.185, 2.34, -0.09), 0.006, Color("5d5f5a"), 6)
	for y: float in [2.05, 2.19]:
		b.rod("metal", Vector3(-1.27, y, -0.09), Vector3(1.27, y, -0.09), 0.007, Color("5d5f5a"), 6)
	# GI roof on rafters. The three gaps are openings between sheets.
	for i in 7:
		b.box("wood", Vector3(0, 2.80, -0.55 + i * 0.95), Vector3(6.6, 0.12, 0.06), _wood(4))
	_roof(b, Rect2(-3.35, -1.15, 6.7, 6.35), 2.93)

## One keepsake hung inside the window frame, clear of faces, hands and the ledger.
func _charm(b: MeshBatch) -> void:
	var at := Vector3(1.12, 2.30, 0.12)
	if looks.charm != "wala":
		b.rod("metal", at, at - Vector3(0, 0.10, 0), 0.0025, Color("8a8478"), 5)
	match looks.charm:
		"rosaryo":
			for i in 27:
				var a := lerpf(-PI * 0.5, PI * 1.5, i / 27.0)
				b.lathe("matte", at + Vector3(cos(a) * 0.055, -0.21 - sin(a) * 0.10, 0), [[0.0, -0.007], [0.008, 0.0], [0.0, 0.007]], Color("5a2f1e"), 6)
			b.box("metal", at - Vector3(0, 0.37, 0), Vector3(0.012, 0.09, 0.008), Color("b89a4a"))
			b.box("metal", at - Vector3(0, 0.355, 0), Vector3(0.05, 0.012, 0.008), Color("b89a4a"))
		"parol":
			for i in 5:
				var a := TAU * i / 5.0 + PI * 0.5
				var c := at - Vector3(0, 0.27, 0)
				var tip := c + Vector3(cos(a), sin(a), 0) * 0.17
				for s: float in [-1.0, 1.0]:
					var inner := c + Vector3(cos(a + s * PI / 5.0), sin(a + s * PI / 5.0), 0) * 0.07
					b.rod("glow", inner, tip, 0.006, Color("ffb648") if i % 2 else Color("e8563f"), 5)
					b.rod("glow", inner, c + Vector3(0, 0, 0.03 * s), 0.003, Color("ffd98a"), 5)
			for s: float in [-1.0, 1.0]:
				b.rod("matte", at + Vector3(s * 0.10, -0.40, 0), at + Vector3(s * 0.11, -0.52, 0), 0.007, Color("e9dcc0"), 5)
		"kampanilya":
			b.box("wood", at - Vector3(0, 0.11, 0), Vector3(0.16, 0.014, 0.05), _wood(1))
			for i in 6:
				var x := -0.066 + i * 0.0264
				var drop := 0.16 + 0.05 * absf(sin(i * 2.1))
				b.rod("metal", at + Vector3(x, -0.11, 0), at + Vector3(x, -0.11 - drop, 0), 0.0012, Color("a8a294"), 4)
				for j in 3:
					b.lathe("plastic", at + Vector3(x, -0.13 - drop * (j + 1) / 3.0, 0), [[0.0, -0.002], [0.017, 0.0], [0.0, 0.002]], Color("ddd6c4"), 9, Basis(Vector3.RIGHT, PI * 0.5))
		"sungay":
			for i in 9:
				var x := (i - 4) * 0.006
				b.rod("matte", at + Vector3(x * 0.5, -0.12, 0), at + Vector3(x * 2.2, -0.40 - 0.03 * sin(i * 3.0), 0.01 * sin(i)), 0.005, Color("1c1512"), 5)
			b.tube("matte", at - Vector3(0, 0.13, 0), 0.018, 0.035, Color("a3281f"))

func _roof(b: MeshBatch, area: Rect2, y: float) -> void:
	const STEP := 0.45
	var nx := int(ceil(area.size.x / STEP))
	var nz := int(ceil(area.size.y / STEP))
	for i in nx:
		var run := 0
		for j in nz + 1:
			var c := Vector2(area.position.x + (i + 0.5) * STEP, area.position.y + (j + 0.5) * STEP)
			var open := j == nz
			for g in GAPS:
				if absf(g.x - c.x) < 0.26 and absf(g.z - c.y) < 0.36:
					open = true
			if open:
				if run > 0:
					var z0 := area.position.y + (j - run) * STEP
					b.box("gi", Vector3(c.x, y, z0 + run * STEP * 0.5), Vector3(STEP + 0.02, 0.012, run * STEP), Color("c3c0b8"), Basis.IDENTITY, 0.0)
				run = 0
			else:
				run += 1

func _counter(b: MeshBatch) -> void:
	# Open underneath on our side: this is the hiding place.
	for i in 4:
		b.box("wood", Vector3(0, 0.968, -0.215 + i * 0.226), Vector3(6.4, 0.075, 0.222), Color("96785a").lightened(_rng.randf() * 0.06), Basis.IDENTITY, 0.008)
	b.box("wood", Vector3(0, 0.90, 0.55), Vector3(6.4, 0.07, 0.04), _wood(4))
	for x: float in [-3.1, -1.45, 1.45, 3.1]:
		b.box("wood", Vector3(x, 0.46, 0.50), Vector3(0.09, 0.93, 0.09), _wood(4))
	for side: float in [-1.0, 1.0]:
		for i in 9:
			b.box("wood", Vector3(side * (1.55 + i * 0.187), 0.46, 0.52), Vector3(0.18, 0.86, 0.025), _wood())
	b.box("wood", Vector3(0, 0.05, 0.10), Vector3(2.7, 0.02, 0.7), _wood(2))

func _shelves(b: MeshBatch) -> void:
	for wall in 3:
		var f := shelf_frame(wall)
		for y: float in [0.38, 0.80, 1.24, 1.70, 2.12]:
			b.box("wood", f * Vector3(0, y - 0.0125, 0.0), Vector3(2.62, 0.025, 0.34), _wood(), f.basis)
			b.box("wood", f * Vector3(0, y - 0.005, 0.17), Vector3(2.62, 0.05, 0.016), _wood(1), f.basis)
		for x: float in [-1.32, 0.0, 1.32]:
			b.box("wood", f * Vector3(x, 1.10, 0.0), Vector3(0.035, 2.20, 0.35), _wood(4), f.basis)
		b.box("dark", f * Vector3(0, 1.10, -0.175), Vector3(2.62, 2.2, 0.012), Color("2b2320"), f.basis, 0.0)
		# Generic backstock above and below the sellable rows.
		for y: float in [0.38, 1.70, 2.12]:
			var x := -1.24
			while x < 1.2:
				var kind := _rng.randi_range(0, 3)
				var c := Color.from_hsv(_rng.randf(), _rng.randf_range(0.3, 0.7), _rng.randf_range(0.22, 0.55))
				var at := f * Vector3(x, y, _rng.randf_range(-0.05, 0.03))
				var n := _rng.randi_range(1, 3)
				for k in n:
					if x > -0.09 and x < 0.09 or x > 1.2:
						x += 0.09
						continue
					at = f * Vector3(x, y, _rng.randf_range(-0.04, 0.02))
					var spin := f.basis * Basis(Vector3.UP, _rng.randf_range(-0.12, 0.12))
					match kind:
						0:
							b.lathe("glass", at, [[0.036, 0.0], [0.038, 0.13], [0.015, 0.19], [0.015, 0.24], [0.0, 0.245]], c.darkened(0.45), 10)
							x += 0.088
						1:
							b.lathe("metal", at, [[0.045, 0.0], [0.045, 0.11], [0.0, 0.11]], c, 12)
							x += 0.10
						2:
							b.box("matte", at + Vector3(0, 0.09, 0), Vector3(0.12, 0.18, 0.07), c, spin, 0.003)
							x += 0.135
						3:
							b.box("matte", at + Vector3(0, 0.055, 0), Vector3(0.17, 0.11, 0.12), c.lerp(Color("a88a62"), 0.6), spin, 0.003)
							x += 0.19
				x += _rng.randf_range(0.02, 0.10)

## Local frame of a shelf unit: +X runs along the shelf, +Z faces the room.
static func shelf_frame(wall: int) -> Transform3D:
	match wall:
		0: return Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-3.0, 0, 2.95))
		1: return Transform3D(Basis(Vector3.UP, PI), Vector3(-0.35, 0, 4.80))
	return Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(3.0, 0, 2.95))

func _clutter(b: MeshBatch) -> void:
	# Candy jars and the coin tray.
	for i in 3:
		var at := Vector3(-1.12 + i * 0.19, 1.006, 0.36 - i * 0.03)
		b.lathe("glass", at, [[0.0, 0.0], [0.070, 0.0], [0.076, 0.02], [0.076, 0.15], [0.060, 0.18]], Color(["a33a56", "c79a35", "4f8a5b"][i]), 16)
		b.lathe("plastic", at, [[0.064, 0.175], [0.066, 0.205], [0.0, 0.208]], Color("b5271f"), 16)
	b.box("plastic", Vector3(1.02, 1.022, 0.30), Vector3(0.34, 0.03, 0.24), Color("2e4c46"))
	for i in 9:
		b.tube("metal", Vector3(0.92 + _rng.randf() * 0.2, 1.041 + i * 0.0006, 0.23 + _rng.randf() * 0.14), 0.013, 0.003, Color("c9a24a") if i % 2 else Color("b9bbb8"))
	# Radio.
	b.box("plastic", radio_at + Vector3(0, 0.0, 0), Vector3(0.36, 0.19, 0.10), Color("3a2a24"))
	b.box("dark", radio_at + Vector3(-0.07, 0, 0.052), Vector3(0.18, 0.14, 0.006), Color("14110f"))
	b.tube("metal", radio_at + Vector3(0.10, 0.03, 0.055), 0.022, 0.02, Color("b0a58c"), Basis(Vector3.RIGHT, PI * 0.5))
	b.rod("metal", radio_at + Vector3(0.16, 0.09, 0), radio_at + Vector3(0.30, 0.46, 0.02), 0.003, Color("a7a9a6"), 5)
	# Rice sacks, crates, a stool.
	for i in 2:
		var at := Vector3(-2.72 + i * 0.03, 0.0, 0.98 - i * 0.02)
		b.lathe("cement", at + Vector3(0, i * 0.30, 0), [[0.0, 0.0], [0.20, 0.0], [0.27, 0.05], [0.295, 0.13], [0.28, 0.23], [0.21, 0.30], [0.10, 0.325], [0.0, 0.33]], Color("cbbd95"), 18)
	for i in 3:
		b.box("plastic", Vector3(2.78, 0.14 + i * 0.27, 0.98), Vector3(0.52, 0.03, 0.36), Color("a8261f"))
		for s: float in [-1.0, 1.0]:
			b.box("plastic", Vector3(2.78, 0.20 + i * 0.27, 0.98 + s * 0.17), Vector3(0.52, 0.16, 0.02), Color("a8261f"))
			b.box("plastic", Vector3(2.78 + s * 0.25, 0.20 + i * 0.27, 0.98), Vector3(0.02, 0.16, 0.36), Color("a8261f"))
	b.lathe("plastic", Vector3(1.05, 0, 4.55), [[0.17, 0.0], [0.13, 0.42], [0.0, 0.43]], Color("2f6f9e"), 14)
	# Wiring and socket for the bulb.
	b.rod("dark", Vector3(0.15, 2.78, 1.35), Vector3(0.15, 2.42, 1.35), 0.005, Color("1a1a1a"), 5)
	b.lathe("dark", Vector3(0.15, 2.36, 1.35), [[0.022, 0.0], [0.026, 0.04], [0.012, 0.07]], Color("1f1c1a"), 10)

func _yard(b: MeshBatch) -> void:
	b.box("cement", Vector3(1.4, -0.06, 6.95), Vector3(4.4, 0.1, 3.9), Color("8d8c86"), Basis.IDENTITY, 0.0)
	b.box("gi", Vector3(-0.72, 1.05, 6.95), Vector3(0.03, 2.1, 3.9), Color("8f948f"), Basis.IDENTITY, 0.0)
	if town:
		b.box("gi", Vector3(3.52, 1.05, 7.75), Vector3(0.03, 2.1, 2.3), Color("8f948f"), Basis.IDENTITY, 0.0)
		b.box("gi", Vector3(3.52, 1.05, 5.20), Vector3(0.03, 2.1, 0.40), Color("8f948f"), Basis.IDENTITY, 0.0)
		for z: float in [5.38, 6.62]:
			b.box("wood", Vector3(3.52, 1.1, z), Vector3(0.09, 2.2, 0.08), _wood(4))
	else:
		b.box("gi", Vector3(3.52, 1.05, 6.95), Vector3(0.03, 2.1, 3.9), Color("8f948f"), Basis.IDENTITY, 0.0)
	b.box("gi", Vector3(1.4, 1.05, YARD_Z + 0.05), Vector3(4.3, 2.1, 0.03), Color("8f948f"), Basis.IDENTITY, 0.0)
	for i in 4:
		b.box("wood", Vector3(-0.66 + i * 1.38, 1.1, YARD_Z), Vector3(0.07, 2.2, 0.07), _wood(4))
	b.box("gi", Vector3(2.55, 2.12, 7.75), Vector3(1.9, 0.014, 2.0), Color("b5b2aa"), Basis(Vector3.RIGHT, 0.10), 0.0)
	b.rod("wood", Vector3(1.65, 0, 6.85), Vector3(1.65, 2.22, 6.85), 0.04, _wood(1))
	# Drum, basin, laundry line.
	b.lathe("plastic", Vector3(-0.25, 0, 8.25), [[0.27, 0.0], [0.30, 0.04], [0.30, 0.82], [0.27, 0.86], [0.27, 0.80], [0.0, 0.79]], Color("28527a"), 18)
	b.rod("dark", Vector3(-0.66, 1.9, 6.2), Vector3(1.65, 1.95, 7.6), 0.003, Color("20201f"), 4)

func _paper() -> void:
	MeshBatch.sheet(self, "bilin", Vector3(1.86, 1.70, 0.018), Vector2(0.56, 0.68))
	MeshBatch.sheet(self, "presyo", Vector3(-3.0 + 0.20, 1.62, 0.018), Vector2(0.36, 0.49))
	MeshBatch.sheet(self, "kalendaryo", Vector3(0.98 + 0.12, 1.78, 4.993), Vector2(0.42, 0.62), Basis(Vector3.UP, PI))
	MeshBatch.sheet(self, "utang", Vector3(-0.35, 2.52, 4.75), Vector2(1.1, 0.43), Basis(Vector3.UP, PI))
	MeshBatch.sheet(self, "bigas", Vector3(-2.72, 0.20, 1.275), Vector2(0.30, 0.26))
	MeshBatch.sheet(self, "sign", Vector3(0, 2.68, -0.62), Vector2(3.4, 0.42), Basis(Vector3.UP, PI))
	MeshBatch.sheet(self, "yelo", Vector3(-1.75, 1.6, -0.12), Vector2(0.5, 0.35), Basis(Vector3.UP, PI))
	MeshBatch.sheet(self, "load", Vector3(1.75, 1.6, -0.12), Vector2(0.5, 0.35), Basis(Vector3.UP, PI))
	# The listahan: who has been served tonight, written by hand.
	MeshBatch.sheet(self, "listahan", Vector3(2.62, 1.70, 0.018), Vector2(0.56, 0.68))
	_served_marks = Label3D.new()
	_served_marks.font = load("res://assets/fonts/Kalam-Bold.ttf")
	_served_marks.font_size = 44
	_served_marks.pixel_size = 0.00078
	_served_marks.modulate = Color("1f2740")
	_served_marks.outline_size = 0
	_served_marks.shaded = true
	_served_marks.double_sided = false
	_served_marks.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	_served_marks.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_served_marks.position = Vector3(2.40, 1.905, 0.022)
	add_child(_served_marks)

func write_ledger(served: Array, lost: Array) -> void:
	var lines: Array[String] = []
	for id: String in served:
		lines.append("✓ ".replace("✓", "/") + People.get_person(id).name)
	for id: String in lost:
		lines.append("x " + People.get_person(id).name)
	_served_marks.text = "\n".join(lines)
	_served_marks.offset = Vector2(0, 0)

func _lamp() -> void:
	bulb.position = Vector3(0.15, 2.28, 1.35)
	bulb.light_color = Color("ffc58a")
	bulb.omni_range = 7.0
	bulb.omni_attenuation = 1.15
	bulb.light_energy = 3.2
	bulb.shadow_enabled = true
	bulb.shadow_bias = 0.04
	bulb.light_volumetric_fog_energy = 0.6
	add_child(bulb)
	_bulb_glass = MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.036
	ball.height = 0.085
	_bulb_glass.mesh = ball
	var m := StandardMaterial3D.new()
	m.albedo_color = Color("d8c9a8")
	m.emission_enabled = true
	m.emission = Color("ffcf8e")
	m.roughness = 0.1
	_bulb_glass.material_override = m
	_bulb_glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_bulb_glass)
	_bulb_glass.position = Vector3(0.15, 2.325, 1.35)
	# Wall fan above the radio.
	_fan = Node3D.new()
	add_child(_fan)
	_fan.position = Vector3(3.02, 2.32, 0.75)
	_fan.rotation = Vector3(0.2, -PI * 0.38, 0)
	var fb := MeshBatch.new()
	for i in 3:
		fb.box("plastic", Basis(Vector3.BACK, TAU * i / 3.0) * Vector3(0, 0.085, 0), Vector3(0.075, 0.15, 0.006), Color("6fa3b5"), Basis(Vector3.BACK, TAU * i / 3.0) * Basis(Vector3.UP, 0.35), 0.002)
	fb.tube("plastic", Vector3.ZERO, 0.03, 0.05, Color("d7d2c2"), Basis(Vector3.RIGHT, PI * 0.5))
	fb.commit(_fan, false)

func set_bulb(level: float) -> void:
	bulb.light_energy = 3.2 * level
	bulb.visible = level > 0.01
	(_bulb_glass.material_override as StandardMaterial3D).emission_energy_multiplier = 5.0 * level

func set_fan(on: bool) -> void:
	_fan_speed = 1.0 if on else 0.0

var _fan_now := 0.0
func _process(delta: float) -> void:
	_fan_now = move_toward(_fan_now, _fan_speed, delta * 0.35)
	_fan.get_child(0).get_parent().rotate_object_local(Vector3.BACK, _fan_now * 22.0 * delta)

func _bodies() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = 1
	body.collision_mask = 0
	add_child(body)
	var solids := [
		[Vector3(0, -0.05, 4), Vector3(12, 0.1, 14)],
		[Vector3(-3.27, 1.5, 2.4), Vector3(0.14, 3, 5.6)], [Vector3(3.27, 1.5, 2.4), Vector3(0.14, 3, 5.6)],
		[Vector3(-0.92, 1.5, 5.06), Vector3(4.74, 3, 0.12)], [Vector3(2.83, 1.5, 5.06), Vector3(0.86, 3, 0.12)], [Vector3(1.925, 2.55, 5.06), Vector3(1.0, 0.8, 0.12)],
		[Vector3(0, 0.968, 0.12), Vector3(6.4, 0.075, 0.90)], [Vector3(0, 0.48, -0.30), Vector3(6.4, 0.96, 0.12)],
		[Vector3(-2.3, 0.48, 0.30), Vector3(1.7, 0.96, 0.55)], [Vector3(2.3, 0.48, 0.30), Vector3(1.7, 0.96, 0.55)],
		[Vector3(-2.27, 1.95, -0.05), Vector3(1.96, 1.96, 0.12)], [Vector3(2.27, 1.95, -0.05), Vector3(1.96, 1.96, 0.12)],
		[Vector3(-3.0, 1.1, 2.95), Vector3(0.36, 2.2, 2.66)], [Vector3(3.0, 1.1, 2.95), Vector3(0.36, 2.2, 2.66)], [Vector3(-0.35, 1.1, 4.80), Vector3(2.66, 2.2, 0.36)],
		[Vector3(-2.72, 0.4, 0.98), Vector3(0.6, 0.8, 0.6)], [Vector3(2.78, 0.45, 0.98), Vector3(0.55, 0.9, 0.4)],
		[Vector3(-0.72, 1.5, 6.95), Vector3(0.1, 3, 4)], [Vector3(3.52, 1.5, 6.95), Vector3(0.1, 3, 4)], [Vector3(1.4, 1.5, 8.85), Vector3(4.4, 3, 0.1)],
		[Vector3(1.40, 1.05, 5.55), Vector3(0.06, 2.1, 0.9)], [Vector3(2.55, 0.4, 7.60), Vector3(0.85, 0.8, 0.6)], [Vector3(-0.25, 0.4, 8.25), Vector3(0.6, 0.9, 0.6)],
	]
	for s: Array in solids:
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = s[1]
		shape.shape = box
		shape.position = s[0]
		body.add_child(shape)
