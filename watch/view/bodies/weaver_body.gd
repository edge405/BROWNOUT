class_name WeaverBody
extends FightBody
## The mambabarang: hooded, on a staff, never quite still, because what is under the robe is not only him.
## The false ones are the same figure with nothing in it: no shadow, and full of holes when a light finds them.

var stage := 1
var dolls := 0
var real := true
var _gait: Gait
var _staff := Node3D.new()
var _swarm := MultiMeshInstance3D.new()
var _spread := 1.0
var _shown := 1.0
var _flies := 64

func _init(false_one := false) -> void:
	super()
	real = not false_one

func _ready() -> void:
	wear("berto", Color("6e553c"), {cloth = "2a2114", hair = "8b8578", legs = "1b1610", slippers = "15100b"})
	figure.tell("wet", 0.45)
	figure.tell("age", 1.2)
	figure.tell("pallor", 0.45)
	_hat()
	figure.looks.cloth.set_shader_parameter("dirt", 0.8)
	eyes_like(Color("c8ff5a"), 3.4, 0.0, 0.04)
	_gait = Gait.new(figure)
	_gait.length = 0.7
	var b := MeshBatch.new()
	b.rod("wood", Vector3(0, -1.05, 0), Vector3(0.02, 0.35, 0), 0.017, Color("33261a"), 8)
	b.rod("wood", Vector3(0.02, 0.35, 0), Vector3(-0.06, 0.55, 0.02), 0.014, Color("33261a"), 7)
	b.rod("wood", Vector3(-0.06, 0.55, 0.02), Vector3(0.05, 0.66, 0), 0.011, Color("33261a"), 7)
	for i in 5:
		b.rod("matte", Vector3(0.0, 0.33, 0), Vector3(sin(i * 1.3) * 0.06, 0.10 - 0.03 * (i % 2), cos(i * 1.3) * 0.06), 0.004, Color("6b1f1a") if i % 2 else Color("b9a878"), 5)
		b.box("matte", Vector3(sin(i * 1.3) * 0.06, 0.09 - 0.03 * (i % 2), cos(i * 1.3) * 0.06), Vector3(0.018, 0.034, 0.012), Color("d8cfb0"))
	b.commit(_staff, real)
	figure.add_child(_staff)
	_flies = 72 if real else 26
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = insect(0.026)
	mm.instance_count = _flies
	_swarm.multimesh = mm
	_swarm.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_swarm.custom_aabb = AABB(Vector3(-3, -0.5, -3), Vector3(6, 4, 6))
	add_child(_swarm)
	if not real:
		for g: GeometryInstance3D in figure.find_children("*", "GeometryInstance3D", true, false):
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

static var _woven: ImageTexture
static func _weave() -> ImageTexture:
	if not _woven:
		var img := Image.create(64, 64, true, Image.FORMAT_RGB8)
		for y in 64:
			for x in 64:
				var over := (x / 4 + y / 4) % 2 == 0
				var k := (0.62 if over else 0.40) + 0.10 * sin((x if over else y) * PI * 0.5) - (0.16 if y % 32 < 3 else 0.0)
				img.set_pixel(x, y, Color(0.42, 0.33, 0.20) * k)
		img.generate_mipmaps()
		_woven = ImageTexture.create_from_image(img)
	return _woven

## A salakot, gone black with smoke, so that his outline is his own from across the plaza.
var _brim := Node3D.new()
func _hat() -> void:
	var on := BoneAttachment3D.new()
	figure.skeleton.add_child(on)
	on.bone_name = "head"
	on.add_child(_brim)
	_brim.position = Vector3(0, 0.155, 0.0)
	_brim.rotation = Vector3(0.10, 0, 0.05)
	var straw := StandardMaterial3D.new()
	straw.albedo_texture = _weave()
	straw.uv1_scale = Vector3(3, 1, 1)
	straw.roughness = 0.8
	straw.cull_mode = BaseMaterial3D.CULL_DISABLED
	for part: Array in [[0.012, 0.13, 0.085, 0.085], [0.13, 0.275, 0.075, 0.005]]:   # crown, then the brim
		var c := CylinderMesh.new()
		c.top_radius = part[0]
		c.bottom_radius = part[1]
		c.height = part[2]
		c.radial_segments = 28
		c.rings = 1
		c.cap_top = false
		c.cap_bottom = false
		c.material = straw
		var m := MeshInstance3D.new()
		m.mesh = c
		m.position.y = part[3]
		_brim.add_child(m)

