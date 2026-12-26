class_name Homes
extends RefCounted
## The eight homes of the lane. Each is told apart by its outline, its walls and what its people leave outside, so a
## player learns the road by its houses. Works in a local frame: origin at the middle of the front wall, +Z to the road.
## Things in front of a wall stay within 0.4 m of it, where nobody can walk.

const LOOK := {
	"berto": {roof = "shed", window = "grille", trim = "6b5a48", glow = 2},
	"nena": {roof = "gable", window = "jalousie", trim = "d9cfae", glow = 1},
	"dado": {roof = "nipa", window = "prop", trim = "7d6238", glow = 2},
	"ising": {roof = "upper", window = "jalousie", trim = "4a3428", glow = 0},
	"tess": {roof = "flat", window = "grille", trim = "efe6d2", glow = 1},
	"joy": {roof = "gable", window = "grille", trim = "dfe6e4", glow = 3},
	"boyet": {roof = "patch", window = "prop", trim = "5b4a3c", glow = 2},
	"kap": {roof = "hip", window = "jalousie", trim = "ece2c6", glow = 0},
}

var b: MeshBatch
var t: Transform3D          ## Local to world.
var wide: float
var deep: float
var tall: float
var tint: Color
var trim: Color
var look: Dictionary
var salt: int
var id: String
var door_x := 0.0
var panes: Array = []       ## [centre, size, basis, picture] for the scene to light.

func _init(batch: MeshBatch, h: Dictionary, i: int) -> void:
	b = batch
	salt = i
	id = h.id
	look = LOOK[h.id]
	var r: Rect2 = h.rect
	var f: float = h.face
	wide = r.size.x
	deep = r.size.y
	tall = 2.75 + (i * 37 % 10) * 0.06
	tint = Color(h.tint)
	trim = Color(look.trim)
	t = Transform3D(Basis(Vector3(f, 0, 0), Vector3.UP, Vector3(0, 0, f)), Vector3(r.get_center().x, 0, r.get_center().y + f * deep * 0.5))
	var door: float = (h.door.x - r.get_center().x) * f
	door_x = door
	call("_walls_" + h.id)
	call("_roof_" + look.roof)
	_door(door)
	for side: float in [-1.0, 1.0]:
		var x: float = door + side * 1.9
		if absf(x) < wide * 0.5 - 0.7:
			call("_window_" + look.window, x)
	call("_life_" + h.id, door)

## Lights the windows. Returns [mesh, house, material] for each, to hand to keep_lights().
func light(parent: Node3D) -> Array:
	var out: Array = []
	for p: Array in panes:
		var glow := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = p[1]
		glow.mesh = q
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/pane.gdshader")
		m.set_shader_parameter("sheet", load("res://assets/textures/panes.png"))
		m.set_shader_parameter("cell", float(p[3]))
		m.set_shader_parameter("seed", salt * 1.7 + out.size() * 0.61)
		glow.material_override = m
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(glow)
		glow.transform = Transform3D(p[2], p[0])
		out.append([glow, salt, m])
	return out

## In a brownout some houses keep a candle and the rest go dark. One home owns a television.
static func keep_lights(windows: Array, grid: bool) -> void:
	if not windows.is_empty() and windows[0][0].get_meta("grid", -1) != int(grid):
		windows[0][0].set_meta("grid", int(grid))
		_mirror(windows, grid)
	for w: Array in windows:
		w[0].visible = grid or w[1] % 3 != 1
		w[2].set_shader_parameter("power", 1.0 if grid else 0.55)
		w[2].set_shader_parameter("screen", 1.0 if grid and w[1] == 5 else 0.0)

## Tells the puddles which windows are lit.
static func _mirror(windows: Array, grid: bool) -> void:
	var at := PackedVector4Array()
	var glow := PackedVector4Array()
	for w: Array in windows:
		if at.size() == 24 or not grid and w[1] % 3 == 1 or absf(w[0].position.z + 4.6) > 7.0:
			continue
		var size: Vector2 = (w[0].mesh as QuadMesh).size * 0.5
		var c: Color = [Color(1.0, 0.70, 0.36), Color(0.95, 0.42, 0.20), Color(1.0, 0.74, 0.42), Color(0.55, 0.58, 0.26)][int(w[2].get_shader_parameter("cell"))]
		c = Color(0.30, 0.42, 0.60) if grid and w[1] == 5 else (c if grid else c * 0.35)
		var p: Vector3 = w[0].position
		at.append(Vector4(p.x, p.y, p.z, size.x * signf(w[0].basis.z.z)))
		glow.append(Vector4(c.r, c.g, c.b, size.y))
	var road := Materials.surface("asphalt") as ShaderMaterial
	road.set_shader_parameter("panes", at.size())
	at.resize(24)
	glow.resize(24)
	road.set_shader_parameter("pane_at", at)
	road.set_shader_parameter("pane_glow", glow)

# --- drawing in the local frame

func bx(m: String, at: Vector3, size: Vector3, color: Color, tilt := Basis.IDENTITY, bevel := 0.006) -> void:
	b.box(m, t * at, size, color, t.basis * tilt, bevel)

func rod(m: String, a: Vector3, c: Vector3, r: float, color: Color, n := 6) -> void:
	b.rod(m, t * a, t * c, r, color, n)

func turned(m: String, at: Vector3, profile: Array, color: Color, tilt := Basis.IDENTITY, n := 14) -> void:
	b.lathe(m, t * at, profile, color, n, t.basis * tilt)

func plate(m: String, p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, color: Color) -> void:
	b.plate(m, t * p0, t * p1, t * p2, t * p3, color, Vector2(salt * 0.37, salt * 0.21))

