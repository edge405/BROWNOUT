class_name BattleProps
extends Node3D
## Everything on the ground that the battle knows about: the lamp, nests, heaps, builds, shots, fires and what was dropped.

const TINTS := {"kahoy": Color("a37b50"), "bakal": Color("8f979a"), "asin": Color("f2efe6"), "gas": Color("b8452e")}

var battle: Battle
var ghost := Node3D.new()                 ## Outline of what is about to be built.
var _lamp := OmniLight3D.new()
var _mantle: MeshInstance3D
var _halo := OmniLight3D.new()
var _nests: Array[Dictionary] = []
var _piles: Array[Node3D] = []
var _builds := {}
var _shots := {}
var _fires := {}
var _pits := {}
var _pots: Array[Node3D] = []
var _drops := {}
var _tabako: Node3D
var _ghost_kind := ""
var _ghost_mat := StandardMaterial3D.new()
var _t := 0.0
var _lamp_now := 1.0
var flare := 0.0

func setup(b: Battle) -> void:
	battle = b
	_build_lamp()
	_bench()
	for i in b.nests.size():
		_nests.append(_nest(b.nests[i], i))
	for i in b.piles.size():
		_piles.append(_pile(b.piles[i], i))
	for i in b.pots.size():
		_pots.append(_pot(b.pots[i].at, i))
	_tabako = GearMesh.create("tabako")
	add_child(_tabako)
	_tabako.position = Vector3(WatchNights.TABAKO.x, 0.78, WatchNights.TABAKO.y)
	add_child(ghost)
	_ghost_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_ghost_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	ghost.visible = false

func _build_lamp() -> void:
	var at := Vector3(Field.LAMP.x, 0, Field.LAMP.y)
	var b := MeshBatch.new()
	b.box("wood", at + Vector3(0, 0.33, 0), Vector3(0.52, 0.05, 0.52), Color("6d4a30"))
	for x: float in [-0.21, 0.21]:
		for z: float in [-0.21, 0.21]:
			b.box("wood", at + Vector3(x, 0.16, z), Vector3(0.055, 0.32, 0.055), Color("56391f"))
	# A pressure lamp: tank, pump, burner cage, hood.
	b.lathe("metal", at + Vector3(0, 0.355, 0), [[0.0, 0.0], [0.12, 0.004], [0.135, 0.04], [0.13, 0.10], [0.05, 0.135], [0.045, 0.17], [0.0, 0.17]], Color("c9a23e"), 22)
	b.rod("metal", at + Vector3(0.10, 0.42, 0), at + Vector3(0.17, 0.45, 0), 0.010, Color("9a7a2c"), 8)
	for i in 4:
		var a := i * PI * 0.5 + 0.4
		b.rod("metal", at + Vector3(cos(a) * 0.082, 0.52, sin(a) * 0.082), at + Vector3(cos(a) * 0.082, 0.74, sin(a) * 0.082), 0.004, Color("a98b3e"), 6)
	b.lathe("metal", at + Vector3(0, 0.74, 0), [[0.15, 0.0], [0.145, 0.012], [0.07, 0.05], [0.05, 0.10], [0.0, 0.11]], Color("d3d6d2"), 22)
	b.commit(self)
	_mantle = MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.052
	s.height = 0.15
	_mantle.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color("ffe7b0")
	_mantle.material_override = m
	_mantle.position = at + Vector3(0, 0.63, 0)
	_mantle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_mantle)
	_lamp.position = at + Vector3(0, 1.0, 0)
	_lamp.light_color = Color("ffc67a")
	_lamp.omni_range = 9.0
	_lamp.shadow_enabled = true
	_lamp.shadow_bias = 0.04
	add_child(_lamp)
	_halo.position = Vector3(0, 1.7, -1.4)
	_halo.light_color = Color("ffbf70")
	_halo.omni_range = 8.0
	add_child(_halo)

