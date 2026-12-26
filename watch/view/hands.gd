class_name WatchHands
extends Node3D
## The player's two arms and what is in them, posed in code in front of the camera (which looks along -Z).
## A stroke is three keys, start, middle and end, and the hand passes through them exactly when the rules say it lands.

const LAYER := 2
## Per weapon and blow: [place, blade, edge] for the grip. The middle key is the moment of contact.
const KEYS := {
	"itak": {
		idle = [Vector3(0.31, -0.29, -0.52), Vector3(0.03, 0.74, -0.67), Vector3(-0.25, -0.55, -0.80)],
		run = [Vector3(0.27, -0.30, -0.40), Vector3(0.10, 0.75, 0.25), Vector3(-0.1, -0.2, -0.9)],
		guard = [Vector3(0.20, -0.10, -0.42), Vector3(-0.96, 0.24, -0.10), Vector3(0.1, 0.75, -0.65)],
		light0 = [[Vector3(0.42, 0.06, -0.30), Vector3(0.42, 0.82, 0.38), Vector3(-0.5, 0.2, -0.8)], [Vector3(0.10, -0.06, -0.66), Vector3(-0.12, 0.16, -0.98), Vector3(-0.92, -0.38, 0.05)], [Vector3(-0.26, -0.30, -0.44), Vector3(-0.90, -0.36, -0.22), Vector3(-0.2, -0.6, 0.75)]],
		light1 = [[Vector3(-0.22, -0.02, -0.36), Vector3(-0.92, 0.34, 0.18), Vector3(0.3, -0.1, -0.9)], [Vector3(0.10, -0.10, -0.66), Vector3(0.10, 0.10, -0.99), Vector3(0.96, -0.24, 0.08)], [Vector3(0.42, -0.22, -0.40), Vector3(0.88, -0.10, -0.40), Vector3(0.4, -0.3, 0.86)]],
		light2 = [[Vector3(0.20, 0.20, -0.26), Vector3(0.12, 0.80, 0.58), Vector3(0, 0.6, -0.8)], [Vector3(0.10, -0.02, -0.70), Vector3(-0.04, 0.26, -0.96), Vector3(-0.05, -0.97, -0.24)], [Vector3(0.04, -0.42, -0.48), Vector3(-0.10, -0.62, -0.78), Vector3(0.0, -0.78, 0.62)]],
		heavy = [[Vector3(0.34, 0.24, -0.16), Vector3(0.32, 0.62, 0.72), Vector3(-0.2, 0.75, -0.62)], [Vector3(0.08, 0.02, -0.74), Vector3(-0.12, 0.26, -0.96), Vector3(-0.42, -0.88, -0.2)], [Vector3(-0.18, -0.46, -0.46), Vector3(-0.52, -0.62, -0.58), Vector3(-0.2, -0.75, 0.62)]]},
	"sibat": {
		idle = [Vector3(0.24, -0.27, -0.36), Vector3(-0.10, 0.14, -0.98), Vector3(0, -1, -0.1)],
		run = [Vector3(0.26, -0.28, -0.30), Vector3(-0.22, 0.52, -0.82), Vector3(0, -0.8, -0.5)],
		guard = [Vector3(0.24, -0.14, -0.40), Vector3(-0.92, 0.36, -0.14), Vector3(0, -0.4, -0.9)],
		light0 = [[Vector3(0.28, -0.22, -0.10), Vector3(-0.12, 0.10, -0.98), Vector3(0, -1, -0.1)], [Vector3(0.10, -0.16, -0.86), Vector3(-0.05, 0.05, -1.0), Vector3(0, -1, 0)], [Vector3(0.12, -0.18, -0.80), Vector3(-0.05, 0.03, -1.0), Vector3(0, -1, 0)]],
		light1 = [[Vector3(0.24, -0.10, -0.06), Vector3(-0.08, -0.02, -0.99), Vector3(0, -1, 0)], [Vector3(0.08, -0.10, -0.92), Vector3(-0.04, 0.0, -1.0), Vector3(0, -1, 0)], [Vector3(0.10, -0.12, -0.84), Vector3(-0.05, -0.02, -1.0), Vector3(0, -1, 0)]],
		heavy = [[Vector3(0.30, -0.14, 0.12), Vector3(-0.10, 0.06, -0.99), Vector3(0, -1, 0)], [Vector3(0.05, -0.10, -1.02), Vector3(-0.02, 0.02, -1.0), Vector3(0, -1, 0)], [Vector3(0.07, -0.13, -0.94), Vector3(-0.03, 0.0, -1.0), Vector3(0, -1, 0)]]},
	"buntot": {
		idle = [Vector3(0.26, -0.26, -0.44), Vector3(0.12, 0.88, -0.42), Vector3(-0.2, -0.4, -0.88)],
		run = [Vector3(0.28, -0.30, -0.40), Vector3(0.2, 0.85, 0.2), Vector3(-0.1, -0.2, -0.95)],
		guard = [Vector3(0.18, -0.12, -0.42), Vector3(-0.85, 0.50, -0.10), Vector3(0.1, 0.3, -0.92)],
		light0 = [[Vector3(0.46, 0.02, -0.28), Vector3(0.72, 0.50, 0.48), Vector3(-0.6, 0.2, -0.7)], [Vector3(0.14, -0.06, -0.60), Vector3(0.10, 0.10, -0.99), Vector3(-1, 0, 0)], [Vector3(-0.28, -0.16, -0.44), Vector3(-0.94, 0.02, -0.30), Vector3(-0.3, 0, 0.95)]],
		light1 = [[Vector3(-0.26, 0.04, -0.32), Vector3(-0.90, 0.38, 0.24), Vector3(0.3, 0, -0.95)], [Vector3(0.10, -0.06, -0.62), Vector3(-0.10, 0.08, -0.99), Vector3(1, 0, 0)], [Vector3(0.46, -0.12, -0.40), Vector3(0.94, 0.0, -0.32), Vector3(0.3, 0, 0.95)]],
		heavy = [[Vector3(0.50, 0.12, -0.18), Vector3(0.80, 0.30, 0.55), Vector3(-0.6, 0, -0.8)], [Vector3(0.12, 0.02, -0.66), Vector3(0.0, 0.10, -1.0), Vector3(-1, 0, 0)], [Vector3(-0.40, -0.10, -0.30), Vector3(-0.92, 0.0, 0.30), Vector3(0.2, 0, 1)]]},
	"sumpak": {
		idle = [Vector3(0.19, -0.205, -0.36), Vector3(-0.07, 0.05, -1.0), Vector3(0, 1, 0.05)],
		run = [Vector3(0.24, -0.28, -0.30), Vector3(-0.40, 0.42, -0.82), Vector3(0, 0.9, 0.4)],
		guard = [Vector3(0.20, -0.10, -0.40), Vector3(-0.92, 0.30, -0.18), Vector3(0, 0.4, -0.9)]},
	"tirador": {
		idle = [Vector3(-0.12, -0.24, -0.46), Vector3(0.10, 0.96, -0.26), Vector3(0, -0.26, -0.96)],
		run = [Vector3(-0.20, -0.30, -0.40), Vector3(0.2, 0.9, 0.1), Vector3(0, 0, -1)],
		guard = [Vector3(-0.05, -0.14, -0.44), Vector3(0.2, 0.96, 0.0), Vector3(0, 0, -1)]},
}

