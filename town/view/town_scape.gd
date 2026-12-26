class_name TownScape
extends Street
## The barangay drawn from TownMap. Inherits the storm, the sky and the dawn from the story's street.

var sky: Dictionary = TownNights.WEATHER.ulan
var lamps: Array[OmniLight3D] = []
var doors: Array[Node3D] = []
var _lamp_glass: Array[MeshInstance3D] = []
var _panes: Array = []       ## [mesh, house index]
var _door_now: Array[float] = []
var _door_want: Array[float] = []
var _planks: Array[Node3D] = []
var _cams: Array[Node3D] = []
var _cam_leds: Array[MeshInstance3D] = []
var _lamp_level := 0.0
var uneasy: Array[Vector2] = []   ## Lamps near these places falter.
var _map := TownMap.shared()
var _spark := 0.0
var _spark_light := OmniLight3D.new()
var _follow: Array[GPUParticles3D] = []
var _flames: Array[OmniLight3D] = []

func _build_lane(b: MeshBatch) -> void:
	_ground(b)
	for i in TownMap.HOUSES.size():
		_home(b, TownMap.HOUSES[i], i)
	for h in TownMap.HALLS:
		_hall(b, h)
	_chapel(b)
	_mansion(b)
	_barangay_hall(b)
	_plaza(b)
	_poles(b)
	_trees(b)
	_grove(b)
	_clutter(b)
	_edges(b)
	_signs()
	_make_doors()

func _slab(b: MeshBatch, m: String, r: Rect2, y: float, thick: float, tint: Color) -> void:
	var c := r.get_center()
	b.box(m, Vector3(c.x, y, c.y), Vector3(r.size.x, thick, r.size.y), tint, Basis.IDENTITY, 0.0)

func _ground(b: MeshBatch) -> void:
	# Tiles keep vertices dense enough for good fog and light.
	for x in 11:
		for z in 10:
			var r := Rect2(-33 + x * 6, -35 + z * 6, 6, 6)
			var c := r.get_center()
			var lane := c.y > -9.0 and c.y < 0.0
			_slab(b, "asphalt" if lane else "mud", r, -0.075, 0.1, Color("aab0b8") if lane else Color("cfc3ac").lerp(Color("a9b48f"), 0.5 + 0.5 * sin(x * 2.1 + z * 1.3)))
	_slab(b, "asphalt", Rect2(-33, -7.7, 66, 6.2), -0.035, 0.06, Color("b4b8bf"))
	for z: float in [-7.85, -1.35]:
		_slab(b, "cement", Rect2(-33, z - 0.15, 66, 0.3), -0.01, 0.07, Color("8b8b85"))
	_slab(b, "cement", Rect2(-9.6, -33.6, 17.0, 13.0), -0.02, 0.05, Color("8f8e88"))
	_slab(b, "cement", Rect2(3.5, 5.0, 4.5, 7.0), -0.022, 0.03, Color("7d7b74"))
	_slab(b, "cement", Rect2(-8.0, 0.4, 4.5, 12.0), -0.022, 0.03, Color("7a7972"))

func _home(b: MeshBatch, h: Dictionary, i: int) -> void:
	var r: Rect2 = h.rect
	var c := r.get_center()
	var f: float = h.face
	var tall := 2.75 + (i * 37 % 10) * 0.06
	var tint := Color(h.tint)
	b.box("block", Vector3(c.x, 0.5, c.y), Vector3(r.size.x, 1.0, r.size.y), tint.darkened(0.12), Basis.IDENTITY, 0.0)
	b.box(h.wall, Vector3(c.x, 1.0 + (tall - 1.0) * 0.5, c.y), Vector3(r.size.x - 0.06, tall - 1.0, r.size.y - 0.06), tint, Basis.IDENTITY, 0.0)
	# Rust-streaked pitched roof with a deep eave on the lane side.
	var rise := 0.20
	for s: float in [-1.0, 1.0]:
		var half := r.size.y * 0.5 + 0.55
		b.box("gi", Vector3(c.x, tall + 0.10 + half * 0.5 * tan(rise), c.y + s * half * 0.5), Vector3(r.size.x + 1.0, 0.025, half / cos(rise) + 0.05), Color("8d8a82").lerp(Color("7d5a46"), 0.25 + 0.1 * (i % 4)), Basis(Vector3.RIGHT, s * rise), 0.0)
	b.box("gi", Vector3(c.x, tall + 0.14 + (r.size.y * 0.5 + 0.55) * tan(rise), c.y), Vector3(r.size.x + 1.0, 0.05, 0.30), Color("76736c"))
	for s: float in [-1.0, 1.0]:
		b.box(h.wall, Vector3(c.x + s * (r.size.x * 0.5 - 0.05), tall + 0.22, c.y), Vector3(0.06, 0.66, r.size.y * 0.55), tint.darkened(0.1), Basis.IDENTITY, 0.0)
	var z := c.y + f * r.size.y * 0.5
	var d: Vector2 = h.door
	if h.get("shop", false):
		b.box("gi", Vector3(c.x, 1.25, z + f * 0.03), Vector3(r.size.x * 0.72, 2.3, 0.05), Color("7f8f93"), Basis.IDENTITY, 0.0)
		for k in 11:
			b.box("metal", Vector3(c.x, 0.25 + k * 0.2, z + f * 0.07), Vector3(r.size.x * 0.72, 0.03, 0.03), Color("65757a"))
		return
	# Door, step, window with jalousies, awning.
	b.box("wood", Vector3(d.x, 1.03, z + f * 0.03), Vector3(0.92, 2.06, 0.07), Color("5a4032"))
	b.box("wood", Vector3(d.x, 1.03, z + f * 0.02), Vector3(1.10, 2.20, 0.06), Color("3e2c23"))
	b.tube("metal", Vector3(d.x + 0.34, 1.0, z + f * 0.09), 0.026, 0.05, Color("b5a672"), Basis(Vector3.RIGHT, PI * 0.5))
	b.box("cement", Vector3(d.x, 0.05, z + f * 0.32), Vector3(1.4, 0.14, 0.55), Color("85857f"))
	for side: float in [-1.0, 1.0]:
		var x := d.x + side * 1.9
		if absf(x - c.x) > r.size.x * 0.5 - 0.7:
			continue
		b.box("wood", Vector3(x, 1.55, z + f * 0.03), Vector3(1.36, 1.10, 0.07), Color("54392c"))
		for k in 7:
			b.box("glass", Vector3(x, 1.12 + k * 0.145, z + f * 0.095), Vector3(1.2, 0.10, 0.012), Color("4c5a5e"), Basis(Vector3.RIGHT, 0.6 * f), 0.0)
		for k in 6:
			b.rod("metal", Vector3(x - 0.55 + k * 0.22, 1.03, z + f * 0.15), Vector3(x - 0.55 + k * 0.22, 2.07, z + f * 0.15), 0.007, Color("3d3f3d"), 5)
		b.box("gi", Vector3(x, 2.28, z + f * 0.38), Vector3(1.7, 0.02, 0.8), Color("84807a"), Basis(Vector3.RIGHT, 0.30 * f), 0.0)
		var glow := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(1.2, 0.98)
		glow.mesh = q
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color("d9924a") * 0.42
		glow.material_override = m
		glow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glow)
		glow.position = Vector3(x, 1.55, z + f * 0.075)
		glow.rotation.y = 0.0 if f > 0.0 else PI
		_panes.append([glow, i])
	# What people leave outside.
	var px := d.x + (1.0 if i % 2 else -1.0) * 0.95
	b.lathe("matte", Vector3(px, 0, z + f * 0.45), [[0.0, 0.0], [0.14, 0.0], [0.19, 0.28], [0.16, 0.28], [0.0, 0.23]], Color("7e4a33"), 12)
	_fern(b, Vector3(px, 0.26, z + f * 0.45), 0.5, i)
	for k in 2:
		b.box("plastic", Vector3(d.x - 0.2 + k * 0.13, 0.135, z + f * 0.42), Vector3(0.09, 0.025, 0.24), [Color("2f6fa8"), Color("a83232"), Color("3d7a45")][i % 3], Basis(Vector3.UP, 0.12 * (k * 2 - 1)))
	# Tank and gutter.
	b.lathe("plastic", Vector3(r.position.x + 0.45, 0, z - f * (r.size.y + 0.45)), [[0.28, 0.0], [0.30, 0.04], [0.30, 0.85], [0.27, 0.87], [0.0, 0.80]], Color("28527a").lerp(Color("6a3a2a"), float(i % 3) * 0.4), 14)

