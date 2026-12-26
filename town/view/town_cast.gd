class_name TownCast
extends Node3D
## Bodies for everyone and everything in the snapshot, moved smoothly between ticks.

static var BODIES := {kapre = KapreBody, white = LadyBody, tiktik = BirdBody, tikbalang = TikbalangBody, aswang = DogBody, manananggal = MananangBody, half = HalfBody, shadow = ShadowBody}
const FAR := 44.0

var eye: Node3D
var lens: Node3D             ## The camera in use, which may be a CCTV.
var guest: Visitor           ## Whoever stands at the window.
var _pool := {}
var _step := {}
var _tik := 0.0

## Builds the night's creatures behind the title card, so nothing stutters when one appears.
func warm(kinds: Array) -> void:
	Materials.ready_people()
	for kind: String in kinds:
		var key := {"white": "white0"}.get(kind, kind + "0") as String
		var b := _make(kind)
		_pool[key] = b
		b.position = Vector3(0, 0.4, -3.0)
		b.show_state([kind, 0.0, -3.0, 0.0, PI, "", 0.0])
		if kind == "manananggal":
			_pool["half0"] = _make("half")
	var v := Visitor.new()
	add_child(v)
	v.setup("berto", true)
	v.position = Vector3(1, 0, -3)
	_pool["warm"] = v

func _make(kind: String) -> TownBody:
	var b: TownBody = BODIES[kind].new()
	add_child(b)
	b.watch = eye
	return b

func update(s: Session, delta: float) -> void:
	var alive := {}
	guest = null
	var old := {}
	for f: Array in s.before.folk:
		old[f[0]] = f
	for f: Array in s.now.folk:
		_folk(f, old.get(f[0], f), s.alpha, delta, alive)
	var seen := {}
	var was := {}
	for b: Array in s.before.beings:
		seen[b[0]] = int(seen.get(b[0], -1)) + 1
		was[b[0] + str(seen[b[0]])] = b
	seen.clear()
	for b: Array in s.now.beings:
		seen[b[0]] = int(seen.get(b[0], -1)) + 1
		var key: String = b[0] + str(seen[b[0]])
		alive[key] = true
		if not _pool.has(key):
			_pool[key] = _make(b[0])
		var body: TownBody = _pool[key]
		var a: Array = was.get(key, b)
		if Vector2(a[1], a[2]).distance_to(Vector2(b[1], b[2])) > 2.0:
			a = b
		body.position = Vector3(lerpf(a[1], b[1], s.alpha), lerpf(a[3], b[3], s.alpha), lerpf(a[2], b[2], s.alpha))
		if b[0] == "kapre":
			_sit(body, b)
		else:
			body.rotation.y = lerp_angle(body.rotation.y, b[4] + PI, 1.0 - exp(-12.0 * delta))
		body.watch = eye
		if b[0] != "white" and b[0] != "shadow":
			body.visible = body.position.distance_to(lens.global_position) < FAR
		body.show_state(b)
		_being_sound(key, b, body, delta)
	for p: Array in s.now.players:
		_mate(p, s.before.players, s.alpha, delta, alive)
	for key: String in _pool.keys():
		if not alive.has(key):
			if key.begins_with("f") or key.begins_with("p"):
				_pool[key].queue_free()
				_pool.erase(key)
			else:
				_pool[key].visible = false
				if key == "white0":
					(_pool[key] as LadyBody).position.y = -20.0

## The smoker rests on a low branch, against the trunk.
func _sit(body: TownBody, b: Array) -> void:
	var i: int = b[8]
	var tree := TownMap.TREES[i]
	var side: float = TownMap.TREE_SIDE[i]
	body.position = Vector3(tree.x + 0.05, 3.12, tree.y + side * (TownMap.TREE_R[i] + 0.55))
	body.rotation.y = 0.0 if side > 0.0 else PI

