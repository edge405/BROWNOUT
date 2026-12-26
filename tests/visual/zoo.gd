extends Node
## Creature line-up for inspection: --run=visual/zoo -- names. --strip films eight moments of each, from the side.
func _ready() -> void: run.call_deferred()
func run() -> void:
	var world := Node3D.new(); add_child(world); var cam := Camera3D.new(); world.add_child(cam); cam.fov = 45
	var env := Environment.new(); env.background_mode = Environment.BG_COLOR; env.background_color = Color("0b1018"); env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; env.ambient_light_color = Color("6d7f9c"); env.ambient_light_energy = 0.4; env.tonemap_mode = Environment.TONE_MAPPER_FILMIC; env.tonemap_exposure = 1.4; env.ssao_enabled = true; cam.environment = env
	var key := SpotLight3D.new(); world.add_child(key); key.position = Vector3(-1.6, 2.6, 4.0); key.look_at(Vector3(0, 1.0, 0)); key.light_energy = 6; key.light_color = Color("ffe6c4"); key.spot_range = 12; key.spot_angle = 35; key.shadow_enabled = true
	var rim := OmniLight3D.new(); world.add_child(rim); rim.position = Vector3(1.6, 2.4, -2.0); rim.light_color = Color("7fa4e0"); rim.light_energy = 3.0
	var fl := MeshInstance3D.new(); var pm := PlaneMesh.new(); pm.size = Vector2(12, 12); fl.mesh = pm; world.add_child(fl); fl.material_override = Materials.surface("cement")
	var sets := {"dog": [DogBody, ["aswang", 0, 0, 0, 0, "chase", 4.0], 2.6, 0.75], "howl": [DogBody, ["aswang", 0, 0, 0, 0, "howl", 0.0], 2.6, 0.8], "tikbalang": [TikbalangBody, ["tikbalang", 0, 0, 0, 0, "lead", 2.5, 1], 4.4, 1.35], "kapre": [KapreBody, ["kapre", 0, 0, 0, 0, "sit", 0.0, 0.2, 0], 4.0, 0.6], "lady": [LadyBody, ["white", 0, 0, 0, 0, "drift", 1.0, 1, 0.0, 1], 2.7, 1.0], "mananang": [MananangBody, ["manananggal", 0, 0, 0, 0, "circle", 3.0], 3.8, 0.6], "dive": [MananangBody, ["manananggal", 0, 0, 0, 0, "dive", 9.0], 3.6, 0.4], "bird": [BirdBody, ["tiktik", 0, 0, 0, 0, "over", 3.0, 0.2], 2.0, 0.0], "half": [HalfBody, ["half", 0, 0, 0, 0, "", 0.0], 2.2, 0.6], "lure": [DogBody, ["aswang", 0, 0, 0, 0, "lure", 0.0, "nena", "hands"], 2.4, 1.0], "prowl": [DogBody, ["aswang", 0, 0, 0, 0, "prowl", 1.6], 2.6, 0.75], "stand": [DogBody, ["aswang", 0, 0, 0, 0, "pound", 0.0], 3.0, 1.0], "race": [TikbalangBody, ["tikbalang", 0, 0, 0, 0, "race", 5.0, 1], 4.4, 1.35], "stomp": [TikbalangBody, ["tikbalang", 0, 0, 0, 0, "stomp", 0.0, 1], 4.4, 1.35], "walk": [null, [], 2.7, 0.95]}
	var want := []; for a in OS.get_cmdline_user_args(): if sets.has(a): want.append(a)
	if want.is_empty(): want = sets.keys()
	for n: String in want:
		var c: Array = sets[n]; var b: Node3D
		if c[0]: b = c[0].new(); world.add_child(b); b.watch = cam; b.show_state(c[1])
		else: b = Visitor.new(); world.add_child(b); b.setup("dado", true); b.stride = 1.8; b.gaze_target = cam
		b.position.y = {"kapre": 0.75, "mananang": 0.7, "dive": 0.7, "bird": 0.3}.get(n, 0.0); b.rotation.y = {"dog": 0.9, "howl": 0.7, "walk": 0.8, "kapre": 0.35, "tikbalang": 0.3}.get(n, 0.15)
		cam.position = Vector3(0, c[3] + 0.3, c[2]); cam.look_at(Vector3(0, c[3], 0)); await get_tree().create_timer(1.6).timeout
		if "--strip" in OS.get_cmdline_user_args():
			b.rotation.y = 1.25; var film := Image.create(8 * 400, 350, false, Image.FORMAT_RGB8)
			for i in 8:
				await get_tree().create_timer(0.085).timeout; await RenderingServer.frame_post_draw
				var im := get_tree().root.get_texture().get_image(); im.convert(Image.FORMAT_RGB8); im.resize(400, 350); film.blit_rect(im, Rect2i(0, 0, 400, 350), Vector2i(i * 400, 0))
			film.save_png("res://build/strip_%s.png" % n)
		await RenderingServer.frame_post_draw; get_tree().root.get_texture().get_image().save_png("res://build/shot_zoo_%s.png" % n); b.queue_free()
	get_tree().quit()