func _fern(b: MeshBatch, at: Vector3, size: float, salt: int) -> void:
	for k in 9:
		var turn := Basis(Vector3.UP, k * 0.72 + salt)
		var pts: Array[Vector3] = []
		var wide: Array[float] = []
		var long := size * (0.75 + 0.35 * absf(sin(k * 2.7 + salt)))
		for q in 6:
			var t := q / 5.0
			pts.append(at + turn * Vector3(0, long * (sin(t * 2.3) * 0.85), long * t * 0.85))
			wide.append(size * 0.075 * sin((t * 0.88 + 0.10) * PI))
		b.ribbon("matte", pts, wide, turn * Vector3.RIGHT, Color("45693a").darkened(0.10 * (k % 4)), 0.35)

func _hall(b: MeshBatch, h: Dictionary) -> void:
	var r: Rect2 = h.rect
	var high: float = h.high
	var tint := Color(h.tint)
	_slab(b, "lino" if h.id != "mansion" else "wood", r, -0.01, 0.06, Color("b8b3a4") if h.id != "mansion" else Color("5b4536"))
	for side: String in ["n", "s", "e", "w"]:
		var flat := side in ["n", "s"]
		var from := r.position.x if flat else r.position.y
		var to := r.end.x if flat else r.end.y
		var cuts: Array = []
		for g: Array in h.gaps:
			if g[0] == side:
				cuts.append(g)
		var at := from
		for g: Array in cuts + [[side, to, to]]:
			if g[1] - at > 0.01:
				_wall_run(b, h, side, at, g[1], 0.0, high, tint)
			if g[2] > g[1]:
				_wall_run(b, h, side, g[1], g[2], 2.15, high, tint)
				var mid: float = (g[1] + g[2]) * 0.5
				var edge := {"n": r.position.y + 0.07, "s": r.end.y - 0.07, "w": r.position.x + 0.07, "e": r.end.x - 0.07}
				var p := Vector3(mid, 2.13, edge[side]) if flat else Vector3(edge[side], 2.13, mid)
				b.box("wood", p, Vector3(g[2] - g[1] + 0.2, 0.09, 0.24) if flat else Vector3(0.24, 0.09, g[2] - g[1] + 0.2), Color("4b3427"))
			at = g[2]
	for w: Rect2 in h.inner:
		b.box(h.wall, Vector3(w.get_center().x, high * 0.5, w.get_center().y), Vector3(w.size.x, high, w.size.y), tint.lightened(0.05), Basis.IDENTITY, 0.0)
	var c := r.get_center()
	var rise := 0.24 if h.id != "chapel" else 0.52
	for s: float in [-1.0, 1.0]:
		var half := r.size.x * 0.5 + 0.55
		var broken: bool = h.id == "mansion" and s > 0.0
		b.box("gi", Vector3(c.x + s * half * 0.5, high + half * 0.5 * tan(rise), c.y - (1.6 if broken else 0.0)), Vector3(half / cos(rise) + 0.05, 0.03, r.size.y + 1.0 - (3.2 if broken else 0.0)), Color("7a6d62") if h.id != "chapel" else Color("74504a"), Basis(Vector3.BACK, -s * rise), 0.0)
	for s: float in [-1.0, 1.0]:
		b.gable(h.wall, Vector3(c.x, high - 0.01, c.y + s * (r.size.y * 0.5 - 0.07)), r.size.x, r.size.x * 0.5 * tan(rise), 0.13, tint)