## The box of the house: hollow blocks below, `m` above.
func shell(m: String, base := 1.0, high := 0.0) -> void:
	high = tall if high == 0.0 else high
	bx("block", Vector3(0, base * 0.5, -deep * 0.5), Vector3(wide, base, deep), tint.darkened(0.14), Basis.IDENTITY, 0.0)
	bx(m, Vector3(0, (base + high) * 0.5, -deep * 0.5), Vector3(wide - 0.05, high - base, deep - 0.05), tint, Basis.IDENTITY, 0.0)

# --- walls

func _walls_berto() -> void:
	# Never plastered, one row short of finished.
	bx("block", Vector3(0, tall * 0.5, -deep * 0.5), Vector3(wide, tall, deep), tint, Basis.IDENTITY, 0.0)
	for x: float in [-wide * 0.5 + 0.12, wide * 0.5 - 0.12]:
		bx("cement", Vector3(x, tall * 0.5 + 0.1, -0.02), Vector3(0.26, tall + 0.2, 0.16), Color("85827a"))

func _walls_nena() -> void:
	shell("paint")
	bx("paint", Vector3(0, 1.03, 0.0), Vector3(wide + 0.02, 0.08, 0.05), trim)
	for x: float in [-wide * 0.5 + 0.10, wide * 0.5 - 0.10]:
		bx("paint", Vector3(x, tall * 0.5, 0.0), Vector3(0.22, tall, 0.06), trim)

func _walls_dado() -> void:
	bx("block", Vector3(0, 0.25, -deep * 0.5), Vector3(wide, 0.5, deep), tint.darkened(0.3), Basis.IDENTITY, 0.0)
	bx("sawali", Vector3(0, tall * 0.5 + 0.25, -deep * 0.5), Vector3(wide - 0.05, tall - 0.5, deep - 0.05), Color("c9b896"), Basis.IDENTITY, 0.0)
	var n := 6
	for i in n + 1:   # bamboo over the seams
		rod("wood", Vector3(-wide * 0.5 + wide * i / n, 0.45, 0.0), Vector3(-wide * 0.5 + wide * i / n, tall, 0.0), 0.035, Color("b59a5e"), 8)
	for y: float in [0.52, 1.0, tall - 0.12]:
		rod("wood", Vector3(-wide * 0.5, y, 0.015), Vector3(wide * 0.5, y, 0.015), 0.028, Color("a68b52"), 8)

func _walls_ising() -> void:
	shell("block", 1.0, 2.5)
	# The upper floor leans out over the road on its beams.
	bx("wood", Vector3(0, 3.55, -deep * 0.5 + 0.20), Vector3(wide + 0.1, 1.95, deep + 0.42), Color("6f5542"), Basis.IDENTITY, 0.0)
	for i in 9:
		bx("wood", Vector3(-wide * 0.5 + 0.3 + i * (wide - 0.6) / 8.0, 2.50, 0.20), Vector3(0.10, 0.14, 0.55), trim)
	bx("wood", Vector3(0, 2.62, 0.43), Vector3(wide + 0.14, 0.14, 0.05), trim)
	for k in 3:
		var x := (k - 1) * wide * 0.31
		bx("wood", Vector3(x, 3.62, 0.425), Vector3(1.86, 1.12, 0.05), trim)
		panes.append([t * Vector3(x, 3.62, 0.458), Vector2(1.70, 0.96), t.basis, 2 if k == 1 else 0])
		for i in 7:
			for j in 4:   # capiz, a few panes gone
				if (i * 5 + j * 3 + k) % 11:
					bx("glass", Vector3(x - 0.72 + i * 0.24, 3.26 + j * 0.24, 0.470), Vector3(0.185, 0.185, 0.008), Color("8c887a") if (i + j) % 3 else Color("a39d8b"), Basis.IDENTITY, 0.0)
		bx("wood", Vector3(x, 2.98, 0.47), Vector3(1.95, 0.05, 0.12), trim)

func _walls_tess() -> void:
	shell("paint", 0.6, tall + 0.1)
	for i in 3:
		bx("paint", Vector3(0, 0.80 + i * 0.12, 0.0), Vector3(wide, 0.035, 0.03), trim.darkened(0.2))

func _walls_joy() -> void:
	shell("paint", 0.45)
	# Washed stone to the sill, the way nurses' first remittances get spent.
	for i in 12:
		for j in 3:
			bx("cement", Vector3(-wide * 0.5 + (i + 0.5) * wide / 12.0, 0.17 + j * 0.31, 0.008), Vector3(wide / 12.0 - 0.02, 0.29, 0.03), Color("a7a59c").darkened(0.12 * absf(sin(i * 2.3 + j * 4.1))), Basis.IDENTITY, 0.006)

func _walls_boyet() -> void:
	bx("block", Vector3(0, 0.4, -deep * 0.5), Vector3(wide, 0.8, deep), tint.darkened(0.2), Basis.IDENTITY, 0.0)
	bx("wood", Vector3(0, 0.8 + (tall - 0.8) * 0.5, -deep * 0.5), Vector3(wide - 0.06, tall - 0.8, deep - 0.06), Color("6d5a48"), Basis.IDENTITY, 0.0)
	# Patched with whatever turned up: iron, doors, an old campaign board.
	var x := -wide * 0.5
	for i in 12:
		var w: float = [0.62, 0.48, 0.70, 0.44, 0.58][i % 5]
		w = minf(w, wide * 0.5 - x)
		if w < 0.05: break
		var m: String = ["wood", "gi", "wood", "paint", "gi"][i % 5]
		var c: Color = [Color("84705a"), Color("8f9a94"), Color("5f6f74"), Color("a34f3a"), Color("8a6c54")][i % 5]
		var low := 0.78 + 0.05 * sin(i * 3.1)
		plate(m, Vector3(x, tall + 0.02 * sin(i), 0.012 + 0.012 * (i % 2)), Vector3(x + w + 0.04, tall, 0.012 + 0.012 * (i % 2)), Vector3(x + w + 0.04, low, 0.012 + 0.012 * (i % 2)), Vector3(x, low, 0.012 + 0.012 * (i % 2)), c)
		x += w

