class_name TownProps
extends Node3D
## Things that come and go during a night: candles on the ground, salt, dropped bags, papers, tools on their pegs,
## the camera monitor and the money on the counter.

var store: Store
var _spots := {candles = [], wards = [], packs = []}
var _papers := {}
var _pegs := {}
var _money := MoneyProp.new()
var _laid := false
var _leaf := false
var _screen: MeshInstance3D    ## Only made when there is a CCTV.
var _shake := 0.0

func setup(to: Store, s: Dictionary) -> void:
	store = to
	add_child(_money)
	_money.position = Snapshot.MONEY_AT
	var map := TownMap.shared()
	for i: int in s.sites:
		var p := Node3D.new()
		add_child(p)
		p.position = TownMap.SITES[i]
		p.rotation.y = i * 1.7
		var b := MeshBatch.new()
		b.box("matte", Vector3(0, 0.006, 0), Vector3(0.21, 0.004, 0.28), Color("d9cda8"), Basis(Vector3.BACK, 0.04), 0.0)
		b.box("matte", Vector3(0.02, 0.012, 0.01), Vector3(0.15, 0.004, 0.10), Color("6d5a40"), Basis(Vector3.UP, 0.3), 0.0)
		b.commit(p)
		# A thin glint so sharp eyes are rewarded, not pixel hunting.
		var glint := MeshInstance3D.new()
		glint.mesh = Puff.quad(0.34, Color(0.95, 0.84, 0.60, 0.20))
		((glint.mesh as QuadMesh).material as StandardMaterial3D).shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		((glint.mesh as QuadMesh).material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
		glint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		p.add_child(glint)
		glint.position.y = 0.16
		glint.name = "Glint"
		_papers[i] = p
	for id: String in Gear.PEGS:
		var g := GearMesh.create(id)
		add_child(g)
		var at: Vector3 = map.targets[map.by_key["gear:" + id]].at
		g.position = at - Vector3(0, 0.08, 0.02)
		g.rotation = Vector3(0, PI, PI if id == "pagi" else 0.0)
		if id == "pagi":
			g.position.y = at.y + 0.35
		_pegs[id] = g
	if s.cctv:
		_monitor(map.targets[map.by_key["cctv:"]].at)

func _monitor(at: Vector3) -> void:
	var b := MeshBatch.new()
	var turn := Basis(Vector3.UP, 0.75)
	b.box("plastic", at + turn * Vector3(0, 0, -0.10), Vector3(0.40, 0.33, 0.30), Color("2b2d31"), turn, 0.02)
	b.box("plastic", at + turn * Vector3(0, -0.175, -0.10), Vector3(0.26, 0.03, 0.26), Color("1f2024"), turn)
	b.commit(self)
	var q := QuadMesh.new()
	q.size = Vector2(0.33, 0.25)
	_screen = MeshInstance3D.new()
	_screen.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/monitor.gdshader")
	_screen.material_override = m
	_screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_screen)
	_screen.transform = Transform3D(turn, at + turn * Vector3(0, 0.005, 0.053))

func update(s: Dictionary, eye: Vector3, delta: float) -> void:
	for kind: String in _spots:
		_sync(kind, s[kind])
	for i: int in _papers.keys():
		if not i in s.sites:
			_papers[i].queue_free()
			_papers.erase(i)
		else:
			var d: float = _papers[i].position.distance_to(eye)
			var g: Node3D = _papers[i].get_node("Glint")
			g.visible = d < 13.0
			g.scale = Vector3.ONE * (0.75 + 0.25 * sin(Time.get_ticks_msec() * 0.003 + i))
	for id: String in _pegs:
		_pegs[id].visible = int(s.gear.get(id, 0)) > 0
	for id: String in s.stock:
		store.stock.set_count(id, int(s.stock[id]))
	store.shutter.set_closed(s.shut > 0.5 or s.raise == false)
	store.generator.set_running(s.gen[0])
	store.generator.set_cans(s.gen[2])
	store.generator.pull(maxf(0.0, s.gen[3]))
	store.altar.set_lit(s.run[3])
	if _screen:
		(_screen.material_override as ShaderMaterial).set_shader_parameter("on", 1.0 if s.lit else 0.0)
	var waiting: bool = s.phase == TownCounter.Phase.WAITING and s.shut < 0.5
	if waiting != _laid:
		_laid = waiting
		_leaf = false
		if waiting:
			_money.lay(false)
		else:
			_money.clear_away()
	if s.leaf and not _leaf:
		_leaf = true
		_money.lay(true)
	_money.reveal(s.leaf, delta)

func _sync(kind: String, list: Array) -> void:
	var have: Array = _spots[kind]
	while have.size() > list.size():
		(have.pop_back() as Node3D).queue_free()
	while have.size() < list.size():
		var n := Node3D.new()
		add_child(n)
		match kind:
			"candles": _candle(n)
			"wards": _salt(n)
			"packs": n.add_child(GearMesh.create("bayong"))
		have.append(n)
	for i in list.size():
		have[i].position = Vector3(list[i][0], 0.0, list[i][1])

func _candle(n: Node3D) -> void:
	var b := MeshBatch.new()
	b.lathe("plastic", Vector3.ZERO, [[0.0, 0.0], [0.045, 0.0], [0.047, 0.012], [0.02, 0.014], [0.019, 0.13], [0.0, 0.13]], Color("e8dfc6"), 12)
	b.commit(n)
	var f := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.036, 0.075)
	f.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/flame.gdshader")
	f.material_override = m
	f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.add_child(f)
	f.position.y = 0.165
	var l := OmniLight3D.new()
	l.light_color = Color("ff9f4e")
	l.omni_range = 4.6
	l.light_energy = 1.5
	n.add_child(l)
	l.position.y = 0.35

func _salt(n: Node3D) -> void:
	var b := MeshBatch.new()
	for i in 46:
		var a := i * 2.4
		var r := sqrt(i / 46.0) * 0.55
		b.box("matte", Vector3(cos(a) * r, 0.004, sin(a) * r), Vector3(0.10, 0.005, 0.07) * (1.2 - r), Color("eceae2"), Basis(Vector3.UP, a), 0.0)
	b.commit(n, false)

## Money and salt never lie: this is where the bills are for the lamp.
func money() -> MoneyProp:
	return _money