func _wall_run(b: MeshBatch, h: Dictionary, side: String, from: float, to: float, low: float, high: float, tint: Color) -> void:
	var r: Rect2 = h.rect
	var flat := side in ["n", "s"]
	var line: float = {"n": r.position.y + 0.07, "s": r.end.y - 0.07, "w": r.position.x + 0.07, "e": r.end.x - 0.07}[side]
	var mid := (from + to) * 0.5
	b.box(h.wall, Vector3(mid if flat else line, (low + high) * 0.5, line if flat else mid), Vector3(to - from if flat else 0.14, high - low, 0.14 if flat else to - from), tint, Basis.IDENTITY, 0.0)
	if low < 0.1:
		b.box("block", Vector3(mid if flat else line, 0.35, line if flat else mid), Vector3(to - from + 0.02 if flat else 0.17, 0.7, 0.17 if flat else to - from + 0.02), tint.darkened(0.25), Basis.IDENTITY, 0.0)

func _chapel(b: MeshBatch) -> void:
	var c := TownMap.ALTAR
	b.box("cement", Vector3(c.x, 0.5, c.y - 0.35), Vector3(2.6, 1.0, 0.9), Color("c9c3b4"))
	b.box("paint", Vector3(c.x, 1.015, c.y - 0.35), Vector3(2.7, 0.03, 1.0), Color("e8e2d2"))
	b.box("wood", Vector3(c.x, 2.5, -33.8), Vector3(0.14, 2.1, 0.10), Color("3b281e"))
	b.box("wood", Vector3(c.x, 2.9, -33.8), Vector3(1.2, 0.14, 0.10), Color("3b281e"))
	for x: float in [-0.9, 0.9]:
		b.lathe("metal", Vector3(c.x + x, 1.03, c.y - 0.3), [[0.07, 0.0], [0.02, 0.05], [0.02, 0.24], [0.05, 0.27], [0.0, 0.27]], Color("8a733a"), 12)
	b.box("wood", Vector3(c.x, 1.18, c.y - 0.1), Vector3(0.30, 0.30, 0.03), Color("5b3d2c"), Basis(Vector3.RIGHT, -0.25))
	for z in 4:
		for x: float in [15.7, 20.3]:
			var at := Vector3(x, 0, -30.8 + z * 1.7)
			b.box("wood", at + Vector3(0, 0.45, 0), Vector3(2.2, 0.05, 0.36), Color("5e4230"))
			b.box("wood", at + Vector3(0, 0.75, 0.18), Vector3(2.2, 0.42, 0.04), Color("5e4230"), Basis(Vector3.RIGHT, 0.12))
			for s: float in [-1.0, 1.0]:
				b.box("wood", at + Vector3(s * 1.06, 0.42, 0.04), Vector3(0.05, 0.84, 0.40), Color("4b3426"))
	# Someone always keeps two flames going here.
	for x: float in [-0.9, 0.9]:
		var l := OmniLight3D.new()
		l.light_color = Color("ffa552")
		l.omni_range = 6.5
		l.light_energy = 0.9
		l.light_specular = 0.3
		add_child(l)
		l.position = Vector3(c.x + x, 1.55, c.y - 0.2)
		_flames.append(l)
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.034, 0.07)
		f.mesh = q
		var fm := ShaderMaterial.new()
		fm.shader = preload("res://shaders/flame.gdshader")
		f.material_override = fm
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(f)
		f.position = Vector3(c.x + x, 1.335, c.y - 0.3)
	# Confessional, bell rope and bell.
	b.box("wood", Vector3(13.75, 1.15, -29.0), Vector3(1.1, 2.3, 1.4), Color("4a3225"))
	b.box("dark", Vector3(14.31, 1.05, -29.0), Vector3(0.02, 1.8, 0.9), Color("1a1210"))
	var bx := TownMap.BELL
	b.rod("matte", Vector3(bx.x, 1.0, bx.y), Vector3(bx.x, 5.4, bx.y), 0.013, Color("b9a57c"), 6)
	b.lathe("matte", Vector3(bx.x, 0.92, bx.y), [[0.0, 0.0], [0.03, 0.03], [0.03, 0.13], [0.0, 0.16]], Color("a08a5f"), 8)
	b.lathe("metal", Vector3(bx.x, 4.6, bx.y), [[0.32, 0.0], [0.25, 0.10], [0.19, 0.34], [0.12, 0.44], [0.0, 0.46]], Color("6d5a34"), 18)
	for z: float in [-31.5, -27.0]:
		for x: float in [13.02, 22.98]:
			if x > 20.0 and z < -30.0: continue
			b.box("glow", Vector3(x, 2.5, z), Vector3(0.05, 1.4, 0.7), Color("182338"))

func _mansion(b: MeshBatch) -> void:
	# Capiz windows, a stair to nowhere, dust sheets, fallen roof.
	for x: float in [10.6, 17.6, 20.0]:
		b.box("wood", Vector3(x, 1.9, 13.97), Vector3(1.5, 1.4, 0.08), Color("3b2a20"))
		for i in 4:
			for j in 4:
				b.box("glass", Vector3(x - 0.54 + i * 0.36, 1.38 + j * 0.34, 13.92), Vector3(0.30, 0.28, 0.02), Color("7d8078") if (i * 3 + j * 5 + int(x)) % 7 else Color("12100e"))
	for i in 9:
		b.box("wood", Vector3(9.9, 0.14 + i * 0.26, 23.6 - i * 0.24), Vector3(1.4, 0.06, 0.30), Color("49352a"))
	b.box("wood", Vector3(20.6, 1.05, 22.95), Vector3(1.0, 2.1, 1.5), Color("3f2b20"))
	b.box("wood", Vector3(20.09, 1.05, 22.60), Vector3(0.02, 1.8, 0.62), Color("5a4030"))
	b.box("wood", Vector3(20.6, 0.72, 17.7), Vector3(1.4, 0.06, 1.0), Color("50382a"))
	for x: float in [20.0, 21.2]:
		for z: float in [17.3, 18.1]:
			b.box("wood", Vector3(x, 0.35, z), Vector3(0.07, 0.70, 0.07), Color("3d2b20"))
	b.lathe("cement", Vector3(12.6, 0, 18.5), [[0.0, 0.95], [0.25, 0.92], [0.50, 0.55], [0.62, 0.10], [0.68, 0.0]], Color("b9b4a6"), 11)
	b.lathe("cement", Vector3(18.4, 0, 16.0), [[0.0, 0.70], [0.55, 0.66], [0.75, 0.30], [0.82, 0.0]], Color("b2ad9f"), 9)
	for i in 6:
		b.box("wood", Vector3(17.5 + i * 0.65, 0.5 + 0.35 * sin(i * 2.0), 21.4 + 0.2 * cos(i * 3.0)), Vector3(0.10, 0.10, 3.4), Color("3a2a20"), Basis(Vector3.RIGHT, 0.45) * Basis(Vector3.UP, 0.2 * sin(i * 1.7)))
	b.box("wood", Vector3(14.3, 1.75, 23.9), Vector3(1.1, 1.4, 0.05), Color("4d382a"))
	b.box("matte", Vector3(14.3, 1.75, 23.86), Vector3(0.92, 1.2, 0.03), Color("171d22"))

