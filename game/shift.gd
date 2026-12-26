extends Node3D
const Visitor = preload("res://world/customer.gd")
const Orders = ["Isang kape po.", "May gatas pa?", "Pabili po ng asin.", "Suka po.", "May pancit pa?"]
const COUNTER_TARGET := Vector3(0, 1.35, -0.45)
const REACH := 3.31
const CLOSE_SECONDS := 1.25
var shop
var visitor
var camera := Camera3D.new()
var beam := SpotLight3D.new()
var bulb := OmniLight3D.new()
var curtain: MeshInstance3D
var hud := Label.new()
var note := Label.new()
var controls := Label.new()
var sound := AudioStreamPlayer.new()
var round_id := 0
var pattern := [false,true,false,true,false]
var state := "inspect"
var elapsed := 0.0
var pause_screen := false
var closing_left := 0.0
var prompting_position := false

func _ready() -> void:
	shop = $Shop
	add_child(camera)
	camera.position = Vector3(0,1.56,2.44)
	camera.fov = 64
	camera.rotation.x = -0.046
	camera.current = true
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("101f35")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("a1b3cf")
	env.ambient_light_energy = 0.22
	camera.environment = env
	add_child(bulb)
	bulb.position = Vector3(-1.2,2.25,1.17)
	bulb.light_color = Color("ffbb77")
	bulb.omni_range = 5
	bulb.light_energy = 1.7
	bulb.shadow_enabled = true
	camera.add_child(beam)
	beam.spot_range = 6
	beam.spot_angle = 21
	beam.spot_angle_attenuation = 0.7
	beam.light_color = Color("ffebcc")
	beam.light_energy = 3.25
	beam.position = Vector3(0.1,-0.15,0)
	beam.visible = false
	var moon := DirectionalLight3D.new()
	add_child(moon)
	moon.rotation_degrees = Vector3(-56,151,0)
	moon.light_color = Color("719add")
	moon.light_energy = 0.27
	curtain = shop.box(Vector3(0,3.12,-0.23),Vector3(2.57,1.47,0.06),"21434c")
	for i in range(13):
		var strip = shop.box(Vector3.ZERO,Vector3(2.56,0.02,0.03),"12262b")
		strip.reparent(curtain)
		strip.position = Vector3(0,i*0.11-0.67,0.04)
	var rain := CPUParticles3D.new()
	add_child(rain)
	rain.amount = 510
	rain.lifetime = 0.68
	rain.preprocess = 0.68
	rain.position = Vector3(0,4.4,-3.6)
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(5.8,0.1,2.5)
	rain.direction = Vector3(-0.1,-1,0)
	rain.spread = 4
	rain.initial_velocity_min = 7.0
	rain.initial_velocity_max = 9.0
	var streak := BoxMesh.new()
	streak.size = Vector3(0.006,0.127,0.006)
	streak.material = shop.surface("617888")
	rain.mesh = streak
	add_child(sound)
	var loop := AudioStreamPlayer.new()
	add_child(loop)
	loop.stream = load("res://assets/roof.wav")
	loop.finished.connect(loop.play.bind(0.0))
	if AudioServer.get_driver_name() != "Dummy":
		loop.play()
	for item in [hud,note,controls]:
		add_child(item)
		item.add_theme_color_override("font_shadow_color",Color.BLACK)
		item.add_theme_constant_override("shadow_offset_x",2)
		item.add_theme_constant_override("shadow_offset_y",2)
		item.add_theme_constant_override("outline_size",5)
		item.add_theme_font_size_override("font_size",20)
	hud.position = Vector2(36,26)
	hud.modulate = Color("ffd390")
	note.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	note.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	note.offset_top = -122
	note.add_theme_font_size_override("font_size",24)
	controls.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	controls.offset_top = -55
	controls.modulate = Color("f6d5a3")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	restart()