func _folk(f: Array, a: Array, alpha: float, delta: float, alive: Dictionary) -> void:
	var key := "f%d" % f[0]
	alive[key] = true
	var at := Vector3(lerpf(a[3], f[3], alpha), 0, lerpf(a[4], f[4], alpha))
	if not _pool.has(key):
		var made := Visitor.new()
		add_child(made)
		made.setup(f[2], f[8])
		made.position = at
		_pool[key] = made
	var v: Visitor = _pool[key]
	var window: bool = f[7] == "window"
	# At the counter people lean in closer than their feet can go in the simulation.
	var settle: float = v.get_meta("settle", 0.0)
	settle = move_toward(settle, 1.0 if window else 0.0, delta * 2.2)
	v.set_meta("settle", settle)
	at.z = lerpf(at.z, -0.60, smoothstep(0.0, 1.0, settle))
	v.position = at
	v.rotation.y = lerp_angle(v.rotation.y, f[5] + PI, 1.0 - exp(-10.0 * delta))
	v.stride = f[6]
	v.gaze_target = eye if at.distance_to(eye.global_position) < 5.0 else null
	v.visible = at.distance_to(lens.global_position) < FAR
	v.at_counter(window)
	if window:
		guest = v
	var pose: int = f[11]
	if pose == 0:
		v.hands = Visitor.Hands.WALK
	elif pose == 1:
		v.hands = Visitor.Hands.HIDDEN
	elif v.hands in [Visitor.Hands.WALK, Visitor.Hands.HIDDEN]:
		v.place_hands()
		Sfx.at("putdown", at + Vector3.UP, -8.0)
	if f[9] and not v.third:
		v.grow_third(f[10] if f[10] != "" else "wrong")
	v.creep = f[12]
	v.smile = smoothstep(0.0, 0.7, f[12])
	_footsteps(key, at, f[6], delta, "splash" if absf(at.z + 4.6) < 3.2 else "mud", 3, 0.8, -14.0)

func _mate(p: Array, before: Array, alpha: float, delta: float, alive: Dictionary) -> void:
	var key := "p%d" % p[0]
	alive[key] = true
	var a := p
	for q: Array in before:
		if q[0] == p[0] and Vector2(q[3], q[4]).distance_to(Vector2(p[3], p[4])) < 2.0:
			a = q
	if not _pool.has(key):
		var made := MateBody.new()
		add_child(made)
		made.dress(p[2], p[1])
		_pool[key] = made
	var m: MateBody = _pool[key]
	m.show_player(p, Vector3(lerpf(a[3], p[3], alpha), 0, lerpf(a[4], p[4], alpha)), lerp_angle(a[5], p[5], alpha), delta)
	_footsteps(key, m.position, p[12], delta, "step", 4, 0.8, -14.0)

func _footsteps(key: String, at: Vector3, pace: float, delta: float, sound: String, count: int, stride: float, db: float) -> void:
	_step[key] = float(_step.get(key, 0.0)) + pace * delta
	if _step[key] > stride:
		_step[key] = 0.0
		if at.distance_to(eye.global_position) < 16.0:
			Sfx.any(sound, count, at + Vector3(0, 0.1, 0), db)

func _being_sound(key: String, b: Array, body: TownBody, delta: float) -> void:
	var d := body.global_position.distance_to(eye.global_position)
	match b[0]:
		"aswang":
			if b[5] == "lure":
				return
			if b[5] == "stalk":
				# Soft, close behind, and a step late when you stop.
				_step[key] = float(_step.get(key, 0.0)) + b[6] * delta
				if _step[key] > 0.9:
					_step[key] = 0.0
					Sfx.any("mud", 3, body.position, -7.0)
				return
			_step[key] = float(_step.get(key, 0.0)) + b[6] * delta
			if _step[key] > 1.5 and d < 22.0:
				_step[key] = 0.0
				Sfx.at("paws", body.position, -8.0, randf_range(0.9, 1.1))
			if b[5] in ["chase", "prowl", "search"] and randf() < delta * (0.6 if b[5] == "chase" else 0.12) and d < 24.0:
				Sfx.any("growl", 2, body.position + Vector3.UP * 0.7, -2.0)
		"tikbalang":
			_footsteps(key, body.position, b[6], delta, "hoof", 2, 1.5, -1.0)
		"manananggal":
			if (body as MananangBody).beat > 0.0 and d < 40.0:
				Sfx.at("wing", body.position, 3.0 if d < 14.0 else -3.0, randf_range(0.85, 1.05))
		"tiktik":
			# Backwards, as the stories say: loud far off, faint overhead.
			_tik -= delta
			if _tik <= 0.0:
				_tik = 0.95 if b[5] == "over" else 0.62
				Sfx.at("tik", eye.global_position + (body.position - eye.global_position).limit_length(4.0), remap(clampf(d, 4.0, 30.0), 4.0, 30.0, -22.0, 1.0), randf_range(0.96, 1.04))

## 0..1 for the visual twin of the ticking. Negative when nothing ticks.
static func ticking(s: Dictionary, own: Vector2) -> float:
	for b: Array in s.beings:
		if b[0] == "tiktik":
			return clampf((Vector2(b[1], b[2]).distance_to(own) - 3.0) / 27.0, 0.0, 1.0)
	return -1.0

func body(key: String) -> Node3D:
	return _pool.get(key)