func _barangay_hall(b: MeshBatch) -> void:
	var d := TownMap.DESK
	b.box("wood", Vector3(d.x, 0.74, d.y + 0.7), Vector3(2.3, 0.05, 0.75), Color("6a4b36"))
	b.box("wood", Vector3(d.x, 0.37, d.y + 0.36), Vector3(2.2, 0.70, 0.03), Color("5b4030"))
	b.box("dark", Vector3(d.x + 0.4, 0.89, d.y + 0.6), Vector3(0.42, 0.22, 0.26), Color("24292b"))
	b.rod("metal", Vector3(d.x + 0.05, 0.77, d.y + 0.75), Vector3(d.x + 0.02, 0.98, d.y + 0.8), 0.008, Color("777a78"))
	b.lathe("dark", Vector3(d.x + 0.02, 0.98, d.y + 0.8), [[0.0, 0.0], [0.025, 0.01], [0.028, 0.05], [0.0, 0.07]], Color("151617"), 10)
	b.box("wood", Vector3(-6.85, 1.0, -15.0), Vector3(0.9, 2.0, 1.2), Color("63707a"))
	b.box("metal", Vector3(-6.38, 1.0, -15.0), Vector3(0.02, 1.8, 1.05), Color("74838c"))
	for i in 5:
		b.lathe("plastic", Vector3(-1.4 + (i % 2) * 0.62, 0, -11.2 - (i / 2) * 0.75), [[0.20, 0.0], [0.17, 0.42], [0.0, 0.43]], Color("d9d4c5"), 12)
		b.box("plastic", Vector3(-1.4 + (i % 2) * 0.62, 0.66, -11.4 - (i / 2) * 0.75), Vector3(0.38, 0.46, 0.03), Color("d9d4c5"))
	b.box("wood", Vector3(-6.9, 0.38, -10.2), Vector3(1.0, 0.76, 1.0), Color("6a4b36"))
	b.box("wood", Vector3(-0.2, 0.38, -15.35), Vector3(1.0, 0.76, 0.9), Color("6a4b36"))
	b.box("matte", Vector3(-5.6, 1.7, -9.165), Vector3(1.5, 0.95, 0.02), Color("3f5a48"))
	for i in 7:
		b.box("matte", Vector3(-6.15 + (i % 4) * 0.36, 1.92 - (i / 4) * 0.42, -9.185), Vector3(0.22, 0.30, 0.006), Color("d8d2bd").darkened(0.06 * (i % 3)), Basis(Vector3.BACK, 0.06 * sin(i * 3.0)))
	# Flagpole.
	b.rod("metal", Vector3(2.0, 0, -9.6), Vector3(2.0, 6.0, -9.6), 0.035, Color("a5a8a6"), 10)

func _plaza(b: MeshBatch) -> void:
	for r: Rect2 in [Rect2(-8.6, -32.4, 15.2, 0.06), Rect2(-8.6, -21.6, 15.2, 0.06), Rect2(-8.6, -32.4, 0.06, 10.8), Rect2(6.54, -32.4, 0.06, 10.8), Rect2(-1.03, -32.4, 0.06, 10.8), Rect2(-8.6, -28.6, 4.2, 0.06), Rect2(-8.6, -25.4, 4.2, 0.06), Rect2(2.4, -28.6, 4.2, 0.06), Rect2(2.4, -25.4, 4.2, 0.06)]:
		_slab(b, "matte", r, 0.008, 0.004, Color("b9b9a6"))
	for x: float in [-8.47, 6.53]:
		var s := signf(x)
		b.rod("metal", Vector3(x, 0, -27.0), Vector3(x, 3.4, -27.0), 0.06, Color("7a7f82"), 10)
		b.rod("metal", Vector3(x, 3.1, -27.0), Vector3(x - s * 0.9, 3.1, -27.0), 0.04, Color("7a7f82"), 8)
		b.box("wood", Vector3(x - s * 0.95, 3.35, -27.0), Vector3(0.05, 1.05, 1.7), Color("c9c1ac"))
		for k in 14:
			var a0 := TAU * k / 14.0
			var a1 := TAU * (k + 1) / 14.0
			b.rod("metal", Vector3(x - s * 1.22 + cos(a0) * 0.23, 3.05, -27.0 + sin(a0) * 0.23), Vector3(x - s * 1.22 + cos(a1) * 0.23, 3.05, -27.0 + sin(a1) * 0.23), 0.010, Color("b8482a"), 5)
	# Stage corner, benches, wet bunting left from the fiesta.
	b.box("wood", Vector3(-8.5, 0.35, -30.6), Vector3(1.4, 0.7, 2.0), Color("5e4636"))
	for x: float in [-5.0, 0.0, 4.6]:
		b.box("cement", Vector3(x, 0.42, -33.2), Vector3(2.0, 0.09, 0.42), Color("9a9890"))
		for s: float in [-0.75, 0.75]:
			b.box("cement", Vector3(x + s, 0.2, -33.2), Vector3(0.14, 0.40, 0.36), Color("85837b"))
	var hues := [Color("a8342c"), Color("c79a35"), Color("35619c"), Color("4f8a4a"), Color("b9b4a4")]
	for line: Array in [[Vector3(-10.2, 4.3, -20.4), Vector3(6.5, 3.9, -21.2)], [Vector3(-10.2, 4.3, -20.4), Vector3(-8.5, 3.6, -33.4)], [Vector3(6.5, 3.9, -21.2), Vector3(11.4, 4.3, -21.0)]]:
		var n := 26
		for i in n:
			var t0 := float(i) / n
			var t1 := float(i + 1) / n
			var sag := func(t: float) -> Vector3: return (line[0] as Vector3).lerp(line[1], t) - Vector3(0, sin(t * PI) * 0.7, 0)
			b.rod("dark", sag.call(t0), sag.call(t1), 0.006, Color("222222"), 4)
			var p: Vector3 = sag.call((t0 + t1) * 0.5)
			var along := ((line[1] as Vector3) - (line[0] as Vector3)).normalized()
			b.box("matte", p - Vector3(0, 0.13, 0), Vector3(0.20, 0.24, 0.004), hues[i % 5].darkened(0.25), Basis(Vector3.UP, atan2(along.x, along.z) + PI * 0.5) * Basis(Vector3.RIGHT, 0.25 * sin(i * 2.3)), 0.0)