func restart() -> void:
	pause_screen = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	round_id = 0
	var tail := [false,true,true]
	tail.shuffle()
	pattern = [false,true] + tail
	camera.position = Vector3(0,1.56,2.44)
	camera.rotation = Vector3(-0.046,0,0)
	beam.visible = false
	arrive()

func arrive() -> void:
	if is_instance_valid(visitor):
		visitor.queue_free()
	visitor = Visitor.new()
	add_child(visitor)
	visitor.build(round_id,pattern[round_id])
	visitor.position = Vector3(0,0,-0.53)
	curtain.position.y = 3.12
	bulb.visible = round_id == 0
	state = "inspect"
	closing_left = 0.0
	prompting_position = false
	hud.text = "B R O W N O U T     /     %02d  ·  05" % (round_id+1)
	show_order()
	controls.text = "WASD   Walk       F   Light       E   Serve       Q   Shutter       Esc   Pause"

func show_order() -> void:
	var hint := "Two hands? Serve. Three hands? Shut the window."
	if round_id > 0 and not beam.visible:
		hint = "The power is out. Press F for your flashlight."
	note.text = "“%s”\n%s" % [Orders[round_id], hint]

func facing_counter() -> bool:
	var offset := COUNTER_TARGET - camera.global_position
	return offset.length() <= REACH and (-camera.global_basis.z).dot(offset.normalized()) >= 0.7

func decide(deny: bool) -> void:
	if pause_screen or state != "inspect":
		return
	if not facing_counter():
		prompting_position = true
		note.text = "“%s”\nFace the customer and move closer." % Orders[round_id]
		return
	state = "closing"
	sound.stream = load("res://assets/bolt.wav")
	if AudioServer.get_driver_name() != "Dummy":
		sound.play()
	controls.text = ""
	if deny != pattern[round_id]:
		state = "end"
		note.text = "A third hand slipped inside." if not deny else "That customer had only two hands."
	elif round_id == pattern.size()-1:
		state = "end"
		note.text = "5:12 AM     •     The lights return. You made it through the night."
		bulb.visible = true
	else:
		note.text = "The latch holds." if deny else "“Salamat po.”"
	if state == "end":
		controls.text = "R    Play again         Esc    Pause"
	else:
		closing_left = CLOSE_SECONDS

func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.keycode == KEY_ESCAPE:
			pause_screen = not pause_screen
			Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if pause_screen else Input.MOUSE_MODE_CAPTURED
			hud.text = "PAUSED    /    Esc to resume" if pause_screen else "B R O W N O U T     /     %02d  ·  05" % (round_id+1)
		elif not pause_screen:
			match event.keycode:
				KEY_F:
					beam.visible = not beam.visible
					if state == "inspect" and not prompting_position:
						show_order()
				KEY_E: decide(false)
				KEY_Q: decide(true)
				KEY_R:
					if state == "end":
						restart()
	if event is InputEventMouseMotion and not pause_screen:
		camera.rotation.y -= event.relative.x*0.002
		camera.rotation.x = clampf(camera.rotation.x-event.relative.y*0.002,-1.32,1.32)

func _process(delta: float) -> void:
	if pause_screen:
		return
	elapsed += delta
	visitor.rotation.y = 0.014*sin(elapsed*1.35)
	if state != "inspect":
		curtain.position.y = move_toward(curtain.position.y,1.74,delta*5)
	if state == "closing":
		closing_left -= delta
		if closing_left <= 0.0:
			round_id += 1
			arrive()
	var movement := Vector3(float(Input.is_key_pressed(KEY_D))-float(Input.is_key_pressed(KEY_A)),0,float(Input.is_key_pressed(KEY_S))-float(Input.is_key_pressed(KEY_W)))
	camera.position += movement.normalized().rotated(Vector3.UP,camera.rotation.y)*2.1*delta
	camera.position.z = clampf(camera.position.z,0.91,4.62)
	camera.position.x = clampf(camera.position.x,-2.23,2.23)
	if prompting_position and state == "inspect" and facing_counter():
		prompting_position = false
		show_order()
