class_name OmenView
extends Node3D
## Draws the procession and the blue fire. Built once, behind the title card, so neither stutters on arrival.

var _line: Array[MournerBody] = []
var _glow: Array[OmniLight3D] = []
var _fire := Node3D.new()
var _fire_mat := ShaderMaterial.new()
var _fire_light := OmniLight3D.new()
var _shine := 0.0
var _t := 0.0

func _ready() -> void:
	for i in Omen.WALKERS:
		var m := MournerBody.new()
		m.last = i == Omen.WALKERS - 1
		add_child(m)
		m.scale = Vector3.ONE * (0.94 + 0.035 * ((i * 5) % 4))
		m.position = Vector3(i * 0.5 - 2.0, 0, -4.0)
		m.appear(1.0)
		_line.append(m)
	for i in 3:
		var l := OmniLight3D.new()
		l.light_color = Color("ffab5e")
		l.light_energy = 0.0
		l.omni_range = 5.5
		add_child(l)
		_glow.append(l)
	add_child(_fire)
	var ball := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.5, 1.9)
	ball.mesh = q
	_fire_mat.shader = preload("res://shaders/coldfire.gdshader")
	_fire_mat.set_shader_parameter("noise_tex", preload("res://assets/textures/noise.png"))
	ball.material_override = _fire_mat
	ball.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fire.add_child(ball)
	_fire_light.light_color = Color("58e0d4")
	_fire_light.omni_range = 9.0
	_fire_light.light_energy = 0.0
	_fire.add_child(_fire_light)
	_fire.position = Vector3(0, 1.1, -5.0)

func update(session: Session, eye: Vector3, delta: float) -> void:
	_t += delta
	var o: Array = session.now.omen
	var kind: String = o[0] if not o.is_empty() else ""
	var was: Array = session.before.omen
	var x := 0.0
	var z := 0.0
	if kind != "":
		x = lerpf(was[1], o[1], session.alpha) if not was.is_empty() else float(o[1])
		z = lerpf(was[2], o[2], session.alpha) if not was.is_empty() else float(o[2])
	_procession(o if kind == "prusisyon" else [], x, eye, delta)
	_santelmo(kind == "santelmo", Vector3(x, 0, z), eye, delta)

func _procession(o: Array, x: float, eye: Vector3, delta: float) -> void:
	var nearest := INF
	for i in _line.size():
		var m := _line[i]
		if o.is_empty():
			m.visible = false
			m.appear(0.0)
			m.set_process(false)
			continue
		var wx: float = x - o[3] * i * Omen.SPACING
		var there := smoothstep(Omen.EDGE, Omen.EDGE - 5.0, absf(wx))
		var d := absf(wx - eye.x)
		nearest = minf(nearest, d)
		m.set_process(there > 0.0 and d < 34.0)
		m.appear(there * 0.92)
		m.visible = there > 0.0 and d < 34.0
		m.stare = o[4]
		# They glide. Only the hem and the flames move.
		m.position = Vector3(wx, 0.03 + 0.015 * sin(_t * 1.7 + i), Omen.LANE + 0.10 * sin(i * 2.3))
		m.rotation.y = PI * 0.5 * o[3]
	for i in _glow.size():
		var l := _glow[i]
		var want := 0.0
		if not o.is_empty():
			var wx: float = x - o[3] * (1 + i * 3) * Omen.SPACING
			l.position = Vector3(wx + o[3] * 0.4, 1.35, Omen.LANE)
			want = smoothstep(Omen.EDGE, Omen.EDGE - 5.0, absf(wx)) * (1.5 + 0.15 * sin(_t * 9.0 + i * 2.0))
		l.light_energy = lerpf(l.light_energy, want, 1.0 - exp(-4.0 * delta))
		l.visible = l.light_energy > 0.02
	Sfx.loop("dasal", remap(clampf(nearest, 3.0, 26.0), 3.0, 26.0, 0.0, -20.0) if nearest < INF else -60.0, Vector3(clampf(eye.x, x - Omen.WALKERS * Omen.SPACING, x + Omen.WALKERS * Omen.SPACING), 1.4, Omen.LANE) if nearest < INF else null)

func _santelmo(on: bool, at: Vector3, eye: Vector3, delta: float) -> void:
	_shine = move_toward(_shine, 1.0 if on else 0.0, delta * (0.8 if on else 2.2))
	_fire.visible = _shine > 0.0
	if on:
		_fire.position = at + Vector3(0.12 * sin(_t * 0.9), 1.15 + 0.16 * sin(_t * 1.6), 0.12 * cos(_t * 1.1))
		Sfx.loop("santelmo", -3.0, _fire.position)
	else:
		Sfx.loop("santelmo", -60.0)
	var flick := 0.85 + 0.15 * sin(_t * 13.0) * sin(_t * 7.3)
	_fire_mat.set_shader_parameter("power", _shine * flick)
	_fire_light.light_energy = _shine * flick * 2.4