func _poles(b: MeshBatch) -> void:
	for i in TownMap.LAMPS.size():
		var p := TownMap.LAMPS[i]
		var s := -1.0 if p.y < -5.0 and p.y > -10.0 or p.y > 0.0 else 1.0
		var toward := Vector3(0, 0, 1.0 if p.y < -5.0 else -1.0)
		b.rod("cement", Vector3(p.x, 0, p.y), Vector3(p.x + 0.04, 6.4, p.y), 0.11, Color("8c8a84"), 10)
		b.box("wood", Vector3(p.x, 5.7, p.y), Vector3(1.5, 0.09, 0.09), Color("5d4030"))
		b.rod("metal", Vector3(p.x, 4.5, p.y), Vector3(p.x, 4.75, p.y) + toward * 1.0, 0.025, Color("5f625f"), 8)
		b.lathe("metal", Vector3(p.x, 4.66, p.y) + toward * 1.0, [[0.17, 0.0], [0.13, 0.06], [0.05, 0.12], [0.0, 0.13]], Color("6f736f"), 14)
		var glass := MeshInstance3D.new()
		var ball := SphereMesh.new()
		ball.radius = 0.07
		ball.height = 0.12
		glass.mesh = ball
		var m := StandardMaterial3D.new()
		m.albedo_color = Color("3a362c")
		m.emission_enabled = true
		m.emission = Color("ffd08a")
		m.emission_energy_multiplier = 0.0
		glass.material_override = m
		glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(glass)
		glass.position = Vector3(p.x, 4.63, p.y) + toward * 1.0
		_lamp_glass.append(glass)
		var l := OmniLight3D.new()
		l.light_color = Color("ffc27a")
		l.omni_range = 8.5
		l.omni_attenuation = 0.9
		l.light_volumetric_fog_energy = 1.6
		l.visible = false
		add_child(l)
		l.position = glass.position - Vector3(0, 0.25, 0)
		lamps.append(l)
	# Sagging lines between poles along the lane.
	var run: Array[Vector2] = [Vector2(-33, -7.9), TownMap.LAMPS[1], TownMap.LAMPS[2], TownMap.LAMPS[4], Vector2(33, -7.9)]
	for k in run.size() - 1:
		for w in 3:
			for s in 10:
				var f := func(t: float) -> Vector3: return Vector3(lerpf(run[k].x, run[k + 1].x, t), 5.72 + w * 0.09 - sin(t * PI) * 0.7, lerpf(run[k].y, run[k + 1].y, t) + w * 0.12)
				b.rod("dark", f.call(s / 10.0), f.call((s + 1) / 10.0), 0.011, Color("0c0d0f"), 4)
	# Transformer in its cage.
	var t := TownMap.FUSE
	b.rod("cement", Vector3(t.x - 0.5, 0, t.y), Vector3(t.x - 0.5, 6.6, t.y), 0.13, Color("8c8a84"), 10)
	b.lathe("metal", Vector3(t.x - 0.1, 4.1, t.y), [[0.0, 0.0], [0.28, 0.02], [0.30, 0.9], [0.24, 1.0], [0.0, 1.02]], Color("6d7673"), 16)
	b.box("metal", Vector3(t.x - 0.32, 1.40, t.y), Vector3(0.28, 0.62, 0.44), Color("4d5a55"))
	b.box("matte", Vector3(t.x - 0.17, 1.46, t.y), Vector3(0.012, 0.36, 0.28), Color("c9a62f"))
	b.rod("dark", Vector3(t.x - 0.32, 1.7, t.y), Vector3(t.x - 0.2, 4.2, t.y), 0.022, Color("1a1b1c"), 6)
	_spark_light.light_color = Color("a8d0ff")
	_spark_light.omni_range = 14.0
	_spark_light.visible = false
	add_child(_spark_light)
	_spark_light.position = Vector3(t.x, 4.4, t.y)
	for i in TownMap.CAMS.size():
		var c: Dictionary = TownMap.CAMS[i]
		var n := Node3D.new()
		add_child(n)
		n.position = c.at
		n.look_at_from_position(c.at, c.look)
		var cb := MeshBatch.new()
		cb.box("plastic", Vector3(0, 0.02, 0.02), Vector3(0.10, 0.09, 0.24), Color("d5d3ca"), Basis.IDENTITY, 0.012)
		cb.tube("dark", Vector3(0, 0.02, -0.115), 0.030, 0.03, Color("0d0f12"), Basis(Vector3.RIGHT, PI * 0.5))
		cb.commit(n, false)
		var led := MeshInstance3D.new()
		var lm := SphereMesh.new()
		lm.radius = 0.007
		lm.height = 0.014
		led.mesh = lm
		var mm := StandardMaterial3D.new()
		mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mm.albedo_color = Color("ff3020")
		led.material_override = mm
		n.add_child(led)
		led.position = Vector3(0.035, 0.045, -0.105)
		_cams.append(n)
		_cam_leds.append(led)