var fighter: Fighter
var flash := 0.0
var _arm: Array[LooseArm] = []                    ## Left, right.
var _held := {}                                   ## id to node
var _shown := ""
var _grip := Transform3D.IDENTITY                 ## Of the main weapon, now.
var _from := Transform3D.IDENTITY                 ## Where it was when the act began.
var _act := ""
var _move := ""
var _time := 0.0
var _whip: Array[MeshInstance3D] = []
var _bands: Array[MeshInstance3D] = []
var _raise := 0.0
var _recoil := 0.0
var _drag := Vector2.ZERO
var _jolt := Vector3.ZERO
var _bone_dry := 0.0
var _trail := MeshInstance3D.new()
var _trail_mesh := ImmediateMesh.new()
var _path: Array = []
var _light := OmniLight3D.new()
var _sleeve: Array[MeshInstance3D] = []

func _ready() -> void:
	for i in 2:
		var a := LooseArm.new()
		add_child(a)
		a.setup("twin", "boyet", Color("9a6b4c"))
		a.skin.set_shader_parameter("wet", 0.35)
		a.scale = Vector3(1.0 if i == 0 else -1.0, 1, 1)
		a.rotation.y = PI
		_arm.append(a)
	for id: String in ["itak", "sibat", "buntot", "tirador", "sumpak", "asin", "bote", "salabat", "ilaw"]:
		var n := WeaponMesh.build(id)
		add_child(n)
		n.visible = false
		_held[id] = n
	for i in 2:
		# Rolled sleeves: what joins an arm at full stretch to someone standing behind the camera.
		var s := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.070
		c.bottom_radius = 0.096
		c.height = 1.0
		c.radial_segments = 14
		s.mesh = c
		s.material_override = _plain(Color("33413f"), 0.92)
		var hem := MeshInstance3D.new()
		var t := TorusMesh.new()
		t.inner_radius = 0.058
		t.outer_radius = 0.077
		t.rings = 16
		t.ring_segments = 6
		hem.mesh = t
		hem.material_override = _plain(Color("2a3634"), 0.95)
		s.add_child(hem)
		hem.position.y = 0.5
		add_child(s)
		_sleeve.append(s)
	for i in 13:
		var link := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = lerpf(0.0105, 0.002, i / 12.0)
		c.bottom_radius = lerpf(0.0115, 0.003, i / 12.0)
		c.height = 0.078
		c.radial_segments = 8
		link.mesh = c
		link.material_override = _plain(Color("4a4038"), 0.45)
		add_child(link)
		_whip.append(link)
	for i in 2:
		var band := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 0.0032
		c.bottom_radius = 0.0032
		c.height = 1.0
		c.radial_segments = 6
		band.mesh = c
		band.material_override = _plain(Color("a8542f"), 0.6)
		add_child(band)
		_bands.append(band)
	for m: GeometryInstance3D in find_children("*", "GeometryInstance3D", true, false):
		m.layers = LAYER
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		m.extra_cull_margin = 2.0
	_light.light_cull_mask = LAYER
	_light.light_color = Color("ffdcb4")
	_light.omni_range = 1.6
	_light.light_energy = 0.55
	_light.position = Vector3(0.1, 0.25, 0.1)
	add_child(_light)
	_trail.mesh = _trail_mesh
	_trail.top_level = true
	_trail.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tm := StandardMaterial3D.new()
	tm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	tm.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	tm.vertex_color_use_as_albedo = true
	tm.cull_mode = BaseMaterial3D.CULL_DISABLED
	_trail.material_override = tm
	add_child(_trail)