func _walls_kap() -> void:
	shell("paint", 0.35, tall + 0.35)
	for x: float in [-wide * 0.5 + 0.18, door_x - 0.92, door_x + 0.92, wide * 0.5 - 0.18]:
		turned("paint", Vector3(x, 0, 0.16), [[0.20, 0.0], [0.20, 0.14], [0.145, 0.20], [0.135, tall + 0.10], [0.20, tall + 0.18], [0.20, tall + 0.34]], trim)
	bx("paint", Vector3(0, tall + 0.30, 0.16), Vector3(wide + 0.1, 0.16, 0.46), trim)

# --- roofs

func _iron(p0: Vector3, p1: Vector3, p2: Vector3, p3: Vector3, color: Color) -> void:
	plate("gi", p0, p1, p2, p3, color)

func _roof_gable() -> void:
	var rise := 1.15
	var top := tall + rise
	var over := 0.45
	var eave := 0.55
	var drop := rise * eave / (deep * 0.5)
	var mid := -deep * 0.5
	var iron := Color("9a8f84").lerp(Color("8a5a44"), 0.2 * (salt % 4))
	var x := wide * 0.5 + over
	_iron(Vector3(-x, top + 0.05, mid), Vector3(x, top + 0.05, mid), Vector3(x, tall - drop + 0.05, eave), Vector3(-x, tall - drop + 0.05, eave), iron)
	_iron(Vector3(x, top + 0.05, mid), Vector3(-x, top + 0.05, mid), Vector3(-x, tall - drop + 0.05, -deep - eave), Vector3(x, tall - drop + 0.05, -deep - eave), iron)
	bx("gi", Vector3(0, top + 0.06, mid), Vector3(x * 2.0, 0.05, 0.30), Color("76736c"))
	for s: float in [-1.0, 1.0]:
		plate("paint", Vector3(s * (wide * 0.5 - 0.04), top, mid - 0.02), Vector3(s * (wide * 0.5 - 0.04), top, mid + 0.02), Vector3(s * (wide * 0.5 - 0.04), tall - 0.02, 0.0), Vector3(s * (wide * 0.5 - 0.04), tall - 0.02, -deep), tint.darkened(0.08))
		bx("wood", Vector3(s * x, tall + rise * 0.5 - drop * 0.5 + 0.02, mid * 0.5 + eave * 0.5), Vector3(0.03, 0.16, Vector2(deep * 0.5 + eave, rise + drop).length()), trim, Basis(Vector3.RIGHT, atan2(rise + drop, deep * 0.5 + eave)))
	bx("wood", Vector3(0, tall - drop + 0.0, eave - 0.02), Vector3(x * 2.0, 0.14, 0.03), trim)

func _roof_shed() -> void:
	# One slope to the back. Tyres and stones keep it on when the wind comes.
	var front := tall + 0.75
	var back := tall + 0.10
	var x := wide * 0.5 + 0.40
	bx("wood", Vector3(0, tall + 0.36, -0.03), Vector3(wide - 0.1, 0.74, 0.05), Color("5f4c3c"), Basis.IDENTITY, 0.0)
	for s: float in [-1.0, 1.0]:
		plate("wood", Vector3(s * wide * 0.495, front, 0), Vector3(s * wide * 0.495, back, -deep), Vector3(s * wide * 0.495, tall, -deep), Vector3(s * wide * 0.495, tall, 0), Color("5f4c3c"))
	_iron(Vector3(-x, back - 0.02, -deep - 0.35), Vector3(x, back - 0.02, -deep - 0.35), Vector3(x, front + 0.08, 0.75), Vector3(-x, front + 0.08, 0.75), Color("8a7468"))
	for p: Vector2 in [Vector2(-1.9, -0.5), Vector2(0.7, -0.2), Vector2(2.2, -1.4)]:
		_tire(Vector3(p.x, front + 0.12 + p.y * 0.11, p.y), Basis(Vector3.RIGHT, 0.11))
	for i in 5:
		bx("block", Vector3(-2.4 + i * 1.15, front + 0.10, 0.45), Vector3(0.36, 0.16, 0.15), Color("8a867c"), Basis(Vector3.UP, 0.3 * sin(i * 2.0)))
	for x2: float in [-wide * 0.5 + 0.12, wide * 0.5 - 0.12]:   # rods waiting for a second floor
		for k in 3:
			rod("metal", Vector3(x2 + (k - 1) * 0.06, tall, -0.02), Vector3(x2 + (k - 1) * 0.09, tall + 1.35 + 0.1 * k, 0.02), 0.009, Color("6a4030"), 5)