func _trunk(b: MeshBatch, at: Vector2, r: float, tall: float, salt: int, crown: float, side: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt
	# Many stems grown together, roots spilling out, branches that hold a canopy.
	for i in 9:
		var a := TAU * i / 9.0
		var o := Vector3(cos(a), 0, sin(a)) * r * 0.62
		var last := Vector3(at.x, 0, at.y) + o * 1.15
		for s in 5:
			var t := (s + 1) / 5.0
			var next := Vector3(at.x, tall * t, at.y) + o.rotated(Vector3.UP, t * 0.9 + sin(i) * 0.3) * (1.0 - 0.30 * t) + Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1))
			b.rod("bark", last, next, r * lerpf(0.42, 0.26, t), Color("6d6152").darkened(rng.randf() * 0.2), 9)
			last = next
		b.rod("bark", Vector3(at.x, 0.45, at.y) + o * 0.9, Vector3(at.x, -0.05, at.y) + o.normalized() * r * rng.randf_range(1.5, 2.1), r * 0.15, Color("5f5547"), 7)
		if absf(cos(a + 0.3)) < 0.45 and signf(sin(a + 0.3)) == side:
			continue
		var tip := last + Vector3(cos(a + 0.3) * crown * 0.72, rng.randf_range(0.6, 1.7), sin(a + 0.3) * crown * 0.72)
		b.rod("bark", last - Vector3(0, 0.4, 0), tip, r * 0.13, Color("5f5547"), 7)
		if r > 1.0 and i % 2 == 0:   # hanging roots
			for k in 3:
				var h := last.lerp(tip, 0.3 + k * 0.2)
				b.rod("bark", h, Vector3(h.x + rng.randf_range(-0.2, 0.2), rng.randf_range(0.8, 2.4), h.z + rng.randf_range(-0.2, 0.2)), 0.016, Color("6a5f4e"), 4)
	# The low branch the smoker favours.
	var limb: Array[Vector3] = [Vector3(at.x, 2.75, at.y), Vector3(at.x + 0.1, 3.05, at.y + (r + 0.5) * side), Vector3(at.x + 1.0, 3.10, at.y + (r + 0.9) * side), Vector3(at.x + 2.2, 3.65, at.y + (r + 1.1) * side)]
	for i in 3:
		b.rod("bark", limb[i], limb[i + 1], [0.27, 0.19, 0.10][i], Color("5f5547"), 9)
	for i in int(46 * crown):
		var p := Vector3(at.x, tall + 1.3, at.y) + Vector3(rng.randfn() * crown * 0.42, rng.randfn() * 0.8, rng.randfn() * crown * 0.42)
		b.card("leaf", p, rng.randf_range(1.5, 2.6), Basis.from_euler(Vector3(rng.randf_range(-0.9, 0.9), rng.randf() * TAU, rng.randf_range(-0.9, 0.9))), Color("8fa582").darkened(rng.randf() * 0.35))

func _trees(b: MeshBatch) -> void:
	_trunk(b, TownMap.TREES[0], TownMap.TREE_R[0], 5.6, 3, 4.6, TownMap.TREE_SIDE[0])
	_trunk(b, TownMap.TREES[1], TownMap.TREE_R[1], 5.2, 5, 3.4, TownMap.TREE_SIDE[1])
	_trunk(b, TownMap.TREES[2], TownMap.TREE_R[2], 5.2, 8, 3.6, TownMap.TREE_SIDE[2])

func _grove(b: MeshBatch) -> void:
	for p in TownMap.bananas():
		_banana_tall(b, Vector3(p.x, 0, p.y), int(p.x * 7.0 + p.y * 13.0))
	for h: Dictionary in TownMap.HIDES:
		if h.kind == "bush":
			for k in 5:
				_fern(b, Vector3(h.at.x + sin(k * 2.4) * 0.5, 0, h.at.y + cos(k * 2.4) * 0.5), 1.5, k)

func _banana_tall(b: MeshBatch, at: Vector3, salt: int) -> void:
	var tall := 1.9 + 0.5 * absf(sin(salt * 1.7))
	b.lathe("bark", at, [[0.15, 0.0], [0.125, tall * 0.4], [0.10, tall * 0.8], [0.05, tall]], Color("7d8a58"), 10)
	for i in 8:
		var turn := Basis(Vector3.UP, i * 0.81 + salt)
		var from := at + Vector3(0, tall - 0.08, 0)
		var pts: Array[Vector3] = []
		var wide: Array[float] = []
		var old := i == 0 or i == 5
		var long := 1.7 + 0.4 * sin(salt + i * 1.9)
		for q in 11:
			var t := q / 10.0
			pts.append(from + turn * Vector3(0, (sin(t * 2.1) * 0.75 - t * t * (0.9 if not old else 2.2)) * long * 0.55, t * long * (1.0 if not old else 0.55)))
			# The wind tears the blade between its ribs.
			wide.append(0.02 + 0.27 * pow(sin(minf(t * 1.02 + 0.03, 1.0) * PI), 0.55) * (0.72 if q % 2 else 1.0))
		b.ribbon("matte", pts, wide, turn * Vector3.RIGHT, (Color("4d7d3c") if not old else Color("7a6a3a")).darkened(0.07 * (i % 4)), 0.22)

