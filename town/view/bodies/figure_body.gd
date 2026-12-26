class_name FigureBody
extends TownBody
## A creature on the same skeleton as the neighbours, which is most of what is wrong with it.

var figure := Figure.new()
var arms: Array[Reach] = []
var _aim := Vector2.ZERO
var _twitch := Vector3.ZERO
var _twitch_in := 3.0

func wear(id: String, tone: Color, tints := {}, female := false, fades := false) -> void:
	figure.fades = figure.fades or fades
	if not figure.get_parent():
		add_child(figure)
	figure.setup(id, id, tone, female)
	for part: String in tints:
		if figure.looks.has(part):
			figure.looks[part].set_shader_parameter("tint", Color(tints[part]))
	for solver in figure.arms:
		arms.append(Reach.new(solver))

func eyes_like(iris: Color, glow: float, cloud := 0.0, pupil := 0.17) -> void:
	var m: ShaderMaterial = figure.looks.eyes
	m.set_shader_parameter("iris", iris)
	m.set_shader_parameter("glow", glow)
	m.set_shader_parameter("cloud", cloud)
	m.set_shader_parameter("pupil", pupil)
	m.set_shader_parameter("blood", 0.7)

func grip(i: int, basis_: Basis, at: Vector3, curl: float, delta: float, speed := 7.0) -> void:
	arms[i].target = Transform3D(basis_, at)
	arms[i].curl = curl
	arms[i].speed = speed
	arms[i].pose(delta, time)

## Turns neck, head and eyes to `watch`. `low` and `high` limit the nod; a body on all fours needs a long way up.
func aim(delta: float, side: float, speed := 4.0, high := -0.7, low := 0.6, rest := Vector2.ZERO, tilt := 0.0) -> void:
	var want := rest
	var chest := figure.at("chest")
	if watch:
		var l := (figure.global_transform * chest).affine_inverse() * watch.global_position - Vector3(0, 0.36, 0.05)
		var flat := Vector2(l.x, l.z).length()
		var pitch := -atan2(l.y, flat)
		var yaw := atan2(l.x, l.z)
		if absf(yaw) > PI * 0.5 and high < -1.0:          # past straight up, over the back
			yaw = 0.0
			pitch = high
		want = Vector2(clampf(yaw, -side, side), clampf(pitch, high, low))
	# Now and then something in the neck slips.
	_twitch_in -= delta
	if _twitch_in < 0.0:
		_twitch_in = randf_range(2.5, 8.0)
		_twitch = Vector3(randf_range(-0.12, 0.12), randf_range(-0.25, 0.25), randf_range(-0.35, 0.35))
	_twitch *= exp(-9.0 * delta)
	_aim = _aim.lerp(want, 1.0 - exp(-speed * delta))
	figure.turn("neck", Quaternion.from_euler(Vector3(_aim.y * 0.5, _aim.x * 0.45, tilt * 0.4)))
	figure.turn("head", Quaternion.from_euler(Vector3(_aim.y * 0.5, _aim.x * 0.55, tilt * 0.6) + _twitch))
	figure.gaze(want.x - _aim.x, want.y - _aim.y)