func _roof_nipa() -> void:
	var rise := 2.1
	var mid := -deep * 0.5
	var eave := 0.70
	for s: float in [1.0, -1.0]:
		var n := 7
		for i in n:   # overlapping courses, shaggy at the lip
			var a := float(i) / n
			var c := float(i + 1) / n + 0.05
			var top := Vector3(0, tall + rise * (1.0 - a) + 0.12, mid + s * (deep * 0.5 + eave) * a)
			var low := Vector3(0, tall + rise * (1.0 - c) + 0.17, mid + s * (deep * 0.5 + eave) * c)
			var x0 := wide * 0.5 + 0.55 - 0.10 * (1.0 - a)
			var rows: Array[PackedVector3Array] = [PackedVector3Array(), PackedVector3Array()]
			for k in 25:
				var u := k / 24.0
				rows[0].append(t * (top + Vector3(lerpf(-x0, x0, u) * s, 0, 0)))
				rows[1].append(t * (low + Vector3(lerpf(-x0, x0, u) * s, 0.03 * sin(k * 2.7 + i), s * 0.05 * sin(k * 4.3 + i * 2.0))))
			b.patch("nipa", rows, Rect2(0.13 * i, 0.25 * i, wide / 1.4, 0.25), Color("b5a68c").darkened(0.10 * absf(sin(i * 2.0))))
		plate("nipa", Vector3(-wide * 0.5 - 0.5, tall + 0.05, mid + s * (deep * 0.5 + eave - 0.05)), Vector3(wide * 0.5 + 0.5, tall + 0.05, mid + s * (deep * 0.5 + eave - 0.05)), Vector3(wide * 0.5 + 0.5, tall + rise, mid), Vector3(-wide * 0.5 - 0.5, tall + rise, mid), Color("4f463a"))
		plate("sawali", Vector3(s * wide * 0.49, tall + rise, mid - 0.02), Vector3(s * wide * 0.49, tall + rise, mid + 0.02), Vector3(s * wide * 0.49, tall - 0.02, 0), Vector3(s * wide * 0.49, tall - 0.02, -deep), Color("a89878"))
	rod("nipa", Vector3(-wide * 0.5 - 0.45, tall + rise + 0.12, mid), Vector3(wide * 0.5 + 0.45, tall + rise + 0.12, mid), 0.13, Color("9a8c74"), 9)
	for x: float in [-wide * 0.5 - 0.1, wide * 0.5 + 0.1]:
		rod("wood", Vector3(x, 0, 0.36), Vector3(x, tall + 0.2, 0.36), 0.05, Color("b59a5e"), 9)

func _roof_upper() -> void:
	tall = 4.5
	_roof_gable()
	tall = 2.5

func _roof_flat() -> void:
	bx("cement", Vector3(0, tall + 0.16, -deep * 0.5 + 0.15), Vector3(wide + 0.3, 0.16, deep + 0.6), Color("9d968c"))
	for x: float in [-1.0, 1.0]:
		bx("paint", Vector3(x * (wide * 0.5 + 0.06), tall + 0.55, -deep * 0.5), Vector3(0.12, 0.66, deep), tint)
	for i in 19:   # concrete balusters
		turned("cement", Vector3(-wide * 0.5 + 0.2 + i * (wide - 0.4) / 18.0, tall + 0.24, 0.30), [[0.045, 0.0], [0.03, 0.08], [0.062, 0.24], [0.03, 0.42], [0.045, 0.50]], Color("d8d0bd"), Basis.IDENTITY, 8)
	bx("cement", Vector3(0, tall + 0.79, 0.30), Vector3(wide + 0.2, 0.09, 0.16), Color("d8d0bd"))
	turned("metal", Vector3(1.4, tall + 0.24, -2.6), [[0.55, 0.0], [0.55, 1.15], [0.1, 1.35], [0.0, 1.36]], Color("9aa0a0"), Basis.IDENTITY, 18)
	turned("metal", Vector3(-1.9, tall + 0.95, -0.8), [[0.0, 0.0], [0.25, 0.04], [0.45, 0.17], [0.46, 0.17], [0.25, 0.02], [0.0, -0.02]], Color("b3b7b5"), Basis(Vector3.RIGHT, 0.9), 18)
	rod("metal", Vector3(-1.9, tall + 0.24, -0.8), Vector3(-1.9, tall + 0.95, -0.8), 0.03, Color("8d908d"))

func _roof_patch() -> void:
	# No two sheets match, and one has slipped.
	var x := -wide * 0.5 - 0.35
	var i := 0
	while x < wide * 0.5 + 0.3:
		var c: Color = [Color("9a8f84"), Color("8a4f38"), Color("6d7f86"), Color("a39c90"), Color("7a5a48")][i % 5]
		var slip := 0.35 if i == 4 else 0.08 * sin(i * 2.7)
		var lift := 0.012 * (i % 2)
		_iron(Vector3(x, tall + 0.95 + lift, -deep * 0.55), Vector3(x + 0.95, tall + 0.95 + lift, -deep * 0.55), Vector3(x + 0.95 + slip * 0.3, tall + 0.02 + lift, 0.55 + slip), Vector3(x + slip * 0.3, tall + 0.02 + lift, 0.55 + slip), c)
		_iron(Vector3(x + 0.95, tall + 0.95 + lift, -deep * 0.55), Vector3(x, tall + 0.95 + lift, -deep * 0.55), Vector3(x, tall + 0.02 + lift, -deep - 0.4), Vector3(x + 0.95, tall + 0.02 + lift, -deep - 0.4), c.darkened(0.1))
		x += 0.86
		i += 1
	for s: float in [-1.0, 1.0]:
		plate("wood", Vector3(s * wide * 0.49, tall + 0.95, -deep * 0.55 - 0.02), Vector3(s * wide * 0.49, tall + 0.95, -deep * 0.55 + 0.02), Vector3(s * wide * 0.49, tall - 0.02, 0), Vector3(s * wide * 0.49, tall - 0.02, -deep), Color("5f5040"))
	_tire(Vector3(-1.6, tall + 0.42, -0.9), Basis(Vector3.RIGHT, 0.24))
	bx("block", Vector3(0.9, tall + 0.36, -0.7), Vector3(0.36, 0.16, 0.16), Color("8a867c"), Basis(Vector3.RIGHT, 0.24))
	# Blue tarpaulin over the worst of it.
	var rows: Array[PackedVector3Array] = []
	for j in 6:
		var row := PackedVector3Array()
		for k in 9:
			var v := j / 5.0
			row.append(t * Vector3(0.9 + k * 0.24, lerpf(tall + 0.86, tall + 0.10, v) + 0.03 * sin(k * 1.9 + j * 2.3), lerpf(-deep * 0.5, 0.42, v) + 0.03 * sin(k * 1.3)))
		rows.append(row)
	b.patch("plastic", rows, Rect2(0, 0, 1, 1), Color("2c5f9a"))