func _clutter(b: MeshBatch) -> void:
	_tricycle(b, Vector3(6.6, 0, -1.95))
	for h: Dictionary in TownMap.HIDES:
		if h.kind == "drum":
			var o: Vector2 = h.at
			b.lathe("metal", Vector3(o.x, 0, o.y), [[0.29, 0.0], [0.31, 0.03], [0.30, 0.3], [0.315, 0.32], [0.30, 0.34], [0.30, 0.6], [0.315, 0.62], [0.30, 0.64], [0.30, 0.9], [0.27, 0.91], [0.27, 0.80], [0.0, 0.80]], Color("6d4a3a"), 18)
	# The sealed well.
	var w := TownMap.WELL
	b.lathe("block", Vector3(w.x, 0, w.y), [[0.72, 0.0], [0.72, 0.58], [0.66, 0.62], [0.0, 0.62]], Color("8f8c83"), 18)
	b.tube("cement", Vector3(w.x, 0.66, w.y), 0.74, 0.10, Color("a5a299"), Basis.IDENTITY, 18)
	for k in 3:
		var a := k * 2.1 + 0.4
		b.box("dark", Vector3(w.x + cos(a) * 0.35, 0.715, w.y + sin(a) * 0.35), Vector3(0.09, 0.004, 0.10), Color("34302b"), Basis(Vector3.UP, -a), 0.0)
		for f in 4:
			b.box("dark", Vector3(w.x + cos(a) * 0.35, 0.715, w.y + sin(a) * 0.35) + Basis(Vector3.UP, -a) * Vector3(-0.036 + f * 0.024, 0, 0.085), Vector3(0.014, 0.004, 0.07), Color("34302b"), Basis(Vector3.UP, -a), 0.0)
	for r: Rect2 in [Rect2(-17.5, 6.2, 3.5, 0.1), Rect2(14.0, 6.2, 1.2, 0.1), Rect2(16.4, 6.2, 1.1, 0.1), Rect2(-9.0, 13.2, 0.1, 6.0), Rect2(8.0, 8.0, 0.1, 3.0), Rect2(-28.0, -20.0, 5.0, 0.1), Rect2(24.0, 8.4, 7.0, 0.1), Rect2(-12.0, -35, 0.1, 5.0), Rect2(-31.6, -7.2, 3.0, 0.1), Rect2(-31.6, -2.6, 3.0, 0.1)]:
		var c := r.get_center()
		_fence(b, Vector3(c.x, 0, c.y), maxf(r.size.x, r.size.y), r.size.y > r.size.x)

func _fence(b: MeshBatch, at: Vector3, long: float, along_z: bool) -> void:
	var t := Basis(Vector3.UP, PI * 0.5) if along_z else Basis.IDENTITY
	b.box("gi", at + Vector3(0, 0.95, 0), Vector3(long, 1.75, 0.022), Color("868a83").lerp(Color("7a5140"), 0.35 + 0.2 * sin(at.x)), t, 0.0)
	var n := int(long / 1.6) + 1
	for i in n + 1:
		b.box("wood", at + t * Vector3(-long * 0.5 + long * i / n, 0.95, 0.04), Vector3(0.07, 1.9, 0.07), Color("4b392c"))

func _edges(b: MeshBatch) -> void:
	# The barangay ends in floodwater, reeds and dark trees.
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for side: Array in [[Vector3(0, 0, -34.7), 66.0, false], [Vector3(0, 0, 24.7), 66.0, false], [Vector3(-32.7, 0, -5), 60.0, true], [Vector3(32.7, 0, -5), 60.0, true]]:
		_fence(b, side[0], side[1], side[2])
	for i in 64:
		var on_x := i % 2 == 0
		var p := Vector3(rng.randf_range(-36, 36), 0, -37.5 - rng.randf() * 3.0 if i % 4 == 0 else 27.0 + rng.randf() * 3.0) if on_x else Vector3(-35.0 - rng.randf() * 3.0 if i % 4 == 1 else 35.0 + rng.randf() * 3.0, 0, rng.randf_range(-36, 26))
		var h := rng.randf_range(3.5, 7.5)
		b.rod("bark", p, p + Vector3(rng.randf_range(-0.6, 0.6), h, rng.randf_range(-0.6, 0.6)), 0.13, Color("4d453a"), 6)
		for k in 11:
			b.card("leaf", p + Vector3(rng.randfn() * 1.0, h + rng.randfn() * 0.9, rng.randfn() * 1.0), rng.randf_range(1.8, 2.9), Basis.from_euler(Vector3(rng.randf_range(-1.0, 1.0), rng.randf() * TAU, rng.randf_range(-1.0, 1.0))), Color("6f8268").darkened(rng.randf() * 0.4))

func _signs() -> void:
	for s: Array in [["barangay", Vector3(-3.5, 2.62, -8.96), Vector2(4.2, 0.62), 0.0], ["kapilya", Vector3(18.0, 2.55, -22.96), Vector2(2.6, 0.46), 0.0], ["botika", Vector3(-24.5, 2.72, -8.96), Vector2(3.6, 0.55), 0.0],
			["barbero", Vector3(27.0, 2.72, -8.96), Vector2(3.4, 0.55), 0.0], ["danger", Vector3(-30.36, 1.47, -4.8), Vector2(0.24, 0.30), PI * 0.5], ["nawawala", Vector3(-12.27, 1.7, -7.90), Vector2(0.36, 0.48), PI * 0.5], ["nawawala", Vector3(3.13, 1.65, -7.9), Vector2(0.36, 0.48), PI * 0.5],
			["fiesta", Vector3(-6.0, 2.0, -16.02), Vector2(1.5, 0.9), PI], ["bawal", Vector3(1.0, 0.45, 20.74), Vector2(0.5, 0.3), 0.0], ["halalan", Vector3(8.38, 1.7, 3.0), Vector2(1.0, 1.3), -PI * 0.5], ["halalan", Vector3(-17.02, 1.6, -12.0), Vector2(1.0, 1.3), -PI * 0.5]]:
		MeshBatch.sheet(self, s[0], s[1], s[2], Basis(Vector3.UP, s[3]))