func _plain(c: Color, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m

static func key(k: Array) -> Transform3D:
	var y: Vector3 = (k[1] as Vector3).normalized()
	var z: Vector3 = -(k[2] as Vector3)
	z = (z - y * z.dot(y)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), k[0])

func kick(by: Vector3) -> void:
	_jolt += by

func recoil(by: float) -> void:
	_recoil = by

func turn(by: Vector2) -> void:
	_drag = (_drag + by * 0.0011).limit_length(0.09)

func pose(f: Fighter, delta: float, pace: float, stride: float) -> void:
	fighter = f
	_time += delta
	_drag *= exp(-9.0 * delta)
	_jolt *= exp(-13.0 * delta)
	_recoil = maxf(0.0, _recoil - delta * 3.4)
	flash = maxf(0.0, flash - delta)
	var gun := f.weapon
	if _shown != gun:
		if _shown != "":
			_held[_shown].visible = false
		_held[gun].visible = true
		_shown = gun
		_raise = 1.0
		_path.clear()
	_raise = move_toward(_raise, 0.0, delta / Armory.RAISE)
	if _act != f.act or _move != f.move_id and f.act in ["wind", "strike"]:
		_from = _grip
		_act = f.act
		_move = f.move_id
	var keys: Dictionary = KEYS[gun]
	var running := pace > 4.4 and f.act == ""
	var rest: Transform3D = key(keys.run if running else keys.idle)
	# A living hand: breath, stride, and a moment's lag behind the eyes.
	var sway := Vector3(sin(stride * PI) * 0.014, -absf(cos(stride * PI)) * 0.018, 0.0) * minf(pace / 3.4, 1.4)
	sway += Vector3(sin(_time * 0.9) * 0.003, sin(_time * 1.7) * 0.005, 0.0) + Vector3(_drag.x, -_drag.y, 0) * 0.9 + _jolt * 0.02
	rest.origin += sway
	var want := rest
	var k := 1.0 - exp(-13.0 * delta)
	var p := clampf(f.act_t / maxf(f.act_len, 0.01), 0.0, 1.0)
	match f.act:
		"wind", "charge":
			if keys.has(f.move_id):
				var a := key(keys[f.move_id][0])
				if f.act == "wind":
					_grip = _from.interpolate_with(a, ease(p, 0.45))
				else:
					var deep := key(keys.heavy[0])
					deep.origin += Vector3(sin(_time * 41.0), cos(_time * 47.0), 0) * 0.0022 * minf(f.act_t * 2.0, 1.0)
					_grip = _grip.interpolate_with(deep, 1.0 - exp(-11.0 * delta))
				k = 0.0
		"strike":
			var m: Array = keys[f.move_id] if keys.has(f.move_id) else [keys.idle, keys.idle, keys.idle]
			_grip = _from.interpolate_with(key(m[1]), ease(p * 2.0, 0.7)) if p < 0.5 else key(m[1]).interpolate_with(key(m[2]), ease(p * 2.0 - 1.0, 0.6))
			k = 0.0
		"rest":
			if p < 0.40 and keys.has(f.move_id):
				want = key(keys[f.move_id][2])          # carried through before it comes back
				k = 1.0 - exp(-18.0 * delta)
			else:
				k = 1.0 - exp(-10.0 * delta)
		"guard":
			want = key(keys.guard)
			want.origin += sway * 0.4 + _jolt * 0.05
			k = 1.0 - exp(-26.0 * delta)
		"dodge":
			want.origin += Vector3(0.05, -0.12, 0.06)
			want.basis = Basis(Vector3.BACK, 0.35) * want.basis
		"hurt", "broken":
			want.origin += Vector3(0.10, -0.16, 0.10)
			want.basis = Basis(Vector3.BACK, -0.5) * want.basis
		"build", "drink", "throw", "search":
			want.origin += Vector3(0.10, -0.20, 0.10)
		"down":
			want.origin += Vector3(0.1, -0.7, 0.1)
	if k > 0.0:
		_grip = _grip.interpolate_with(want, k)
	var g := _grip
	g.origin.y -= 0.42 * smoothstep(0.0, 1.0, _raise)
	g.origin.z += _recoil * 0.16
	g.basis = Basis(Vector3.RIGHT, _recoil * 0.55) * g.basis
	_held[gun].transform = g
	_arms(f, g, gun, p, delta)
	_whips(gun, g, delta)
	_trace(f, g, gun)