func _roof_hip() -> void:
	var y := tall + 0.38
	var top := y + 1.55
	var x := wide * 0.5 + 0.6
	var z0 := 0.75
	var z1 := -deep - 0.6
	var r0 := Vector3(0, top, -deep * 0.5 + 0.9)
	var r1 := Vector3(0, top, -deep * 0.5 - 0.9)
	var red := Color("8f4a38")
	_iron(r0 + Vector3(-0.02, 0, 0), r0 + Vector3(0.02, 0, 0), Vector3(x, y, z0), Vector3(-x, y, z0), red)
	_iron(r1 + Vector3(0.02, 0, 0), r1 + Vector3(-0.02, 0, 0), Vector3(-x, y, z1), Vector3(x, y, z1), red)
	_iron(r0, r1, Vector3(x, y, z1), Vector3(x, y, z0), red.darkened(0.08))
	_iron(r1, r0, Vector3(-x, y, z0), Vector3(-x, y, z1), red.darkened(0.08))
	bx("paint", Vector3(0, y - 0.05, -deep * 0.5 + 0.08), Vector3(x * 2.0 - 0.06, 0.12, deep + 1.3), trim.darkened(0.15))

# --- openings

func _door(x: float) -> void:
	var paint: Color = {"berto": Color("4d5f52"), "nena": Color("6d8f8a"), "dado": Color("8a7348"), "ising": Color("4b3022"), "tess": Color("7d4a56"), "joy": Color("e2e0d4"), "boyet": Color("6f8493"), "kap": Color("5a2f1f")}[id]
	bx("wood", Vector3(x, 1.06, 0.03), Vector3(1.12, 2.22, 0.07), trim)
	bx("dark", Vector3(x, 1.02, 0.05), Vector3(0.94, 2.06, 0.05), Color("1c1613"))
	if look.roof == "nipa":
		bx("sawali", Vector3(x, 1.02, 0.07), Vector3(0.90, 2.02, 0.04), Color("b8a47c"))
		for y: float in [0.06, 1.02, 1.98]:
			bx("wood", Vector3(x, y, 0.095), Vector3(0.90, 0.07, 0.02), Color("8f7644"))
	else:
		bx("wood", Vector3(x, 1.02, 0.07), Vector3(0.90, 2.02, 0.05), paint)
		for y: float in [0.55, 1.45]:
			for s: float in [-0.21, 0.21]:
				bx("wood", Vector3(x + s, y, 0.098), Vector3(0.32, 0.70, 0.014), paint.lightened(0.07), Basis.IDENTITY, 0.012)
	b.tube("metal", t * Vector3(x + 0.36, 1.0, 0.12), 0.026, 0.05, Color("b5a672"), t.basis * Basis(Vector3.RIGHT, PI * 0.5))
	bx("cement", Vector3(x, 0.05, 0.30), Vector3(1.4, 0.14, 0.55), Color("85857f"))
	for k in 2:
		bx("plastic", Vector3(x - 0.2 + k * 0.13, 0.135, 0.36), Vector3(0.09, 0.025, 0.24), [Color("2f6fa8"), Color("a83232"), Color("3d7a45")][salt % 3], Basis(Vector3.UP, 0.12 * (k * 2 - 1)))

func _pane(x: float, y: float, w: float, h: float, z := 0.075) -> void:
	panes.append([t * Vector3(x, y, z), Vector2(w, h), t.basis, look.glow if x < 0.0 else (int(look.glow) + 2) % 4])

func _window_jalousie(x: float) -> void:
	bx("wood", Vector3(x, 1.55, 0.03), Vector3(1.40, 1.14, 0.07), trim)
	_pane(x, 1.55, 1.2, 0.98)
	for k in 8:
		bx("glass", Vector3(x, 1.11 + k * 0.127, 0.105), Vector3(1.2, 0.088, 0.008), Color("5a6a6c"), Basis(Vector3.RIGHT, 0.95), 0.0)
	rod("wood", Vector3(x, 1.05, 0.12), Vector3(x, 2.05, 0.12), 0.014, trim)
	_awning(x)

func _window_grille(x: float) -> void:
	bx("wood", Vector3(x, 1.55, 0.03), Vector3(1.40, 1.14, 0.07), trim)
	_pane(x, 1.55, 1.24, 0.98)
	bx("wood", Vector3(x, 1.55, 0.085), Vector3(0.05, 1.0, 0.03), trim)
	var iron := Color("2f302e") if look.roof != "gable" else Color("c9c6b8")
	for k in 7:
		rod("metal", Vector3(x - 0.60 + k * 0.20, 1.02, 0.17), Vector3(x - 0.60 + k * 0.20, 2.08, 0.17), 0.008, iron, 5)
	for y: float in [1.03, 1.35, 1.75, 2.07]:
		rod("metal", Vector3(x - 0.66, y, 0.17), Vector3(x + 0.66, y, 0.17), 0.008, iron, 5)
	for k in 6:   # scrolls between the bars
		for q in 8:
			var a := TAU * q / 8.0
			var c := Vector3(x - 0.50 + k * 0.20, 1.55, 0.17)
			rod("metal", c + Vector3(cos(a), sin(a), 0) * 0.085, c + Vector3(cos(a + TAU / 8.0), sin(a + TAU / 8.0), 0) * 0.085, 0.006, iron, 4)
	_awning(x)