func pose(delta: float) -> void:
	settle(delta)
	var gone_off := state == "swarm"
	_shown = move_toward(_shown, 0.0 if gone_off else (0.35 if not real and lit > 0.0 else 1.0), delta * 4.5)
	figure.visible = _shown > 0.02
	_brim.scale = Vector3.ONE * clampf(_shown * 1.4, 0.05, 1.0) * (1.0 - smoothstep(0.3, 0.8, gone) * 0.95)
	figure.tell("seen", _shown * (1.0 - smoothstep(0.1, 0.8, gone)))
	var lean := bend() + Vector3(0.16, 0, 0)
	var down := 0.0
	match state:
		"stun": lean += Vector3(0.65, 0, 0.12 * sin(time * 3.0)); down = 0.26
		"split": lean += Vector3(-0.35 * p, 0, 0.05 * sin(time * 40.0))
		"hinga": lean += Vector3(0.10 + 0.05 * sin(time * 5.0), 0, 0)
		"wind": lean += Vector3(-0.14 * p, 0.5 * p if blow == "tungkod" else (-0.5 * p if blow == "balik" else 0.0), 0)
		"strike": lean += Vector3(0.28, -0.6 * p if blow == "tungkod" else (0.6 * p if blow == "balik" else 0.0), 0)
	if gone > 0.0:
		down = 0.5 * gone
		lean.x += gone
	_gait.crouch = lerpf(_gait.crouch, down, 1.0 - exp(-8.0 * delta))
	_gait.pose(delta, pace, Vector3(0.012 * sin(time * 1.3), 0, 0), lean)
	aim(delta, 1.3, 7.0, -0.9, 0.5, Vector2.ZERO, 0.22 * sin(time * 0.9))
	figure.express("jaw", 1.9 if state in ["split", "hinga", "stun"] or state == "strike" else 0.25 + 0.2 * absf(sin(time * 2.7)))
	figure.express("angry", 1.0)
	_hands(delta)
	_flight(delta)

func _hands(delta: float) -> void:
	# The staff is in the right hand, the left does the asking.
	var staff_at := Vector3(-0.30, 1.02, 0.30)
	var up := Vector3(0.05, 1.0, 0.10)
	var speed := 12.0
	var free := Vector3(0.26, 1.00 + 0.03 * sin(time * 2.2), 0.30)
	var palm := Basis(Vector3.RIGHT, -0.5)
	if dolls == 0 and state in ["circle", "close"] and watch and watch.global_position.distance_to(global_position) < 4.2:
		staff_at = Vector3(-0.20, 1.20, 0.46)          # across his chest: ready for a blow
		up = Vector3(0.92, 0.36, 0.10)
		free = Vector3(0.22, 1.36, 0.46)
	match state:
		"wind":
			match blow:
				"tungkod":
					staff_at = Vector3(-0.52, 1.30, -0.10)
					up = Vector3(-0.75, 0.55, -0.45)
				"balik":
					staff_at = Vector3(0.22, 1.18, 0.34)
					up = Vector3(0.95, 0.30, -0.10)
				"hukay":
					staff_at = Vector3(-0.24, 1.42 * p + 1.02 * (1.0 - p), 0.34)
				"kulisap":
					free = Vector3(0.18, 1.30, 0.12)
					palm = Basis(Vector3.RIGHT, -1.3)
				"sakmal":
					free = Vector3(0.52, 1.35, 0.05)
					staff_at = Vector3(-0.52, 1.30, 0.0)
		"strike", "rest":
			speed = 26.0 if state == "strike" else 9.0
			match blow:
				"tungkod":
					staff_at = Vector3(lerpf(-0.40, 0.30, p), 1.12, 0.52)
					up = Vector3(lerpf(-0.8, 0.9, p), 0.15, 0.6)
				"balik":
					staff_at = Vector3(lerpf(0.26, -0.44, p), 1.14, 0.52)
					up = Vector3(lerpf(0.9, -0.8, p), 0.10, 0.6)
				"hukay": staff_at = Vector3(-0.22, 0.98, 0.42)
				"kulisap": free = Vector3(0.12, 1.32, 0.58)
				"sakmal": free = Vector3(0.10, 1.25, 0.60)
			if state == "rest" and p > 0.4:
				staff_at = Vector3(-0.30, 1.02, 0.30)
				up = Vector3(0.05, 1.0, 0.10)
				free = Vector3(0.26, 1.00, 0.30)
		"split":
			staff_at = Vector3(-0.42, 1.50, 0.18)
			free = Vector3(0.46, 1.55, 0.18)
		"hinga":
			free = Vector3(0.10, 1.32, 0.52)
			palm = Basis(Vector3.RIGHT, -0.9)
		"stun":
			staff_at = Vector3(-0.26, 0.86, 0.42)
			free = Vector3(0.20, 0.80, 0.40)
	up = up.normalized()
	var out := (Vector3(0, 0, 1) - up * up.z).normalized()
	var fist := WatchMate._fist(staff_at, up, out, 1.0)
	grip(1, fist.basis, fist.origin, 0.92, delta, speed)
	grip(0, palm, free, 0.12, delta, speed)
	arms[0].spread = 1.3
	var w := arms[1].wrist
	var want := Transform3D(Basis(up.cross(out), up, out), staff_at)
	_staff.transform = w * (fist.affine_inverse() * want)