## Puts a fist round a shaft. `tip` runs out past the thumb, `out` is where the knuckles point.
func _fist(i: int, at: Vector3, tip: Vector3, out: Vector3, curl: float, pole := Vector3.ZERO) -> void:
	tip = tip.normalized()
	out = (out - tip * out.dot(tip)).normalized()
	var back := out.cross(tip) if i == 1 else tip.cross(out)
	var wrist := at - out * 0.072 + back * 0.030 - tip * 0.012
	_hand(i, wrist, out, back, curl, pole)

func _hand(i: int, wrist: Vector3, along: Vector3, back: Vector3, curl: float, pole := Vector3.ZERO) -> void:
	var a := _arm[i]
	var x := -1.0 if i == 0 else 1.0
	# The shoulder follows a far reach, as it does on a person.
	var sock := Vector3(x * 0.21, -0.34, 0.02)
	var far := wrist - sock
	if far.length() > 0.43:
		sock += far.normalized() * (far.length() - 0.43)
	a.position = sock
	var body := Vector3(x * 0.30, -0.62, 0.22)
	var cuff := sock + (wrist - sock).normalized() * 0.075
	var up := cuff - body
	var side := up.cross(Vector3.FORWARD).normalized()
	_sleeve[i].transform = Transform3D(Basis(side, up, side.cross(up).normalized()), (cuff + body) * 0.5)
	_sleeve[i].get_child(0).scale = Vector3(1, 1.0 / maxf(up.length(), 0.1), 1)
	var inv := a.transform.affine_inverse()
	var f := (inv.basis * along).normalized()
	var b := (inv.basis * back).normalized()
	b = (b - f * b.dot(f)).normalized()
	var limb := a.reach.limb
	var bend := pole if pole != Vector3.ZERO else Vector3(x * 0.55, -0.9, 0.35)
	limb.solve(Transform3D(Basis(b.cross(f), b, f), inv * wrist), (inv.basis * bend).normalized())
	limb.curl(curl, 0.0, _time, i)

