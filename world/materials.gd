class_name Materials
extends RefCounted
## Shared surfaces. One material per name, tinted per vertex, so geometry can be batched.

static var _cache := {}

static func surface(id: String) -> Material:
	if _cache.has(id):
		return _cache[id]
	if id == "asphalt":
		var w := ShaderMaterial.new()
		w.shader = preload("res://shaders/wet.gdshader")
		for part: Array in [["albedo_tex", "a"], ["normal_tex", "n"], ["rough_tex", "r"]]:
			w.set_shader_parameter(part[0], load("res://assets/textures/asphalt_%s.png" % part[1]))
		_cache[id] = w
		return w
	if id == "plants":
		var p := ShaderMaterial.new()
		p.shader = preload("res://shaders/plants.gdshader")
		p.set_shader_parameter("sheet", load("res://assets/textures/plants.png"))
		_cache[id] = p
		return p
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	match id:
		"metal":
			m.metallic = 0.8
			m.roughness = 0.42
		"dark":
			m.roughness = 0.9
		"plastic":
			m.roughness = 0.35
		"glass":
			m.roughness = 0.08
			m.metallic_specular = 0.7
		"glow":
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		"goods":
			m.albedo_texture = load("res://assets/textures/goods.png")
			m.texture_repeat = false
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			m.roughness = 0.38
		"clear":
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.albedo_color = Color(1, 1, 1, 0.20)
			m.roughness = 0.06
			m.metallic_specular = 0.9
		"matte":
			m.roughness = 0.85
		_:
			m.albedo_texture = load("res://assets/textures/%s_a.png" % id)
			m.normal_enabled = true
			m.normal_texture = load("res://assets/textures/%s_n.png" % id)
			m.roughness_texture = load("res://assets/textures/%s_r.png" % id)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if id == "leaf":
				m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				m.alpha_scissor_threshold = 0.4
				m.cull_mode = BaseMaterial3D.CULL_DISABLED
				m.roughness_texture = null
				m.roughness = 1.0
				m.metallic_specular = 0.05
	_cache[id] = m
	return m

## A sculpt, kept in memory while the game runs: loading one mid-night costs a visible hitch.
static func model(id: String) -> PackedScene:
	var key := "model:" + id
	if not _cache.has(key):
		_cache[key] = load("res://assets/models/%s.glb" % id)
	return _cache[key]

static func figure(id: String) -> PackedScene:
	var key := "figure:" + id
	if not _cache.has(key):
		_cache[key] = load("res://assets/figures/%s.glb" % id)
	return _cache[key]

static func skin(id: String) -> Texture2D:
	var key := "skin:" + id
	if not _cache.has(key):
		_cache[key] = load("res://assets/textures/skin/%s.png" % id)
	return _cache[key]

## Loads everyone who may come to the window tonight, behind the opening card.
static func ready_people() -> void:
	for id: String in People.ALL:
		figure(id)
		skin(id)
	figure("arm_wrong")
	figure("arm_twin")
	for id: String in ["arm_wrong", "mananang"]:
		skin(id)
	figure("mananang")

static func label(id: String, unshaded := false) -> StandardMaterial3D:
	var key := "label:" + id
	if not _cache.has(key):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/labels/%s.png" % id)
		m.roughness = 0.55
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		if unshaded:
			m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_cache[key] = m
	return _cache[key]

static func release() -> void:
	_cache.clear()
