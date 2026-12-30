class_name BattleCast
extends Node3D
## Bodies for everything alive in the battle, moved smoothly between ticks, with the sounds and warnings that belong to them.

static var BODIES := {tiyanak = ImpBody, aso = HoundBody, tikbalang = HorseBody, multo = PhantomBody, kapre = GiantBody, balo = WidowBody, kalahati = HalfBody, santelmo = FlameBody, barang = WeaverBody, larawan = WeaverBody, manika = DollBody,
	bakunawa = SerpentBody, lunok = BellyBody, sigbin = SigbinBody}
const FAR := 46.0
const DEATH := 1.5
const ROOM := 0.72                   ## Metres between a neighbour and a player.
const RIM := 1 << 7                  ## A layer only creatures are on, for the light that draws their edge.

var battle: Battle
var eye: Node3D
var fx: WatchFx
var bodies := {}                     ## Beast id to body.
var _was := {}                       ## Id to the row before.
var _now := {}
var _dying: Array = []
var _glint := {}
var _step := {}
var _next := {}
var partner := ""                    ## What the other player is called.
var _mates := {}
var _guest: Visitor
var _aside := 0.0                   ## Which way the neighbour at the window has stepped, to let someone climb out.
var _pool := {}
var _rim := DirectionalLight3D.new()  ## Moonlight from behind them, wherever the player looks: dark shapes stay readable.

func setup(b: Battle, camera: Node3D, effects: WatchFx) -> void:
	battle = b
	eye = camera
	fx = effects
	_rim.light_color = Color("9fc0ff")
	_rim.light_energy = 2.2
	_rim.light_specular = 0.6
	_rim.light_volumetric_fog_energy = 0.0
	_rim.light_cull_mask = RIM
	_rim.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	add_child(_rim)

## Builds one of each behind the opening card, so nothing stutters when it first appears.
## Draws one of each kind once, inside the hall across the lane, so that none is seen and none stutters when it comes.
func warm(kinds: Array, at: Vector3) -> void:
	Materials.ready_people()
	for k: String in kinds:
		if _pool.has(k):
			continue
		var b := _make(k)
		b.position = at
		b.state = "circle"
		_pool[k] = [b]

func cool() -> void:
	for k: String in _pool:
		for b: Node3D in _pool[k]:
			b.visible = false
			b.position.y = -30.0

func _make(kind: String) -> TownBody:
	var b: TownBody = BODIES[kind].new() if kind != "larawan" else WeaverBody.new(true)
	b.position.y = -30.0                # its first sparks fly before it is put in its place
	add_child(b)
	b.watch = eye
	for m in b.find_children("*", "GeometryInstance3D", true, false):
		m.layers |= RIM
	return b

## Called once after every simulation tick.
func tick() -> void:
	_was = _now
	_now = {}
	for b in battle.beasts:
		_now[b.id] = b.row()

func update(alpha: float, delta: float) -> void:
	_rim.global_rotation = Vector3(-0.6, eye.global_rotation.y + PI + 0.5, 0.0)
	for id: int in _now:
		var r: Array = _now[id]
		var a: Array = _was.get(id, r)
		if not bodies.has(id):
			var spare: Array = _pool.get(r[1], [])
			if spare.is_empty():
				bodies[id] = _make(r[1])
			else:
				bodies[id] = spare.pop_back()
				bodies[id].visible = true
			_glint[id] = _spark()
		_show(id, bodies[id], a, r, alpha, delta)
	for id: int in bodies.keys():
		if not _now.has(id):
			bury(id, false)
	for d: Array in _dying.duplicate():
		d[1] += delta / DEATH
		if d[1] >= 1.0:
			d[0].queue_free()
			_dying.erase(d)
		elif d[0].has_method("dying"):
			d[0].dying(d[1])
		else:
			d[0].scale = Vector3.ONE * maxf(0.01, 1.0 - d[1])
	_mates_update(alpha, delta)
	_guest_update(delta)