func _arms(f: Fighter, g: Transform3D, gun: String, p: float, delta: float) -> void:
	for id: String in ["asin", "bote", "salabat", "ilaw"]:
		_held[id].visible = false
	var y := g.basis.y
	var edge := -g.basis.z
	var left_free := true
	match gun:
		"itak":
			_fist(1, g.origin, y, edge, 0.92)
			if f.act == "guard":
				# The other palm braces the flat of the blade.
				_hand(0, g * Vector3(0, 0.40, 0.055) - Vector3(0, 0.03, -0.02), Vector3(0.15, 0.95, -0.25), Vector3(0.1, 0.25, 0.95), 0.12)
				left_free = false
		"buntot":
			_fist(1, g.origin, y, edge, 0.92)
		"sibat":
			_fist(1, g.origin, y, Vector3(-0.25, -0.2, -0.3) + g.basis.x * -0.8, 0.95)
			_fist(0, g * Vector3(0, 0.42, 0), y, Vector3(0.75, -0.35, -0.2), 0.95)
			left_free = false
		"sumpak":
			_fist(1, g * Vector3(0, -0.10, 0.032), Vector3(0, 0.86, -0.5), Vector3(-0.2, -0.3, -0.92), 0.88)
			if f.act == "reload":
				var t := sin(p * PI)
				_hand(0, g * Vector3(-0.03, 0.10, 0.10) + Vector3(-0.06, -0.20 * t, 0.12 * t), Vector3(0.5, 0.35, -0.8), Vector3(-0.8, 0.2, -0.3), 0.55)
			else:
				_fist(0, g * Vector3(0, 0.25, 0.018), y, Vector3(0.75, -0.30, -0.2), 0.78)
			left_free = false
		"tirador":
			_fist(0, g.origin, y, edge, 0.92, Vector3(-0.6, -0.8, 0.2))
			left_free = false
			_sling(f, g, delta)
	for b in _bands:
		b.visible = gun == "tirador"
	if not left_free and not f.act in ["throw", "drink"]:
		return
	match f.act:
		"throw":
			var what := "asin" if f.move_id == "asin" else "bote"
			var at := Vector3(-0.34, -0.02, -0.26).lerp(Vector3(-0.06, 0.04, -0.62), smoothstep(0.55, 1.0, p))
			_held[what].visible = p < 0.93
			_held[what].transform = Transform3D(Basis(Vector3.RIGHT, 0.4 - p), at)
			_fist(0, at, Vector3(0.1, 0.9, 0.1), Vector3(0.1, 0.1, -1), 0.7)
		"drink":
			var up := smoothstep(0.0, 0.25, p) * (1.0 - smoothstep(0.88, 1.0, p))
			var at := Vector3(-0.24, -0.44, -0.40).lerp(Vector3(-0.03, -0.10, -0.24), up)
			_held.salabat.visible = true
			_held.salabat.transform = Transform3D(Basis(Vector3.RIGHT, 1.0 * smoothstep(0.25, 0.7, p) * up), at)
			_fist(0, at, Vector3(0, 1, 0.2), Vector3(0.8, 0, -0.6), 0.62)
		"rest":
			if f.move_id == "throw" and p < 0.7:
				_hand(0, Vector3(-0.02, -0.06, -0.60).lerp(Vector3(-0.30, -0.42, -0.36), p), Vector3(0.2, -0.1, -1), Vector3(-0.2, 1, 0), 0.1)
			else:
				_idle_left(f)
		_:
			_idle_left(f)

func _idle_left(f: Fighter) -> void:
	if f.torch:
		var at := Vector3(-0.27, -0.27, -0.42) + Vector3(_drag.x, -_drag.y, 0) + Vector3(0, sin(_time * 1.6) * 0.004, 0)
		_held.ilaw.visible = true
		_held.ilaw.transform = key([at, Vector3(0.10, 0.10, -1.0), Vector3(0, -1, 0)])
		_fist(0, at, Vector3(0.10, 0.10, -1.0), Vector3(0.9, 0.3, 0.1), 0.85)
	else:
		_hand(0, Vector3(-0.27, -0.37, -0.30) + _jolt * 0.02, Vector3(0.35, 0.10, -0.9), Vector3(-0.85, 0.45, -0.2), 0.45)

