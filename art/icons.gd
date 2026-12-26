extends SceneTree
## Photographs every carried thing for the bag: godot --path . --script art/icons.gd
const PX := 128

func _initialize() -> void:
	_go.call_deferred()

func _go() -> void:
	DirAccess.make_dir_recursive_absolute("res://assets/textures/icons")
	var v := SubViewport.new()
	v.size = Vector2i(PX * 2, PX * 2)
	v.transparent_bg = true
	v.own_world_3d = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color("c9b79a")
	env.environment.ambient_light_energy = 0.55
	v.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation = Vector3(-0.8, 0.6, 0)
	sun.light_energy = 1.5
	sun.light_color = Color("ffe6bd")
	v.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	v.add_child(cam)
	for id: String in Items.ALL.keys() + Gear.TOOLS.keys():
		var item: Node3D = GearMesh.create(id)
		var tilt := Node3D.new()
		tilt.add_child(item)
		v.add_child(tilt)
		tilt.rotation = Vector3(0.12, -0.35, -0.5 if id in ["pagi", "tabla"] else -0.08)
		await process_frame
		var box := AABB()
		for m: MeshInstance3D in item.find_children("*", "MeshInstance3D", true, false):
			var b := m.global_transform * m.get_aabb()
			box = b if box.size == Vector3.ZERO else box.merge(b)
		cam.size = maxf(box.size.x, box.size.y) * 1.08
		cam.position = box.get_center() + Vector3(0, 0, 2)
		for i in 4:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := v.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.fix_alpha_edges()
		img.resize(PX, PX, Image.INTERPOLATE_LANCZOS)
		img.save_png("res://assets/textures/icons/%s.png" % id)
		tilt.free()
	quit()
