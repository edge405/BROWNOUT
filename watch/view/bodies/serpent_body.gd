class_name SerpentBody
extends TownBody
## The bakunawa: a head on a rearing neck, a long body that follows it, and the lights of the village in its belly.

var p := 0.0
var since := 0.0
var blow := ""
var lit := 0.0
var jolt := Vector3.ZERO
var gone := 0.0
var stage := 1
var up := true
var glow := 5.0
var coil := PackedVector3Array()
var hurt := 0.0

var body: SpineMesh
var _head := Node3D.new()
var _jaw := Node3D.new()
var _throat := MeshInstance3D.new()
var _skull: ShaderMaterial
var _light := OmniLight3D.new()
var _rear := 0.0                     ## 0 stretched out in the air, 1 standing on its coils.
var _gape := 0.1
var _nod := 0.0
var _reach := Vector2.ZERO           ## Head forward and up from where it rests.
var _wave := 0.0
var _ring := 0.0                     ## How far the body is drawn round for a sweep of the tail.
var _spin := 0.0
var _bright := 1.0
var _eyes: Array[MeshInstance3D] = []
var _spread := 1.0
static var _shapes: Array = []

func _ready() -> void:
	if _shapes.is_empty():
		_shapes = [_long(), _upper(), _lower()]
	body = SpineMesh.new(_shapes[0], 7.0)
	add_child(body)
	add_child(_head)
	_head.top_level = true
	_skull = body.look.duplicate()
	_skull.set_shader_parameter("rigid", true)
	_skull.set_shader_parameter("scales", Vector2(30.0, 95.0))
	for part: Array in [[_shapes[1], _head], [_shapes[2], _jaw]]:
		var m := MeshInstance3D.new()
		m.mesh = part[0]
		m.material_override = _skull
		part[1].add_child(m)
	_head.add_child(_jaw)
	_jaw.position = Vector3(0, -0.13, 0.08)
	_eyes = eyes(_head, [Vector3(0.248, 0.165, 0.38), Vector3(-0.248, 0.165, 0.38)], 0.060, Color("ff5a1e"), 3.4)
	var s := SphereMesh.new()
	s.radius = 0.15
	s.height = 0.22
	_throat.mesh = s
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.9, 1.05, 0.42)
	_throat.material_override = m
	_throat.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_head.add_child(_throat)
	_light.light_color = Color("ffab52")
	_light.omni_range = 5.5
	_light.top_level = true
	add_child(_light)

func struck(dir: Vector3, power: float) -> void:
	jolt = (jolt + dir * power).limit_length(1.2)
	hurt = maxf(hurt, 0.5)

func belly_struck() -> void:
	hurt = 1.0

func dying(amount: float) -> void:
	gone = amount

