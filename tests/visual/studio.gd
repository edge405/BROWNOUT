extends SceneTree
## Renders visitors for inspection: godot --script tests/visual/studio.gd -- berto nena ...
func _initialize() -> void: run.call_deferred()
func run() -> void:
	var ids := OS.get_cmdline_user_args()
	if ids.is_empty(): ids = PackedStringArray(People.ALL.keys())
	root.size = Vector2i(1600, 900)
	var world := Node3D.new(); root.add_child(world)
	var cam := Camera3D.new(); world.add_child(cam); cam.fov = 40
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("0b1018")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("6d7f9c"); env.ambient_light_energy = 0.35
	env.tonemap_mode = Environment.TONE_MAPPER_ACES; env.ssao_enabled = true; cam.environment = env
	var key := SpotLight3D.new(); world.add_child(key); key.position = Vector3(-0.7, 2.1, 1.7); key.look_at(Vector3(0, 1.3, -0.5)); key.light_energy = 6; key.light_color = Color("ffd9a8"); key.spot_range = 7; key.shadow_enabled = true
	var rim := OmniLight3D.new(); world.add_child(rim); rim.position = Vector3(0.9, 1.9, -1.5); rim.light_color = Color("7fa4e0"); rim.light_energy = 1.5
	var top := MeshInstance3D.new(); var bm := BoxMesh.new(); bm.size = Vector3(7, 0.08, 0.9); top.mesh = bm; world.add_child(top); top.position = Vector3(0, 0.972, 0.13)
	var tm := StandardMaterial3D.new(); tm.albedo_color = Color("5c3822"); tm.roughness = 0.5; top.material_override = tm
	var n := 0
	for id in ids:
		var v := Visitor.new(); world.add_child(v); v.setup(id, n % 2 == 0); v.stand_now(); v.place_hands(); v.gaze_target = cam
		if n % 2 == 1: v.grow_third("wrong" if n % 4 == 1 else "twin")
		cam.position = Vector3(0.0, 1.55, 1.1); cam.look_at(Vector3(0, 1.32, -0.5))
		await create_timer(2.6).timeout
		root.get_texture().get_image().save_png("res://build/st_%s.png" % id)
		cam.position = Vector3(0.12, 1.55, 0.18); cam.look_at(v.to_global(Vector3(0, 1.52, 0)))
		await create_timer(0.6).timeout
		root.get_texture().get_image().save_png("res://build/st_%s_face.png" % id)
		v.queue_free(); n += 1
	quit()