func bury(id: int, slow: bool) -> void:
	if not bodies.has(id):
		return
	var b: TownBody = bodies[id]
	bodies.erase(id)
	_glint[id].queue_free()
	_glint.erase(id)
	if slow:
		b.state = "stun"
		b.pace = 0.0
		_dying.append([b, 0.0])
	else:
		b.queue_free()

func _show(id: int, b: TownBody, a: Array, r: Array, alpha: float, delta: float) -> void:
	var at := Vector3(lerpf(a[2], r[2], alpha), lerpf(a[4], r[4], alpha), lerpf(a[3], r[3], alpha))
	var kind: String = r[1]
	if kind == "kapre" and r[6] == "lie":
		var side: float = TownMap.TREE_SIDE[0]
		at = Vector3(TownMap.TREES[0].x + 0.05, 3.12, TownMap.TREES[0].y + side * (TownMap.TREE_R[0] + 0.55))
		b.rotation.y = 0.0 if side > 0.0 else PI
	else:
		b.rotation.y = lerp_angle(b.rotation.y, r[5] + PI, 1.0 - exp(-18.0 * delta))
	if b.position.distance_to(at) > 3.0:
		b.position = at
		b.rotation.y = r[5] + PI
	if kind == "kapre" and b.position.y > at.y + 0.05:
		at.y = maxf(at.y, b.position.y - 9.0 * delta)      # jumps down from the branch
	b.position = at
	b.watch = eye
	b.state = r[6]
	b.pace = r[11]
	var far := at.distance_to(eye.global_position)
	b.visible = far < FAR
	if kind != "kalahati":
		var p := clampf(float(r[7]) / maxf(float(r[8]), 0.01), 0.0, 1.0)
		b.set("p", p)
		b.set("since", r[7])
		b.set("blow", r[9])
		b.set("lit", r[12])
	if b is WidowBody:
		(b as WidowBody).stage = r[16]
		(b as WidowBody).whole = r[17] == 1
		if (b as WidowBody).beat > 0.0 and far < 44.0:
			Sfx.at("wing", b.position, 4.0, randf_range(0.8, 1.0))
	elif kind == "barang":
		(b as WeaverBody).stage = r[16]
		(b as WeaverBody).dolls = r[17]
	elif b is SerpentBody:
		var s := b as SerpentBody
		s.stage = r[16]
		s.up = r[19] == 1
		s.glow = lerpf(a[18], r[18], alpha)
		var was: PackedVector3Array = a[17]
		s.coil = r[17]
		for i in s.coil.size():
			s.coil[i] = was[i].lerp(s.coil[i], alpha)
	elif b is GiantBody:
		(b as GiantBody).friend = r[14] == 1
	_warn(id, b, r)
	_voice(id, b, r, far, delta)
	if r[13] > 0.0 and randf() < delta * 14.0:
		fx.burst("embers", b.position + Vector3(randf_range(-0.3, 0.3), randf_range(0.2, 1.2), randf_range(-0.3, 0.3)), Vector3.UP, 0.12)

## A star at the body as a blow winds up: pale when it can be turned aside, red when it cannot. It flares as the blow falls.
func _spark() -> MeshInstance3D:
	var g := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/glint.gdshader")
	q.material = m
	g.mesh = q
	g.visible = false
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(g)
	return g

func _warn(id: int, b: TownBody, r: Array) -> void:
	var g: MeshInstance3D = _glint[id]
	var winding: bool = r[6] == "wind" and r[14] == 0
	g.visible = winding
	if not winding:
		return
	var red: bool = Bestiary.attack(r[1], r[9]).red
	var p := clampf(r[7] / r[8], 0.0, 1.0)
	var left: float = r[8] - r[7]
	g.global_position = b.position + Vector3(0, float(Bestiary.ALL[r[1]].high) * 0.86, 0) + (eye.global_position - b.position).normalized() * 0.45
	var m: ShaderMaterial = (g.mesh as QuadMesh).material
	m.set_shader_parameter("tint", Color(1.0, 0.10, 0.05) if red else Color(1.0, 0.90, 0.62))
	m.set_shader_parameter("ring", p)
	m.set_shader_parameter("power", 1.0 if left < 0.20 else 0.35 + 0.35 * p)
	# Sized for the eye, not the street: never lost far off, never a wall of light up close.
	var far := eye.global_position.distance_to(g.global_position)
	g.scale = Vector3.ONE * clampf(far * 0.13, 0.13, 1.1) * (1.45 if left < 0.20 else 1.0)

