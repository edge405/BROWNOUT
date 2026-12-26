class_name Materials
extends RefCounted
## Shared surfaces. One material per name, tinted per vertex, so geometry can be batched.

static var _cache := {}

static func surface(id: String) -> StandardMaterial3D:
	if _cache.has(id):
		return _cache[id]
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