func pose(delta: float) -> void:
	jolt *= exp(-8.0 * delta)
	hurt = maxf(0.0, hurt - delta * 5.0)
	var ahead := global_basis.z
	var flying := up and state != "stun"
	if coil.is_empty():
		for i in Serpent.LINKS:
			coil.append(global_position - ahead * Serpent.GAP * (i + 1))
	_rear = move_toward(_rear, 0.0 if flying else 1.0, delta * 2.6)
	var gape := 0.10 + 0.06 * sin(time * 1.7)
	var nod := 0.0
	var reach := Vector2(0, 0.05 * sin(time * 1.4))
	var ring := 0.0
	var quick := 9.0
	match state:
		"stun": gape = 0.45; nod = 0.12; reach = Vector2(0.18, -0.98 + 0.05 * sin(time * 3.0)); quick = 6.0
		"wind":
			match blow:
				"tuka", "tuka2": gape = 0.75 * p; reach = Vector2(-0.45 * p, 0.30 * p); nod = 0.10
				"hambalos": ring = smoothstep(0.15, 0.95, p); reach = Vector2(-0.10, -0.25 * p); gape = 0.3
				"daluhong": gape = 0.95 * p; reach = Vector2(-0.35 * p, -0.72 * smoothstep(0.0, 0.6, p))
				"hukay": reach = Vector2(-0.25 * p, 0.75 * p); nod = -0.7 * p; gape = 0.9 * p
				"buga": gape = 0.15 + 0.8 * smoothstep(0.6, 1.0, p); nod = -0.45 * p; reach = Vector2(-0.35 * p, 0.10)
				"sisid": nod = -0.5 * p; gape = 0.6 * p
		"strike":
			quick = 26.0
			match blow:
				"tuka", "tuka2": gape = 1.0 - p; reach = Vector2(1.25 * sin(p * PI * 0.75), -0.30); nod = 0.15
				"hambalos": ring = 1.0; reach = Vector2(-0.10, -0.25); gape = 0.8
				"daluhong": gape = 1.0; reach = Vector2(0.35, -0.72)
				"hukay": reach = Vector2(0.55, -0.95); nod = 0.95; gape = 0.4
				"buga": gape = 1.1; nod = 0.25; reach = Vector2(0.30, 0.0)
				"sisid": gape = 1.0; nod = 0.45 if p < 0.45 else -0.1
		"rest": quick = 5.0
		"hover": gape = 0.85 + 0.1 * sin(time * 9.0); nod = 0.75
		"swallow": gape = 1.2 * smoothstep(0.0, 0.5, p); nod = -0.9 * sin(p * PI)
	if gone > 0.0:
		nod = -0.8 * gone
		gape = 1.1
	var k := 1.0 - exp(-quick * delta)
	_gape = lerpf(_gape, gape, k)
	_nod = lerpf(_nod, nod, k)
	_reach = _reach.lerp(reach, k)
	_ring = lerpf(_ring, ring, 1.0 - exp(-(14.0 if ring > 0.0 else 4.0) * delta))
	_spin = (1.0 - p) * 0.9 if state == "wind" and blow == "hambalos" else (-p * 4.2 if state == "strike" and blow == "hambalos" else _spin)
	_wave += delta * (2.0 + pace * 1.1)
	_spread = lerpf(_spread, 1.0 if flying or state in ["wind", "strike"] else 0.25, 1.0 - exp(-5.0 * delta))
	_lay(ahead)
	_shine(delta)

func _lay(ahead: Vector3) -> void:
	var at := global_position
	var right := global_basis.x
	var sway := right * 0.06 * sin(time * 1.1) + Vector3(jolt.x, 0, jolt.z) * 0.22
	var air := at + ahead * (0.35 + _reach.x * 0.5) + Vector3(0, 0.30, 0)
	var stand := at + ahead * (0.22 + _reach.x) + Vector3(0, 1.42 + _reach.y, 0) + sway
	var head := air.lerp(stand, _rear)
	var line := PackedVector3Array([
		head,
		(at - ahead * 0.10 + Vector3(0, 0.27, 0)).lerp(at + ahead * (-0.18 + _reach.x * 0.55) + Vector3(0, 1.16 + _reach.y * 0.95, 0) + sway * 0.7, _rear),
		(at - ahead * 0.42 + Vector3(0, 0.22, 0)).lerp(at + ahead * (-0.36 + _reach.x * 0.15) + Vector3(0, 0.72 + _reach.y * 0.55, 0) + sway * 0.3, _rear),
		(at - ahead * 0.80 + Vector3(0, 0.20, 0)).lerp(at - ahead * 0.62 + Vector3(0, 0.36, 0), _rear)])
	var radii := PackedFloat32Array([0.25, 0.25, 0.28, 0.33])
	var n := coil.size()
	var angle := _spin
	for i in n:
		var u := float(i) / (n - 1)
		var r := lerpf(0.37, 0.47, smoothstep(0.0, 0.35, u)) * (1.0 - smoothstep(0.45, 1.0, u) * 0.86)
		r += 0.15 * exp(-pow(i - glow, 2.0) * 0.8) * (1.0 + 0.10 * sin(time * 2.6))
		var before := at if i == 0 else coil[i - 1]
		var along := coil[i] - before
		var across := along.cross(Vector3.UP).normalized() if along.length() > 0.01 else right
		var c := coil[i] + across * sin(i * 0.85 - _wave) * lerpf(0.05, 0.30, u) * lerpf(1.0, 0.65, _rear)
		c.y += lerpf(0.10 * sin(i * 0.6 - _wave * 0.8) * (0.4 + u), r * 0.86, _rear)
		if _ring > 0.01:
			var wide := 0.8 + 2.9 * u * u
			angle -= Serpent.GAP / maxf(wide, 0.9) * 0.9
			var round_ := at + (ahead * cos(PI + angle) + right * sin(PI + angle)) * wide + Vector3(0, r * 0.86 + 0.35 * u, 0)
			c = c.lerp(round_, _ring)
		line.append(c)
		radii.append(r)
	body.bend(line, radii, right)
	_head.global_transform = Transform3D(Basis(right, Vector3.UP, right.cross(Vector3.UP)).orthonormalized() * Basis(Vector3.RIGHT, _nod), head)
	_jaw.rotation.x = _gape * 0.85
	_throat.position = Vector3(0, -0.06, 0.06)
	_throat.scale = Vector3.ONE * clampf(_gape * 1.3, 0.01, 1.0) * (1.0 - gone)
	var place := glow + 4.0
	_light.global_position = line[int(place)].lerp(line[mini(int(place) + 1, line.size() - 1)], place - int(place)) + Vector3(0, 0.75 if _rear > 0.5 else -0.7, 0)
	body.look.set_shader_parameter("glow_at", place / (line.size() - 1))