func _voice(id: int, b: TownBody, r: Array, far: float, delta: float) -> void:
	if far > 28.0:
		return
	_step[id] = float(_step.get(id, 0.0)) + r[11] * delta
	var stride: float = {"aso": 1.5, "tiyanak": 0.8, "tikbalang": 1.35, "kapre": 1.5, "balo": 0.8, "barang": 0.9, "larawan": 0.9, "sigbin": 1.1, "bakunawa": 2.4}.get(r[1], 99.0)
	if _step[id] > stride and r[4] < 1.0 and r[6] != "lie":
		_step[id] = 0.0
		match r[1]:
			"aso": Sfx.at("paws", b.position, -8.0, randf_range(0.9, 1.1))
			"tiyanak": Sfx.any("mud", 3, b.position, -16.0)
			"tikbalang": Sfx.any("hoof", 2, b.position, 1.0)
			"kapre": Sfx.at("thud", b.position, 0.0, randf_range(0.6, 0.7))
			"balo": Sfx.any("mud", 3, b.position, -8.0)
			"sigbin": Sfx.at("paws", b.position, -10.0, randf_range(0.7, 0.8))
			"bakunawa": Sfx.at("drag", b.position, 0.0, randf_range(0.9, 1.1))
			"barang", "larawan": Sfx.at("knock", b.position, -12.0, randf_range(0.75, 0.85))
	_next[id] = float(_next.get(id, randf_range(0.5, 4.0))) - delta
	if _next[id] <= 0.0:
		_next[id] = randf_range(2.6, 6.5)
		var top := b.position + Vector3.UP
		if r[6] == "lie":
			if r[1] == "tiyanak":
				Sfx.at("bata", top, 2.0, randf_range(1.0, 1.15))
				_next[id] = randf_range(2.0, 3.4)
			return
		match r[1]:
			"aso": Sfx.any("growl", 2, top, -3.0)
			"tiyanak": Sfx.at("bata", top, -4.0, randf_range(1.3, 1.5))
			"multo": Sfx.at("weep", top, -2.0, randf_range(0.9, 1.05))
			"kapre": Sfx.at("kapre_rumble", top, 0.0)
			"balo": Sfx.at("hiss", top, 2.0, randf_range(0.8, 0.95))
			"santelmo": Sfx.at("santelmo", top, 0.0, randf_range(0.9, 1.15))
			"barang", "larawan": Sfx.at("kulisap", top, -2.0, randf_range(0.9, 1.05))
			"sigbin": Sfx.at("clap_ears", top, -4.0, randf_range(0.9, 1.1))
			"bakunawa": Sfx.at("serpent", top, 2.0, randf_range(0.8, 0.95))
			"manika": Sfx.at("creak", top, -10.0, randf_range(1.2, 1.5))

func hit(id: int, from: Vector3, power: float) -> void:
	if bodies.has(id) and bodies[id].has_method("struck"):
		var b: Node3D = bodies[id]
		var d := b.global_position - from
		d.y = 0.0
		b.struck(d.normalized(), power)
	elif bodies.has(id) and bodies[id] is BellyBody:
		for o: Node3D in bodies.values():
			if o is SerpentBody:
				(o as SerpentBody).belly_struck()