## Fork in the left hand, pouch in the right, rubber between.
func _sling(f: Fighter, g: Transform3D, _delta: float) -> void:
	var pull := f.draw if f.act == "draw" else 0.0
	var aimed := key([Vector3(-0.02, -0.17, -0.58), Vector3(0.05, 0.99, -0.08), Vector3(0, 0, -1)])
	var t := g.interpolate_with(aimed, smoothstep(0.0, 0.35, pull))
	t.origin += Vector3(sin(_time * 37.0), cos(_time * 31.0), 0) * 0.0014 * smoothstep(0.9, 1.0, pull)
	_held.tirador.transform = t
	_fist(0, t.origin, t.basis.y, -t.basis.z, 0.92, Vector3(-0.6, -0.8, 0.2))
	var pouch := t * Vector3(0, 0.125, 0.06) + Vector3(0.075 * pull, -0.045 * pull, 0.21 * pull)
	if f.act != "draw":
		pouch = t * Vector3(0.0, 0.05, 0.075)
	for i in 2:
		_stretch(_bands[i], t * Vector3(-0.047 if i == 0 else 0.047, 0.134, 0.004), pouch)
	if f.act == "draw":
		_hand(1, pouch + Vector3(0.060, -0.060, 0.045), Vector3(-0.60, 0.55, -0.58), Vector3(0.70, 0.70, -0.05), 0.80, Vector3(0.9, -0.6, 0.3))
	else:
		_hand(1, Vector3(0.24, -0.33, -0.34), Vector3(-0.35, 0.10, -0.9), Vector3(0.85, 0.45, -0.2), 0.45)

func _stretch(m: MeshInstance3D, a: Vector3, b: Vector3) -> void:
	var d := b - a
	var y := d.normalized()
	var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
	m.transform = Transform3D(Basis(x, d, x.cross(y)), (a + b) * 0.5)

## The tail lags behind the hand, so it cracks at the end of a swing.
var _links: PackedVector3Array = []
func _whips(gun: String, g: Transform3D, delta: float) -> void:
	for m in _whip:
		m.visible = gun == "buntot"
	if gun != "buntot":
		_links.clear()
		return
	var world := global_transform
	var root := world * (g * Vector3(0, 0.11, 0))
	var dir := (world.basis * g.basis.y).normalized()
	if _links.size() != 14:
		_links.resize(14)
		for i in 14:
			_links[i] = root + dir * 0.076 * i
	_links[0] = root
	var stiff := 1.0 - exp(-30.0 * delta)
	for i in range(1, 14):
		var bend: Vector3 = (_links[i - 1] - _links[i - 2]).normalized() if i > 1 else dir
		var want := _links[i - 1] + (bend * 0.9 + Vector3.DOWN * 0.012 * i).normalized() * 0.076
		_links[i] = _links[i].lerp(want, stiff * lerpf(1.0, 0.45, i / 13.0))
		_links[i] = _links[i - 1] + (_links[i] - _links[i - 1]).normalized() * 0.076
	var inv := world.affine_inverse()
	for i in 13:
		var a := inv * _links[i]
		var b := inv * _links[i + 1]
		var y := (b - a).normalized()
		var x := y.cross(Vector3.RIGHT if absf(y.x) < 0.9 else Vector3.UP).normalized()
		_whip[i].transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5)

## A faint sheet of light where the edge has just been.
func _trace(f: Fighter, g: Transform3D, gun: String) -> void:
	_trail_mesh.clear_surfaces()
	if f.act == "strike" and Armory.MELEE.has(gun):
		var tip: Vector3
		var low: Vector3
		if gun == "buntot" and _links.size() == 14:
			tip = _links[13]
			low = _links[6]
		else:
			tip = global_transform * (g * Vector3(0, 1.30 if gun == "sibat" else 0.52, 0))
			low = global_transform * (g * Vector3(0, 1.0 if gun == "sibat" else 0.24, 0))
		_path.append([low, tip, _time])
	while not _path.is_empty() and _time - _path[0][2] > 0.11:
		_path.pop_front()
	if _path.size() < 2:
		return
	var tint := Color(1.0, 0.72, 0.38) if f.move_id == "heavy" else Color(0.72, 0.80, 0.92)
	_trail_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
	for i in _path.size():
		var a: float = (1.0 - (_time - _path[i][2]) / 0.11) * 0.34
		_trail_mesh.surface_set_color(Color(tint * 0.2, a))
		_trail_mesh.surface_add_vertex(_path[i][0])
		_trail_mesh.surface_set_color(Color(tint, a))
		_trail_mesh.surface_add_vertex(_path[i][1])
	_trail_mesh.surface_end()