static var _bugs := {}
## A beetle in fourteen triangles: a long shell that catches the light, and two wings held out.
static func insect(size: float) -> ArrayMesh:
	if _bugs.has(size):
		return _bugs[size]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tip := [Vector3(0, 0, 1.0), Vector3(0, 0, -1.0)]
	var ring := [Vector3(0.42, 0, 0), Vector3(0, 0.34, 0), Vector3(-0.42, 0, 0), Vector3(0, -0.22, 0)]
	for e in 2:
		for i in 4:
			st.set_color(Color("1d2a12") if i % 2 else Color("120e08"))
			for v: Vector3 in ([tip[e], ring[i], ring[(i + 1) % 4]] if e else [tip[e], ring[(i + 1) % 4], ring[i]]):
				st.add_vertex(v * size)
	for x: float in [1.0, -1.0]:
		st.set_color(Color("8f8a63"))
		for v: Vector3 in [Vector3(0.2 * x, 0.25, 0.25), Vector3(1.7 * x, 0.75, 0.1), Vector3(1.3 * x, 0.55, -0.75)]:
			st.add_vertex(v * size)
	st.generate_normals()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.metallic = 0.35
	m.roughness = 0.3
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	st.set_material(m)
	_bugs[size] = st.commit()
	return _bugs[size]

## Every insect has its own round. Together they are a cloak, a swarm on the move, or a second skin.
func _flight(delta: float) -> void:
	var wide := 1.0
	match state:
		"swarm": wide = 1.7
		"split", "stun": wide = 1.5
		"hinga": wide = 1.2
	if stage == 3 and state != "swarm":
		wide = 0.62
	if gone > 0.0:
		wide = 1.0 + 4.0 * gone
	_spread = lerpf(_spread, wide, 1.0 - exp(-5.0 * delta))
	var mm := _swarm.multimesh
	var size := (1.0 if real else 0.75) * (1.0 - smoothstep(0.6, 1.0, gone)) * (1.5 if stage == 3 else 1.0)
	for i in _flies:
		var a := time * (1.7 + 0.13 * (i % 9)) * (1.0 if i % 2 else -1.0) + i * 2.39
		var r := (0.34 + 0.22 * sin(time * 1.1 + i * 1.7)) * _spread
		var h := 0.35 + 1.55 * fposmod(i * 0.618 + time * 0.04 * (1 + i % 3), 1.0)
		var at := Vector3(cos(a) * r, h + 0.06 * sin(time * 6.0 + i), sin(a) * r)
		var turn := Basis(Vector3.UP, -a) * Basis(Vector3.RIGHT, 1.2 + 0.9 * sin(time * 34.0 + i * 1.3))
		mm.set_instance_transform(i, Transform3D(turn.scaled(Vector3.ONE * size), at))