func _window_prop(x: float) -> void:
	# A shutter hinged at the top and held out with a stick.
	bx("wood", Vector3(x, 1.50, 0.03), Vector3(1.40, 1.04, 0.07), trim)
	_pane(x, 1.50, 1.24, 0.90)
	for k in 5:
		rod("wood", Vector3(x - 0.5 + k * 0.25, 1.04, 0.09), Vector3(x - 0.5 + k * 0.25, 1.96, 0.09), 0.016, Color("a68b52"), 7)
	var lean := Basis(Vector3.RIGHT, -1.0)
	var hinge := Vector3(x, 2.05, 0.09)
	bx("sawali" if look.roof == "nipa" else "wood", hinge + lean * Vector3(0, -0.44, 0), Vector3(1.34, 0.88, 0.03), Color("b8a47c") if look.roof == "nipa" else Color("6f8493"), lean)
	rod("wood", Vector3(x + 0.5, 1.02, 0.10), hinge + lean * Vector3(0.5, -0.84, 0), 0.012, Color("a68b52"))

func _awning(x: float) -> void:
	if look.roof == "upper": return
	_iron(Vector3(x - 0.86, 2.42, 0.02), Vector3(x + 0.86, 2.42, 0.02), Vector3(x + 0.86, 2.18, 0.78), Vector3(x - 0.86, 2.18, 0.78), Color("8f7a6a") if salt % 2 else Color("6d857c"))
	for s: float in [-0.78, 0.78]:
		rod("metal", Vector3(x + s, 2.02, 0.05), Vector3(x + s, 2.19, 0.70), 0.010, Color("5d5f5a"), 5)

# --- what people leave outside

func _tire(at: Vector3, tilt: Basis, tint2 := Color("17181a")) -> void:
	turned("dark", at, [[0.17, -0.05], [0.24, -0.08], [0.30, -0.06], [0.315, 0.0], [0.30, 0.06], [0.24, 0.08], [0.17, 0.05], [0.16, 0.0], [0.17, -0.05]], tint2, tilt, 18)

func _laundry(a: Vector3, c: Vector3, n: int) -> void:
	var along := (c - a) / n
	for i in n:   # the line sags with the wet
		var s0 := Vector3(0, -0.10 * sin(PI * i / n), 0)
		var s1 := Vector3(0, -0.10 * sin(PI * (i + 1) / n), 0)
		rod("dark", a + along * i + s0, a + along * (i + 1) + s1, 0.004, Color("2a2a28"), 4)
		var colour: Color = [Color("b9b4a4"), Color("8d3f3a"), Color("3f5f8a"), Color("c2a55a"), Color("6d8f7a"), Color("9a86a8")][(i * 5 + salt) % 6]
		var x := along.normalized()
		var w := along.length() * 0.80
		var top := a + along * (i + 0.5) + (s0 + s1) * 0.5
		var shirt := (i + salt) % 3 != 0
		var h := 0.62 if shirt else 0.85
		var rows: Array[PackedVector3Array] = []
		for j in 6:
			var v := j / 5.0
			var row := PackedVector3Array()
			for k in 7:
				var u := k / 6.0 - 0.5
				var ww := w * (1.0 if not shirt or v < 0.36 else 0.62)
				row.append(t * (top + x * u * ww + Vector3(0, -v * h - 0.015 * absf(sin(k * 1.6)), 0) + x.cross(Vector3.UP) * 0.035 * sin(k * 1.7 + i) * v))
			rows.append(row)
		b.patch("floral" if (i + salt) % 4 == 0 else "matte", rows, Rect2(0, 0, w, h), colour)
		var other: Array[PackedVector3Array] = []
		for row in rows:
			var r2 := row.duplicate()
			r2.reverse()
			other.append(r2)
		b.patch("floral" if (i + salt) % 4 == 0 else "matte", other, Rect2(0, 0, w, h), colour.darkened(0.1))

func _bench(at: Vector3, long: float) -> void:
	for i in 7:
		rod("wood", at + Vector3(-long * 0.5, 0.42, -0.15 + i * 0.05), at + Vector3(long * 0.5, 0.42, -0.15 + i * 0.05), 0.022, Color("b59a5e").darkened(0.08 * (i % 3)), 7)
	for x: float in [-long * 0.42, long * 0.42]:
		for z: float in [-0.13, 0.13]:
			rod("wood", at + Vector3(x, 0, z), at + Vector3(x, 0.41, z), 0.028, Color("8f7644"), 7)

func _jugs(at: Vector3, n: int) -> void:
	for i in n:
		turned("plastic", at + Vector3(i * 0.27, 0, 0.03 * (i % 2)), [[0.0, 0.0], [0.12, 0.0], [0.125, 0.02], [0.125, 0.30], [0.05, 0.37], [0.045, 0.42], [0.0, 0.42]], Color("5f93b8") if i % 2 else Color("8aaec2"))

func _meter(x: float) -> void:
	bx("metal", Vector3(x, 1.95, 0.05), Vector3(0.22, 0.30, 0.09), Color("70757a"))
	turned("glass", Vector3(x, 1.97, 0.095), [[0.085, 0.0], [0.085, 0.05], [0.05, 0.08], [0.0, 0.085]], Color("9fb0b2"), Basis(Vector3.RIGHT, PI * 0.5), 14)
	rod("dark", Vector3(x, 2.1, 0.05), Vector3(x + 0.05, tall, 0.05), 0.012, Color("151617"), 5)