func _make_doors() -> void:
	for i in TownMap.DOORS.size():
		var r: Rect2 = TownMap.DOORS[i].rect
		var flat := r.size.x > r.size.y
		var long := maxf(r.size.x, r.size.y)
		var hinge := Node3D.new()
		add_child(hinge)
		hinge.position = Vector3(r.position.x, 0, r.get_center().y) if flat else Vector3(r.get_center().x, 0, r.position.y)
		if not flat:
			hinge.rotation.y = -PI * 0.5
		var leaf := Node3D.new()
		hinge.add_child(leaf)
		var b := MeshBatch.new()
		var tint: Color = [Color("4c6e78"), Color("7f8784"), Color("5d6b52"), Color("5b3f2e"), Color("463327")][i]
		b.box("gi" if i == 1 else "wood", Vector3(long * 0.5, 1.03, 0), Vector3(long - 0.02, 2.04, 0.045), tint)
		for y: float in [0.35, 1.05, 1.75]:
			b.box("wood", Vector3(long * 0.5, y, 0.03), Vector3(long - 0.1, 0.09, 0.02), tint.darkened(0.25))
		b.tube("metal", Vector3(long - 0.10, 1.02, 0.05), 0.022, 0.08, Color("a99a64"), Basis(Vector3.RIGHT, PI * 0.5))
		b.commit(leaf)
		doors.append(leaf)
		_door_now.append(0.0)
		_door_want.append(0.0)
		var bar := Node3D.new()
		hinge.add_child(bar)
		var pb := MeshBatch.new()
		for y: float in [0.8, 1.3]:
			pb.box("wood", Vector3(long * 0.5, y, -0.09 if i else -0.08), Vector3(long + 0.35, 0.14, 0.035), Color("a07c55"), Basis(Vector3.BACK, 0.06 * (1.0 if y < 1.0 else -1.0)))
		pb.commit(bar)
		bar.visible = false
		_planks.append(bar)

# --- state from the night

func apply_state(v: Dictionary) -> void:
	for i in _door_want.size():
		_door_want[i] = 1.0 if v.doors[i] & 1 else 0.0
		_planks[i].visible = v.doors[i] >> 1 > 0
	for i in _cam_leds.size():
		_cam_leds[i].visible = v.cams[i]
	set_town_power(v.grid)

func spark() -> void:
	_spark = 1.0

## Rain and mist stay around the eye.
func follow(at: Vector3, delta: float) -> void:
	# Under a roof the rain stands outside the window, or stops where there is none to see through.
	var ground := Vector2(at.x, at.z)
	var under := _map.roofed(ground)
	for r in _follow:
		r.global_position = Vector3(at.x, 4.6, at.z) if not under else Vector3(0, 4.6, -9.4)
		r.visible = not under or TownMap.in_plot(ground)
	var tw := 1.0 - exp(-7.0 * delta)
	for i in doors.size():
		_door_now[i] = lerpf(_door_now[i], _door_want[i], tw)
		doors[i].rotation.y = -_door_now[i] * (1.75 if i != 1 else 1.6)
	_lamp_level = lerpf(_lamp_level, 1.0 if _lights_on else 0.0, 1.0 - exp((-5.0 if _lights_on else -18.0) * delta))
	var t := Time.get_ticks_msec() * 0.001
	for i in lamps.size():
		var flick := 1.0 if i != 3 else (0.35 if fmod(t, 5.3) < 0.18 or fmod(t, 7.9) < 0.1 else 1.0)
		for p in uneasy:
			if Vector2(lamps[i].global_position.x, lamps[i].global_position.z).distance_to(p) < 8.0:
				flick *= 0.45 + 0.55 * absf(sin(t * 23.0 + i) * sin(t * 7.1))
		lamps[i].visible = _lamp_level > 0.02 and lamps[i].global_position.distance_squared_to(at) < 900.0
		lamps[i].light_energy = 3.4 * _lamp_level * flick
		(_lamp_glass[i].material_override as StandardMaterial3D).emission_energy_multiplier = 9.0 * _lamp_level * flick
	for i in _flames.size():
		_flames[i].light_energy = 0.9 + 0.18 * sin(t * 8.0 + i * 2.0) * sin(t * 5.1 + i)
	_spark = maxf(0.0, _spark - delta * 1.4)
	_spark_light.visible = _spark > 0.02
	_spark_light.light_energy = 9.0 * _spark * (1.0 if fmod(t, 0.09) < 0.05 else 0.2)

func _weather_parts() -> void:
	_make_rain(Vector3(0, 4.6, 0), Vector3(8.0, 0.1, 8.0), 1700, 0.62)
	_follow.append(_rain[0])
	if sky.wind > 0.0:
		var gale: ParticleProcessMaterial = _rain[0].process_material
		gale.direction = Vector3(-0.62, -1, 0.2)
		gale.initial_velocity_min = 11.0
		gale.initial_velocity_max = 14.0
	var mist := GPUParticles3D.new()
	var m := ParticleProcessMaterial.new()
	m.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	m.emission_box_extents = Vector3(11, 0.3, 11)
	m.direction = Vector3(1, 0, 0.3)
	m.spread = 25.0
	m.initial_velocity_min = 0.15
	m.initial_velocity_max = 0.5
	m.gravity = Vector3.ZERO
	m.scale_min = 0.7
	m.scale_max = 1.5
	var fade := Gradient.new()
	fade.set_color(0, Color(1, 1, 1, 0))
	fade.set_color(1, Color(1, 1, 1, 0))
	fade.add_point(0.5, Color(1, 1, 1, 1))
	var ft := GradientTexture1D.new()
	ft.gradient = fade
	m.color_ramp = ft
	mist.process_material = m
	mist.amount = 26
	mist.lifetime = 9.0
	mist.preprocess = 9.0
	mist.draw_pass_1 = Puff.quad(5.0, Color(0.42, 0.50, 0.62, 0.05))
	mist.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mist.visibility_aabb = AABB(Vector3(-16, -5, -16), Vector3(32, 10, 32))
	add_child(mist)
	mist.position.y = 0.6
	mist.layers = 4   # Kept out of the CCTV night light.
	_eaves()

func _apply_quality() -> void:
	super()
	env.volumetric_fog_density = 0.028 * sky.fog
	for r in _rain:
		r.amount_ratio *= sky.rain

## The open barangay needs a little more sky than the view from the store did.
func _tint() -> void:
	super()
	var night := 1.0 - _dawn
	env.ambient_light_energy += 0.16 * night
	env.fog_density = 0.034 * sky.fog - 0.022 * _dawn * sky.fog
	env.fog_light_color = Color("1b2740").lerp(Color("c69a86"), _dawn).lerp(Color("7f93b5"), _flash * 0.5)
	env.background_color = Color("101a2c").lerp(Color("c98f78"), _dawn).lerp(Color("8fa6cc"), _flash * 0.6)
	_sun.light_energy += 0.24 * night

func _process(delta: float) -> void:
	super(delta)
	for i in _panes.size():
		_panes[i][0].visible = _lights_on or i % 5 == 2