func head_of(id: int) -> Vector3:
	if not bodies.has(id):
		return Vector3.ZERO
	return bodies[id].global_position + Vector3(0, float(Bestiary.ALL[_now[id][1]].high) if _now.has(id) else 1.5, 0)

# --- people

func _mates_update(_alpha: float, delta: float) -> void:
	for id: int in _mates.keys():
		if not battle.fighters.has(id):
			_mates[id].queue_free()
			_mates.erase(id)
	for f: Fighter in battle.fighters.values():
		if f.id == battle.get_meta("me", 1):
			continue
		if not _mates.has(f.id):
			var m := WatchMate.new()
			add_child(m)
			m.dress(f.id - 1, partner if partner != "" else f.who)
			m.position = Vector3(f.pos.x, 0, f.pos.y)
			_mates[f.id] = m
		var at: Vector3 = (_mates[f.id] as Node3D).position.lerp(Vector3(f.pos.x, f.y, f.pos.y), 1.0 - exp(-18.0 * delta))
		_mates[f.id].show_player([f.id, 0, 0, f.pos.x, f.pos.y, f.yaw, f.pitch, f.stoop() > 0.2, f.torch, f.down, -1, "", f.vel.length()], at, f.yaw, delta)
		_mates[f.id].arm(f, delta)

func _guest_update(delta: float) -> void:
	var c := battle.customer
	if c.is_empty():
		if _guest:
			_guest.position.x += delta * 2.6
			_guest.stride = 2.6
			_guest.rotation.y = lerp_angle(_guest.rotation.y, PI * 0.5, 1.0 - exp(-6.0 * delta))
			_guest.hands = Visitor.Hands.WALK
			_keep_apart()
			if _guest.position.x > 9.0:
				_guest.queue_free()
				_guest = null
		return
	if not _guest or _guest.person_id() != c.who:
		if _guest:
			_guest.queue_free()
		_guest = Visitor.new()
		add_child(_guest)
		_guest.setup(c.who, true)
		_guest.position = Vector3(-9.0, 0, -1.6)
	_make_way()
	var goal := Vector3(0, 0, -1.05) if _aside == 0.0 else Vector3(1.15 * _aside, 0, -1.25)
	var d := goal - _guest.position
	if d.length() > 0.08:
		var pace := minf(2.7, d.length() * 3.0)
		_guest.position += d.normalized() * pace * delta
		_guest.stride = pace
		_guest.rotation.y = lerp_angle(_guest.rotation.y, atan2(d.x, d.z), 1.0 - exp(-8.0 * delta))
		_guest.hands = Visitor.Hands.WALK
	elif _aside != 0.0:
		_guest.stride = 0.0
	else:
		_guest.stride = 0.0
		_guest.rotation.y = lerp_angle(_guest.rotation.y, 0.0, 1.0 - exp(-8.0 * delta))
		_guest.at_counter(true)
		if _guest.hands == Visitor.Hands.WALK:
			_guest.place_hands()
	_guest.gaze_target = eye
	_keep_apart()

## The window is also a way out. Whoever waits there steps to the side while somebody climbs through.
func _make_way() -> void:
	for f: Fighter in battle.fighters.values():
		if f.pos.y < Field.SILL.end.y and f.pos.distance_to(Vector2(0, -1.05)) < 1.9:
			if _aside == 0.0:
				_aside = -1.0 if f.pos.x > 0.0 else 1.0
			return
	_aside = 0.0

## Nobody stands inside anybody, however fast they came.
func _keep_apart() -> void:
	for f: Fighter in battle.fighters.values():
		var d := Vector2(_guest.position.x, _guest.position.z) - f.pos
		var l := d.length()
		if l < ROOM:
			var to := d / l if l > 0.01 else Vector2.RIGHT
			if absf(to.x) < 0.5:
				to = Vector2(_aside if _aside != 0.0 else 1.0, 0.0)
			_guest.position.x = f.pos.x + to.x * ROOM
			_guest.position.z = minf(f.pos.y + to.y * ROOM, -1.0)