func _bench() -> void:
	var at := Vector3(Field.BENCH.x, 0, Field.BENCH.y - 0.55)
	var b := MeshBatch.new()
	b.box("wood", at + Vector3(0, 0.78, 0), Vector3(1.05, 0.06, 0.46), Color("80603f"))
	for x: float in [-0.46, 0.46]:
		b.box("wood", at + Vector3(x, 0.39, 0), Vector3(0.07, 0.78, 0.40), Color("5e432c"))
	b.box("metal", at + Vector3(-0.32, 0.86, 0.05), Vector3(0.10, 0.11, 0.16), Color("50585c"))
	b.rod("metal", at + Vector3(-0.32, 0.88, 0.12), at + Vector3(-0.32, 0.88, 0.24), 0.010, Color("8c9294"), 8)
	b.rod("wood", at + Vector3(0.05, 0.825, 0.10), at + Vector3(0.30, 0.825, 0.02), 0.013, Color("8a6a44"), 8)
	b.box("metal", at + Vector3(0.31, 0.83, 0.02), Vector3(0.05, 0.045, 0.11), Color("6d7477"), Basis(Vector3.UP, 0.3))
	b.lathe("cement", at + Vector3(0.10, 0.81, -0.11), [[0.0, 0.0], [0.10, 0.0], [0.10, 0.028], [0.0, 0.028]], Color("7f8380"), 18)
	b.commit(self)

func _nest(n: Dictionary, salt: int) -> Dictionary:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(n.at.x, 0, n.at.y)
	var rng := RandomNumberGenerator.new()
	rng.seed = 40 + salt
	var b := MeshBatch.new()
	# An anthill grown wrong: earth, roots, bones, and something wet in the middle.
	b.lathe("mud", Vector3.ZERO, [[0.95, 0.0], [0.80, 0.16], [0.62, 0.42], [0.46, 0.72], [0.30, 0.86], [0.0, 0.80]], Color("6e5a46"), 15)
	for i in 6:
		var a := TAU * i / 6.0 + rng.randf() * 0.5
		var r := rng.randf_range(0.7, 1.15)
		b.lathe("mud", Vector3(cos(a) * r, 0, sin(a) * r), [[0.30, 0.0], [0.22, 0.16], [0.11, 0.34 + rng.randf() * 0.2], [0.0, 0.40 + rng.randf() * 0.2]], Color("5c4a3a"), 9)
	for i in 9:
		var a := TAU * i / 9.0
		var out := Vector3(cos(a), 0, sin(a))
		var last := out * 0.35 + Vector3(0, 0.8, 0)
		for s in 4:
			var next := out * (0.55 + s * 0.30) + Vector3(rng.randf_range(-0.1, 0.1), maxf(0.02, 0.62 - s * 0.22), rng.randf_range(-0.1, 0.1))
			b.rod("bark", last, next, 0.050 - s * 0.009, Color("4a3529"), 7)
			last = next
	for i in 14:
		var a := rng.randf() * TAU
		var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.8, 1.5) + Vector3(0, 0.03, 0)
		var d := Vector3(rng.randf_range(-1, 1), rng.randf_range(0.0, 0.4), rng.randf_range(-1, 1)).normalized() * rng.randf_range(0.10, 0.22)
		b.rod("matte", at, at + d, 0.013, Color("cfc4a6"), 6)
		b.lathe("matte", at + d, [[0.0, -0.018], [0.021, 0.0], [0.0, 0.018]], Color("d8ceb0"), 7)
	b.commit(root)
	var sac := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.36
	s.height = 0.80
	s.radial_segments = 28
	s.rings = 16
	sac.mesh = s
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sac.gdshader")
	m.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	sac.material_override = m
	root.add_child(sac)
	sac.position.y = 0.92
	var l := OmniLight3D.new()
	l.light_color = Color("ff4a2a")
	l.omni_range = 6.0
	root.add_child(l)
	l.position.y = 1.5
	return {root = root, sac = sac, mat = m, light = l, dead = false, hurt = 0.0}