func _shine(delta: float) -> void:
	for e in _eyes:
		e.visible = gone < 0.25
	var want := {1: 0.8, 2: 1.0, 3: 1.45}.get(stage, 1.0) as float
	if state == "stun":
		want *= 1.7
	want *= 1.0 + 0.18 * sin(time * 3.1) + hurt * 0.8
	_bright = lerpf(_bright, want, 1.0 - exp(-7.0 * delta))
	_light.light_energy = 1.7 * _bright * (1.0 - gone) + 9.0 * gone * (1.0 - gone)
	for m: ShaderMaterial in [body.look, _skull]:
		m.set_shader_parameter("gone", smoothstep(0.12, 1.0, gone) * 0.95 if gone > 0.0 else 0.0)
		m.set_shader_parameter("hurt", hurt)
	body.look.set_shader_parameter("glow", _bright * (1.0 + 3.0 * gone))
	body.look.set_shader_parameter("flap", 0.32 * sin(time * (4.5 if up else 1.6)) * _spread)
	body.look.set_shader_parameter("spread", _spread)

# --- what it is made of

static func _long() -> ArrayMesh:
	var st := SpineMesh.tool()
	SpineMesh.pipe(st, 84, 14)
	# A torn crest from the neck to the tail.
	var root: Array[Vector3] = []
	for i in 58:
		var u := 0.03 + 0.93 * i / 57.0
		var tall := (0.55 if i % 2 else 0.12) * (0.75 + 0.35 * sin(i * 2.7))
		if i < 57:
			var w := 0.03 + 0.93 * (i + 1) / 57.0
			var next := (0.55 if (i + 1) % 2 else 0.12) * (0.75 + 0.35 * sin((i + 1) * 2.7))
			for c: Array in [[0.9, u], [1.0 + tall, u + 0.006], [1.0 + next, w + 0.006], [0.9, u], [1.0 + next, w + 0.006], [0.9, w]]:
				SpineMesh.corner(st, Vector3(0, c[0], 0), Vector3(1, 0, 0), Vector2(0.3 * c[0], c[1]), Color(SpineMesh.FIN, clampf((c[0] - 0.9) * 1.1, 0.0, 0.8)))
	# Two pairs of wings the colour of ash, one great and one small, too small to carry it.
	for w: Array in [[0.24, 3.6, 1.25], [0.52, 1.7, 0.7]]:
		for x: float in [1.0, -1.0]:
			root = []
			var tips: Array[Vector3] = []
			for i in 7:
				var f := i / 6.0
				root.append(Vector3(x * 0.92, 0.25, lerpf(-0.10, 0.45, f) * w[2]))
				tips.append(Vector3(x * (1.0 + w[1] * (1.0 - 0.62 * f * f) * (1.0 if i % 2 == 0 else 0.90)), 0.35, (lerpf(-0.05, 1.15, f) + (0.0 if i % 2 == 0 else -0.05)) * w[2]))
			SpineMesh.fan(st, root, tips, w[0])
	# The end of the tail opens like a sickle.
	for y: float in [1.0, -1.0]:
		root = []
		var tips: Array[Vector3] = []
		for i in 5:
			var f := i / 4.0
			root.append(Vector3(0, y * 0.4 * (1.0 - f), 0.12 * f))
			tips.append(Vector3(0, y * (6.5 - 5.2 * f) * (1.0 if i % 2 == 0 else 0.82), 0.75 - 0.42 * f))
		SpineMesh.fan(st, root, tips, 1.0)
	return st.commit()