func _life_berto(x: float) -> void:
	_meter(x - 0.85)
	_tire(Vector3(x + 0.95, 0.30, 0.16), Basis(Vector3.RIGHT, PI * 0.5 - 0.2))
	_tire(Vector3(x - 2.75, 0.09, 0.30), Basis.IDENTITY)
	_tire(Vector3(x - 2.72, 0.25, 0.28), Basis.IDENTITY)
	Plants.gabi(b, t * Vector3(x - 2.72, 0.22, 0.28), 0.6, 3)
	for i in 9:   # blocks for the second floor, bought one payday at a time
		bx("block", Vector3(x + 1.65 + (i % 3) * 0.42, 0.10 + (i / 3) * 0.20, 0.17), Vector3(0.40, 0.19, 0.16), Color("8f8b82").darkened(0.05 * (i % 4)), Basis(Vector3.UP, 0.05 * sin(i * 3.0)))
	_laundry(Vector3(wide * 0.5 + 0.18, 2.05, -0.9), Vector3(wide * 0.5 + 0.18, 2.05, -4.6), 6)

func _life_nena(x: float) -> void:
	_meter(x + 0.85)
	for i in 9:
		var px := -wide * 0.5 + 0.28 + i * 0.62
		if absf(px - x) > 0.85:
			Plants.potted(b, t * Vector3(px, 0, 0.24), i + 2, 1.0 + 0.2 * sin(i * 2.2))
	bx("wood", Vector3(x - 1.9, 0.94, 0.20), Vector3(1.36, 0.03, 0.22), trim)
	for i in 5:
		Plants.potted(b, t * Vector3(x - 2.42 + i * 0.26, 0.955, 0.20), i * 5 + 1, 0.55)
	# The Santo Nino has a lamp of his own.
	bx("paint", Vector3(x + 0.95, 1.62, 0.06), Vector3(0.36, 0.50, 0.12), Color("5f86a8"))
	bx("dark", Vector3(x + 0.95, 1.60, 0.115), Vector3(0.27, 0.38, 0.02), Color("1e2c3c"))
	turned("matte", Vector3(x + 0.95, 1.43, 0.15), [[0.075, 0.0], [0.05, 0.14], [0.025, 0.18], [0.035, 0.21], [0.03, 0.25], [0.0, 0.27]], Color("a3281f"), Basis.IDENTITY, 10)
	bx("glow", Vector3(x + 0.95, 1.80, 0.13), Vector3(0.20, 0.012, 0.012), Color("c98a3a"))

func _life_dado(x: float) -> void:
	_bench(Vector3(x + 2.0, 0, 0.21), 1.6)
	# Nets drying under the eave.
	for i in 13:
		var a := Vector3(x - 3.1 + i * 0.13, 2.25, 0.20)
		rod("matte", a, Vector3(x - 3.0 + i * 0.11, 0.75 + 0.18 * absf(sin(i * 0.9)), 0.24), 0.004, Color("5f8a86"), 3)
		if i < 12:
			for j in 6:
				rod("matte", a + Vector3(0, -0.2 - j * 0.22, 0.005), a + Vector3(0.13, -0.31 - j * 0.22, 0.008), 0.003, Color("5f8a86"), 3)
	for i in 4:
		turned("plastic", Vector3(x - 2.9 + i * 0.36, 0.72 + 0.1 * sin(i * 2.0), 0.24), [[0.0, 0.0], [0.045, 0.03], [0.045, 0.07], [0.0, 0.10]], Color("c9542c"), Basis.IDENTITY, 9)
	turned("wood", Vector3(x + 0.80, 1.72, 0.09), [[0.24, 0.0], [0.12, 0.08], [0.0, 0.13]], Color("c2a66a"), Basis(Vector3.RIGHT, PI * 0.5 - 0.12), 16)
	turned("matte", Vector3(x - 0.9, 0, 0.26), [[0.0, 0.0], [0.12, 0.0], [0.19, 0.16], [0.18, 0.30], [0.11, 0.38], [0.13, 0.43], [0.0, 0.42]], Color("7a4a34"))
	Plants.papaya(b, t * Vector3(-wide * 0.5 - 0.35, 0, -0.6), 2.9, 4)
	Plants.gabi(b, t * Vector3(wide * 0.5 + 0.25, 0, -1.2), 0.9, 2, 9)

func _life_ising(x: float) -> void:
	_bench(Vector3(x + 1.9, 0, 0.20), 1.5)
	for i in 4:
		Plants.tuft(b, t * Vector3(x - 2.9 + i * 0.32, 0, 0.18), 0.85 + 0.2 * sin(i * 2.0), i, Plants.SHRUB)
	# Vines have the corner, and are in no hurry.
	for i in 5:
		Plants.blade(b, Plants.VINE, t * Vector3(-wide * 0.5 + 0.3 + i * 0.42, 4.5 - 0.16 * (i % 3), 0.50), t.basis, Vector2(0.62, 1.5 + 0.7 * sin(i * 1.7 + 1.0)), -PI * 0.5 + 0.02, 0.0, Color.WHITE.darkened(0.1 * (i % 3)), 0.25, 0.0, 3)
	bx("glow", Vector3(x, 2.33, 0.14), Vector3(0.10, 0.10, 0.10), Color("6d4c22"))

func _life_tess(x: float) -> void:
	_meter(x + 0.85)
	for i in 3:
		Plants.potted(b, t * Vector3(x - 2.6 + i * 0.42, 0, 0.24), i * 4 + 1, 1.1)
	_jugs(Vector3(x + 1.5, 0, 0.18), 4)
	bx("plastic", Vector3(x + 1.9, 2.60, 0.18), Vector3(0.78, 0.30, 0.34), Color("c4c2b6"))
	turned("dark", Vector3(x + 1.75, 2.60, 0.355), [[0.12, 0.0], [0.12, 0.006], [0.0, 0.006]], Color("2c2e2e"), Basis(Vector3.RIGHT, PI * 0.5), 14)
	for i in 4:   # a uniform hung to dry on the balcony rail
		Plants.potted(b, t * Vector3(-wide * 0.5 + 0.7 + i * 1.3, tall + 0.84, 0.30), i * 3 + 2, 0.7)