func _pile(p: Dictionary, salt: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(p.at.x, 0, p.at.y)
	root.rotation.y = salt * 1.7
	var b := MeshBatch.new()
	var i := 0
	b.box("wood", Vector3(0, 0.02, 0), Vector3(0.72, 0.035, 0.52), Color("5e4a35"))
	for k: String in p.has:
		var x: float = (i - 0.5 * (p.has.size() - 1)) * 0.36
		match k:
			"kahoy":
				for j in 5:
					b.box("wood", Vector3(x + 0.03 * sin(j * 2.0), 0.065 + (j / 2) * 0.05, -0.05 + (j % 2) * 0.12), Vector3(0.085, 0.04, 0.62), Color("a37b50").darkened(0.08 * (j % 3)), Basis(Vector3.UP, 0.12 * sin(j * 3.0)))
			"bakal":
				b.rod("metal", Vector3(x - 0.10, 0.06, -0.2), Vector3(x + 0.06, 0.10, 0.22), 0.022, Color("8f979a"), 9)
				b.rod("metal", Vector3(x + 0.10, 0.06, -0.18), Vector3(x - 0.02, 0.13, 0.2), 0.017, Color("7a6a5a"), 9)
				b.lathe("metal", Vector3(x, 0.04, 0.02), [[0.0, 0.0], [0.08, 0.0], [0.09, 0.12], [0.075, 0.12], [0.07, 0.02], [0.0, 0.02]], Color("a2a8a8"), 14)
			"asin":
				b.lathe("matte", Vector3(x, 0.03, 0.04), [[0.0, 0.0], [0.13, 0.02], [0.15, 0.12], [0.10, 0.22], [0.05, 0.27], [0.07, 0.31], [0.0, 0.29]], Color("e6e1d2"), 13)
			"gas":
				b.box("plastic", Vector3(x, 0.19, 0), Vector3(0.20, 0.32, 0.26), Color("b8452e"), Basis(Vector3.UP, 0.3), 0.03)
				b.tube("dark", Vector3(x + 0.05, 0.37, 0.06), 0.026, 0.05, Color("26211d"), Basis.IDENTITY, 10)
		i += 1
	b.commit(root)
	var glint := _glint(Color("ffd48a"), 0.34)
	root.add_child(glint)
	glint.position.y = 0.55
	glint.name = "glint"
	return root

## A cooking pot with its lid hung under three bamboo poles, and a ladle to beat it with.
func _pot(at: Vector2, salt: int) -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(at.x, 0, at.y)
	root.rotation.y = salt * 1.3
	var b := MeshBatch.new()
	for i in 3:
		var a := TAU * i / 3.0
		b.rod("wood", Vector3(cos(a) * 0.46, 0, sin(a) * 0.46), Vector3(-cos(a) * 0.05, 1.62, -sin(a) * 0.05), 0.021, Color("9c8650"), 8)
		b.rod("wood", Vector3(cos(a) * 0.012, 1.46, sin(a) * 0.012), Vector3(cos(a + 1.0) * 0.05, 1.54, sin(a + 1.0) * 0.05), 0.012, Color("5a4a30"), 6)
	b.commit(root)
	var hung := Node3D.new()
	hung.name = "hung"
	root.add_child(hung)
	hung.position.y = 1.44
	b = MeshBatch.new()
	b.rod("dark", Vector3.ZERO, Vector3(0, -0.26, 0), 0.006, Color("3a342c"), 5)
	for x: float in [-0.17, 0.17]:
		b.rod("metal", Vector3(0, -0.26, 0), Vector3(x, -0.42, 0), 0.005, Color("6a6a66"), 5)
	var tin := [Color("b9bdbb"), Color("a9a49a"), Color("c2b48e")][salt % 3] as Color
	b.lathe("metal", Vector3(0, -0.70, 0), [[0.0, 0.0], [0.13, 0.006], [0.185, 0.05], [0.205, 0.14], [0.195, 0.25], [0.215, 0.27], [0.20, 0.275], [0.18, 0.25], [0.18, 0.06], [0.0, 0.03]], tin, 24)
	b.lathe("dark", Vector3(0, -0.704, 0), [[0.0, 0.0], [0.14, 0.004], [0.193, 0.05], [0.202, 0.075]], Color("1c1815"), 24)
	for x: float in [-1.0, 1.0]:
		b.rod("metal", Vector3(x * 0.20, -0.45, -0.04), Vector3(x * 0.245, -0.45, 0.0), 0.007, tin, 6)
		b.rod("metal", Vector3(x * 0.245, -0.45, 0.0), Vector3(x * 0.20, -0.45, 0.04), 0.007, tin, 6)
	b.rod("dark", Vector3(0.05, -0.24, 0.06), Vector3(0.14, -0.40, 0.23), 0.003, Color("3a342c"), 5)
	b.rod("wood", Vector3(0.14, -0.40, 0.23), Vector3(0.10, -0.72, 0.245), 0.011, Color("7c5a36"), 7)
	b.lathe("metal", Vector3(0.10, -0.76, 0.245), [[0.0, 0.0], [0.035, 0.01], [0.045, 0.035], [0.0, 0.03]], Color("8f9492"), 12)
	b.commit(hung)
	var glint := _glint(Color("ffd48a"), 0.62)
	root.add_child(glint)
	glint.position.y = 0.92
	glint.name = "glint"
	glint.visible = false
	return root

## Set swinging by a blow.
func clang(i: int) -> void:
	_pots[i].set_meta("swing", 1.0)

func _sync_pots(delta: float) -> void:
	var wanted := battle.boss is Serpent and (battle.boss as Serpent).hears() and battle.over == ""
	for i in _pots.size():
		var swing: float = _pots[i].get_meta("swing", 0.0) * exp(-0.8 * delta)
		_pots[i].set_meta("swing", swing)
		var hung: Node3D = _pots[i].get_node("hung")
		hung.rotation = Vector3(0.45 * swing * sin(_t * 5.2 + i), 0, 0.30 * swing * cos(_t * 4.3) + 0.02 * sin(_t * 1.1 + i * 2.0))
		var g: Node3D = _pots[i].get_node("glint")
		g.visible = wanted and battle.pots[i].rest <= 0.0
		g.scale = Vector3.ONE * (0.8 + 0.35 * sin(_t * 5.0 + i))

func _glint(c: Color, size: float) -> MeshInstance3D:
	var g := MeshInstance3D.new()
	var q := Puff.quad(size, Color(c, 0.55))
	(q.material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	(q.material as StandardMaterial3D).blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	(q.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	g.mesh = q
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g

static func make_build(kind: String) -> Node3D:
	var root := Node3D.new()
	var b := MeshBatch.new()
	match kind:
		"harang":
			for i in 5:
				b.box("wood", Vector3(0, 0.16 + i * 0.20, 0.05 * (-1.0 if i % 2 else 1.0)), Vector3(2.1, 0.15, 0.05), Color("a37b50").darkened(0.07 * (i % 3)), Basis(Vector3.BACK, 0.05 * sin(i * 2.3)))
			for x: float in [-0.85, 0.0, 0.85]:
				b.box("wood", Vector3(x, 0.55, 0), Vector3(0.10, 1.12, 0.09), Color("6d4e34"))
				b.box("wood", Vector3(x, 0.42, -0.22), Vector3(0.08, 1.0, 0.07), Color("5f432c"), Basis(Vector3.RIGHT, 0.5))
			for i in 7:
				b.rod("wood", Vector3(-0.95 + i * 0.32, 0.72, 0.02), Vector3(-0.95 + i * 0.32 + 0.05, 1.22, -0.30 - 0.05 * (i % 2)), 0.022, Color("b59a5e"), 7)
		"suyak":
			for i in 5:
				for j in 4:
					var at := Vector3(-0.68 + i * 0.34 + 0.05 * sin(j * 5.0 + i), 0, -0.48 + j * 0.32)
					b.rod("wood", at, at + Vector3(0.05 * sin(i * 3.0 + j), 0.34 + 0.05 * sin(i + j * 2.0), -0.13), 0.017, Color("b8a062"), 6)
					b.rod("wood", at + Vector3(0.04 * sin(i * 3.0 + j), 0.29, -0.11), at + Vector3(0.06 * sin(i * 3.0 + j), 0.43, -0.17), 0.007, Color("e0cf9a"), 5)
			b.box("wood", Vector3(0, 0.03, -0.5), Vector3(1.6, 0.06, 0.07), Color("6d4e34"))
			b.box("wood", Vector3(0, 0.03, 0.5), Vector3(1.6, 0.06, 0.07), Color("6d4e34"))
		"guhit":
			for i in 60:
				var x := -1.15 + 2.3 * i / 59.0
				b.box("glow", Vector3(x, 0.012 + 0.006 * sin(i * 3.1), 0.035 * sin(i * 1.9)), Vector3(0.07, 0.018, 0.10 + 0.04 * sin(i * 2.3)), Color("d9d8d2"), Basis(Vector3.UP, i * 0.7))
		"sulo":
			b.rod("wood", Vector3(0, 0, 0), Vector3(0, 1.55, 0), 0.032, Color("7a5a3a"), 9)
			for i in 3:
				var a := i * TAU / 3.0
				b.rod("wood", Vector3(cos(a) * 0.28, 0, sin(a) * 0.28), Vector3(0, 0.55, 0), 0.020, Color("5f432c"), 7)
			b.lathe("dark", Vector3(0, 1.52, 0), [[0.0, 0.0], [0.065, 0.0], [0.075, 0.16], [0.0, 0.17]], Color("2a211a"), 12)
	b.commit(root)
	return root

# --- each frame

func update(delta: float) -> void:
	_t += delta
	flare = maxf(0.0, flare - delta * 1.6)
	var level := battle.lamp / Battle.LAMP
	_lamp_now = lerpf(_lamp_now, level, 1.0 - exp(-4.0 * delta))
	var gutter := 1.0 - (0.35 * maxf(0.0, sin(_t * 13.0) * sin(_t * 7.3)) if level < 0.3 else 0.05 * sin(_t * 9.0))
	_lamp.light_energy = (0.35 + 2.4 * _lamp_now) * gutter * (1.0 + flare)
	_halo.light_energy = 1.5 * _lamp_now * gutter
	(_mantle.material_override as StandardMaterial3D).albedo_color = Color("ff9a4a").lerp(Color("fff2cf"), _lamp_now) * (0.5 + _lamp_now) * gutter
	for i in _nests.size():
		_show_nest(_nests[i], battle.nests[i], delta)
	for i in _piles.size():
		if battle.piles[i].taken == _piles[i].visible:
			_piles[i].visible = not battle.piles[i].taken
		elif _piles[i].visible:
			_piles[i].get_node("glint").scale = Vector3.ONE * (0.75 + 0.35 * sin(_t * 2.6 + i))
	_tabako.visible = battle.tabako_left
	_sync_builds()
	_sync_shots(delta)
	_sync_fires(delta)
	_sync_pits()
	_sync_pots(delta)
	_sync_drops()

func _show_nest(v: Dictionary, n: Dictionary, delta: float) -> void:
	v.hurt = maxf(0.0, v.hurt - delta * 4.0)
	if n.dead and not v.dead:
		v.dead = true
		var tw := create_tween()
		tw.tween_property(v.sac, "scale", Vector3(1.7, 0.10, 1.7), 0.35).set_ease(Tween.EASE_OUT)
		tw.tween_property(v.light, "light_energy", 0.0, 0.8)
	if n.dead:
		return
	var beat := pow(maxf(0.0, sin(_t * (2.4 if not n.woken else 4.2))), 6.0)
	v.sac.scale = Vector3.ONE * (1.0 + 0.10 * beat - 0.16 * v.hurt)
	v.light.light_energy = 0.9 + 1.1 * beat + 2.0 * v.hurt
	v.mat.set_shader_parameter("beat", beat)
	v.mat.set_shader_parameter("hurt", v.hurt)

## A nest has come back in another place.
func replant(i: int) -> void:
	_nests[i].root.queue_free()
	_nests[i] = _nest(battle.nests[i], i + battle.tally.nests * 3)

func nest_hurt(i: int) -> void:
	_nests[i].hurt = 1.0

func _sync_builds() -> void:
	for id: int in battle.builds:
		if not _builds.has(id):
			var b: Dictionary = battle.builds[id]
			var n := make_build(b.kind)
			add_child(n)
			n.position = Vector3(b.pos.x, 0, b.pos.y)
			n.rotation.y = b.turn
			n.scale = Vector3(1, 0.05, 1)
			create_tween().tween_property(n, "scale", Vector3.ONE, 0.28).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			if b.kind == "sulo":
				var l := OmniLight3D.new()
				l.light_color = Color("ff9a45")
				l.omni_range = Armory.BUILDS.sulo.radius + 1.5
				l.light_energy = 2.2
				l.name = "light"
				n.add_child(l)
				l.position.y = 1.9
				var f := WatchFx.flames(0.05, 16)
				n.add_child(f)
				f.position.y = 1.72
			_builds[id] = n
	for id: int in _builds.keys():
		if not battle.builds.has(id):
			_builds[id].queue_free()
			_builds.erase(id)
		elif battle.builds[id].kind == "sulo":
			(_builds[id].get_node("light") as OmniLight3D).light_energy = 2.0 + 0.4 * sin(_t * 11.0 + id)
		elif battle.builds[id].kind == "harang":
			var hurt: float = 1.0 - battle.builds[id].hp / battle.builds[id].most
			_builds[id].rotation.x = -0.35 * hurt * hurt

const CLOUD := 22
func _cloud() -> MultiMeshInstance3D:
	var c := MultiMeshInstance3D.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = WeaverBody.insect(0.034)
	mm.instance_count = CLOUD
	c.multimesh = mm
	c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	c.custom_aabb = AABB(Vector3.ONE * -0.5, Vector3.ONE)
	return c

func _churn(c: MultiMeshInstance3D, seed_: int) -> void:
	for i in CLOUD:
		var a := _t * (7.0 + i % 5) * (1.0 if i % 2 else -1.0) + i * 2.4 + seed_
		var at := Vector3(cos(a), sin(a * 0.7 + i), sin(a)) * (0.08 + 0.011 * i)
		c.multimesh.set_instance_transform(i, Transform3D(Basis(Vector3.UP, -a) * Basis(Vector3.FORWARD, 0.8 * sin(_t * 50.0 + i)), at))

func _sync_shots(_delta: float) -> void:
	var live := {}
	for s: Dictionary in battle.shots:
		live[s.id] = true
		if not _shots.has(s.id):
			var n: Node3D
			if s.kind == "bote":
				n = WeaponMesh.build("bote")
				var f := WatchFx.flames(0.02, 8)
				n.add_child(f)
				f.position.y = 0.16
				f.scale = Vector3.ONE * 0.5
			elif s.kind == "apoy":
				n = Node3D.new()
				var f := WatchFx.flames(0.05, 46)      # close together, so that the trail holds in flight
				f.lifetime = 0.24
				f.initial_velocity_min = 0.1
				f.initial_velocity_max = 0.6
				f.scale_amount_min = 0.35
				f.scale_amount_max = 0.75
				var core := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = 0.09
				ball.height = 0.18
				ball.radial_segments = 12
				ball.rings = 6
				var hot := StandardMaterial3D.new()
				hot.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				hot.albedo_color = Color(2.2, 1.6, 0.8)
				core.mesh = ball
				core.material_override = hot
				core.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				n.add_child(core)
				n.add_child(f)
				var l := OmniLight3D.new()
				l.light_color = Color("ff9040")
				l.omni_range = 5.0
				l.light_energy = 2.0
				n.add_child(l)
			elif s.kind == "kulisap":
				n = Node3D.new()
				n.add_child(_cloud())
				var l := OmniLight3D.new()            # a sick glow, so that it can be seen coming in the dark
				l.light_color = Color("b4d84a")
				l.omni_range = 1.6
				l.light_energy = 0.9
				n.add_child(l)
			elif s.kind == "tubig":
				n = Node3D.new()
				var m := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = 0.19
				ball.height = 0.38
				ball.radial_segments = 14
				ball.rings = 8
				m.mesh = ball
				var water := StandardMaterial3D.new()
				water.albedo_color = Color(0.15, 0.24, 0.27)
				water.roughness = 0.06
				water.emission_enabled = true          # it has been where the lights are
				water.emission = Color(0.04, 0.09, 0.11)
				water.rim_enabled = true
				m.material_override = water
				n.add_child(m)
				var l := OmniLight3D.new()
				l.light_color = Color("8fd0dc")
				l.omni_range = 2.2
				l.light_energy = 0.8
				n.add_child(l)
			else:
				var m := MeshInstance3D.new()
				var ball := SphereMesh.new()
				ball.radius = 0.028 if s.kind == "bala" else 0.17
				ball.height = ball.radius * 2.0
				ball.radial_segments = 10
				ball.rings = 6
				m.mesh = ball
				var mat := StandardMaterial3D.new()
				mat.albedo_color = Color("c9c6bd") if s.kind == "bala" else Color("6d665c")
				if s.kind == "bala":
					mat.emission_enabled = true
					mat.emission = Color("8a8576")
				m.material_override = mat
				n = m
			add_child(n)
			_shots[s.id] = n
		_shots[s.id].position = s.at
		if s.kind == "kulisap":
			_churn(_shots[s.id].get_child(0), s.id)
		elif not s.kind in ["bala", "apoy"]:
			_shots[s.id].rotation += Vector3(0.17, 0.05, 0.02)
	for id: int in _shots.keys():
		if not live.has(id):
			_shots[id].queue_free()
			_shots.erase(id)

## Where the ground is about to open: a red ring that fills. Drawn over the mud, so it reads in any light.
func _sync_pits() -> void:
	var live := {}
	for p: Dictionary in battle.pits:
		live[p.id] = true
		if not _pits.has(p.id):
			var m := MeshInstance3D.new()
			var q := PlaneMesh.new()
			q.size = Vector2.ONE * p.r * 2.0
			var s := ShaderMaterial.new()
			s.shader = preload("res://shaders/pit.gdshader")
			m.mesh = q
			m.material_override = s
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			m.position = Vector3(p.at.x, 0.06, p.at.y)
			_pits[p.id] = m
		((_pits[p.id] as MeshInstance3D).material_override as ShaderMaterial).set_shader_parameter("fill", 1.0 - p.left / p.long)
	for id: int in _pits.keys():
		if not live.has(id):
			_pits[id].queue_free()
			_pits.erase(id)

func _sync_fires(_delta: float) -> void:
	var live := {}
	for p: Dictionary in battle.fires:
		live[p.id] = true
		if not _fires.has(p.id):
			var n := Node3D.new()
			add_child(n)
			n.position = Vector3(p.at.x, 0.1, p.at.y)
			var f := WatchFx.flames(p.r * 0.62, 70)
			f.scale_amount_max = 2.6
			f.scale_amount_min = 1.0
			n.add_child(f)
			var l := OmniLight3D.new()
			l.light_color = Color("ff7a2a")
			l.omni_range = p.r * 4.0
			l.position.y = 0.9
			l.name = "light"
			n.add_child(l)
			f.name = "fire"
			_fires[p.id] = n
		var l: OmniLight3D = _fires[p.id].get_node("light")
		l.light_energy = (3.4 + sin(_t * 17.0) * 0.6) * clampf(p.left, 0.0, 1.0)
		if p.left < 0.5:
			(_fires[p.id].get_node("fire") as CPUParticles3D).emitting = false
	for id: int in _fires.keys():
		if not live.has(id):
			_fires[id].queue_free()
			_fires.erase(id)

func _sync_drops() -> void:
	var live := {}
	for d: Dictionary in battle.drops:
		live[d.id] = true
		if not _drops.has(d.id):
			var n := Node3D.new()
			add_child(n)
			n.position = Vector3(d.at.x, 0, d.at.y)
			var b := MeshBatch.new()
			b.lathe("matte", Vector3(0, 0.02, 0), [[0.0, 0.0], [0.09, 0.02], [0.10, 0.09], [0.04, 0.16], [0.06, 0.20], [0.0, 0.18]], TINTS[d.what], 11)
			b.commit(n)
			var g := _glint(TINTS[d.what].lightened(0.3), 0.42)
			n.add_child(g)
			g.position.y = 0.3
			_drops[d.id] = n
		_drops[d.id].rotation.y = _t
	for id: int in _drops.keys():
		if not live.has(id):
			_drops[id].queue_free()
			_drops.erase(id)

## Shows where a build would stand, green or red.
func preview(kind: String, at: Vector2, turn: float, fine: bool) -> void:
	ghost.visible = kind != ""
	if kind == "":
		return
	if _ghost_kind != kind:
		_ghost_kind = kind
		for c in ghost.get_children():
			c.free()
		var n := make_build(kind)
		ghost.add_child(n)
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			m.material_override = _ghost_mat
			m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ghost.position = Vector3(at.x, 0.01, at.y)
	ghost.rotation.y = 0.0 if absf(sin(turn)) <= 0.7071 else PI * 0.5
	_ghost_mat.albedo_color = Color(0.45, 0.95, 0.55, 0.38) if fine else Color(1.0, 0.30, 0.22, 0.38)