static func _upper() -> ArrayMesh:
	var st := SpineMesh.tool()
	SpineMesh.loft(st, [[-0.16, 0.24, 0.24, -0.24], [0.06, 0.32, 0.32, -0.17], [0.24, 0.345, 0.33, -0.10], [0.40, 0.29, 0.24, -0.08], [0.60, 0.225, 0.155, -0.075], [0.80, 0.20, 0.125, -0.08], [0.94, 0.165, 0.10, -0.09], [1.00, 0.115, 0.045, -0.085], [1.035, 0.05, -0.005, -0.07], [1.045, 0.008, -0.03, -0.045]], -1.0)
	for x: float in [1.0, -1.0]:
		SpineMesh.spike(st, Vector3(x * 0.115, -0.06, 0.93), Vector3(x * 0.125, -0.31, 0.95), 0.028)
		for i in 7:
			SpineMesh.spike(st, Vector3(x * (0.175 + 0.022 * i), -0.06, 0.82 - 0.085 * i), Vector3(x * (0.18 + 0.022 * i), -0.155 - 0.02 * (i % 2), 0.84 - 0.085 * i), 0.017)
		# Brows swept back into horns, and barbels at the snout.
		SpineMesh.spike(st, Vector3(x * 0.20, 0.27, 0.36), Vector3(x * 0.34, 0.42, -0.10), 0.050)
		SpineMesh.spike(st, Vector3(x * 0.26, 0.20, 0.18), Vector3(x * 0.44, 0.24, -0.20), 0.038)
		SpineMesh.spike(st, Vector3(x * 0.10, 0.05, 0.98), Vector3(x * 0.42, -0.10, 1.18), 0.014, SpineMesh.FIN)
		SpineMesh.spike(st, Vector3(x * 0.41, -0.10, 1.17), Vector3(x * 0.58, -0.46, 1.02), 0.009, SpineMesh.FIN)
		# Gills stand out behind the jaw like a ruff.
		var root: Array[Vector3] = []
		var tips: Array[Vector3] = []
		for i in 9:
			var a := lerpf(-1.15, 1.05, i / 8.0)
			root.append(Vector3(x * 0.28 * cos(a), 0.02 + 0.26 * sin(a), 0.02))
			tips.append(Vector3(x * (0.28 + (0.42 if i % 2 == 0 else 0.30)) * cos(a), 0.02 + (0.26 + (0.40 if i % 2 == 0 else 0.29)) * sin(a), -0.30))
		SpineMesh.fan(st, root, tips, 0.02)
	return st.commit()

static func _lower() -> ArrayMesh:
	var st := SpineMesh.tool()
	SpineMesh.loft(st, [[-0.10, 0.22, 0.04, -0.13], [0.14, 0.27, 0.02, -0.15], [0.36, 0.215, 0.03, -0.12], [0.60, 0.17, 0.03, -0.09], [0.80, 0.135, 0.035, -0.06], [0.86, 0.085, 0.028, -0.04], [0.90, 0.03, 0.012, -0.018], [0.91, 0.006, 0.0, -0.006]], 1.0)
	for x: float in [1.0, -1.0]:
		SpineMesh.spike(st, Vector3(x * 0.085, 0.01, 0.80), Vector3(x * 0.09, 0.20, 0.80), 0.022)
		for i in 6:
			SpineMesh.spike(st, Vector3(x * (0.125 + 0.018 * i), 0.01, 0.70 - 0.085 * i), Vector3(x * (0.13 + 0.018 * i), 0.10 + 0.015 * (i % 2), 0.70 - 0.085 * i), 0.015)
	# A tongue that never lies still is easier left lying.
	SpineMesh.spike(st, Vector3(0, 0.04, 0.10), Vector3(0, 0.07, 0.74), 0.055, SpineMesh.MOUTH)
	return st.commit()