func _life_joy(x: float) -> void:
	_meter(x - 0.85)
	# A porch on pipe posts, and a parol nobody took down.
	_iron(Vector3(x - 0.95, 2.62, 0.02), Vector3(x + 0.95, 2.62, 0.02), Vector3(x + 0.95, 2.42, 0.98), Vector3(x - 0.95, 2.42, 0.98), Color("5f7f8c"))
	var c := Vector3(x + 0.62, 2.12, 0.42)
	rod("dark", c + Vector3(0, 0.36, 0), c + Vector3(0, 0.20, 0), 0.003, Color("222222"), 4)
	for i in 5:
		var a := TAU * i / 5.0 + PI * 0.5
		for s: float in [-1.0, 1.0]:
			rod("matte", c + Vector3(cos(a), sin(a), 0) * 0.21, c + Vector3(cos(a + s * PI / 5.0), sin(a + s * PI / 5.0), 0) * 0.085, 0.009, [Color("b8322a"), Color("c99a2c"), Color("2f7a4a")][i % 3], 5)
	for i in 4:
		Plants.potted(b, t * Vector3(x + 1.25 + i * 0.40, 0, 0.23), i * 3, 0.95)
	_bench(Vector3(x - 1.95, 0, 0.20), 1.3)
	_jugs(Vector3(x - 2.8, 0, 0.20), 1)

func _life_boyet(x: float) -> void:
	# A hoop made from a barrel ring, and the bicycle that gets him to it.
	bx("wood", Vector3(x - 1.9, 2.95, 0.16), Vector3(0.9, 0.62, 0.03), Color("a59a84"))
	for q in 12:
		var a := TAU * q / 12.0
		rod("metal", Vector3(x - 1.9 + cos(a) * 0.20, 2.78, 0.40 + sin(a) * 0.20), Vector3(x - 1.9 + cos(a + TAU / 12.0) * 0.20, 2.78, 0.40 + sin(a + TAU / 12.0) * 0.20), 0.009, Color("a8482a"), 5)
	_bicycle(Vector3(x + 1.75, 0, 0.20))
	turned("plastic", Vector3(x - 1.05, 0.12, 0.28), [[0.0, -0.12], [0.07, -0.098], [0.112, -0.045], [0.12, 0.0], [0.112, 0.045], [0.07, 0.098], [0.0, 0.12]], Color("a8562a"), Basis.IDENTITY, 14)
	turned("metal", Vector3(x - 2.75, 0, 0.22), [[0.20, 0.0], [0.24, 0.10], [0.235, 0.12], [0.18, 0.02], [0.0, 0.02]], Color("8f9490"))
	Plants.tuft(b, t * Vector3(wide * 0.5 + 0.2, 0, -0.8), 1.1, 4)
	Plants.tuft(b, t * Vector3(wide * 0.5 + 0.25, 0, -1.5), 0.8, 7)

func _bicycle(at: Vector3) -> void:
	var red := Color("8d2a2a")
	for s: float in [-0.50, 0.50]:
		var c := at + Vector3(s, 0.32, 0)
		for q in 16:
			var a := TAU * q / 16.0
			var e := TAU * (q + 1) / 16.0
			rod("dark", c + Vector3(cos(a), sin(a), 0) * 0.31, c + Vector3(cos(e), sin(e), 0) * 0.31, 0.018, Color("17181a"), 5)
			if q % 2 == 0:
				rod("metal", c, c + Vector3(cos(a), sin(a), 0) * 0.30, 0.0025, Color("9a9c9c"), 3)
	var crank := at + Vector3(-0.05, 0.30, 0)
	var seat := at + Vector3(-0.20, 0.78, 0)
	var head := at + Vector3(0.36, 0.80, 0)
	for p: Array in [[crank, seat], [seat, head], [crank, head + Vector3(0.02, -0.10, 0)], [crank, at + Vector3(-0.50, 0.32, 0)], [seat, at + Vector3(-0.50, 0.32, 0)], [head + Vector3(0, 0.12, 0), at + Vector3(0.50, 0.32, 0)]]:
		rod("metal", p[0], p[1], 0.014, red, 6)
	bx("dark", seat + Vector3(-0.02, 0.09, 0), Vector3(0.24, 0.05, 0.13), Color("1b1b1d"), Basis.IDENTITY, 0.02)
	rod("metal", head + Vector3(-0.02, 0.14, -0.16), head + Vector3(-0.02, 0.14, 0.16), 0.011, Color("b0b2b0"))

func _life_kap(x: float) -> void:
	_meter(x - 1.02)
	for px: float in [x - 1.35, x + 1.35, x - 2.6, x + 2.6]:
		if absf(px) < wide * 0.5 - 0.4:
			Plants.potted(b, t * Vector3(px, 0, 0.25), 9 + int(absf(px - x)) * 3, 1.25)
	turned("paint", Vector3(x, 2.46, 0.02), [[0.24, 0.0], [0.24, 0.03], [0.20, 0.03], [0.20, 0.05], [0.0, 0.05]], Color("b9a24a"), Basis(Vector3.RIGHT, PI * 0.5), 24)
	bx("glow", Vector3(x + 0.62, 2.28, 0.10), Vector3(0.12, 0.14, 0.10), Color("8a6430"))
