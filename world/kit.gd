extends Node3D
# Small shared construction kit. Sizes and positions are in meters.
var palette := {}

func surface(hex: String) -> StandardMaterial3D:
	if not palette.has(hex):
		var mat := StandardMaterial3D.new()
		mat.albedo_color = Color(hex.trim_prefix("+"))
		if hex.begins_with("+"):
			mat.emission_enabled = true
			mat.emission = mat.albedo_color
			mat.emission_energy_multiplier = 1.35
		palette[hex] = mat
	return palette[hex]

func part(mesh: Mesh, pos: Vector3, hex: String) -> MeshInstance3D:
	var obj := MeshInstance3D.new()
	obj.mesh = mesh
	obj.material_override = surface(hex)
	add_child(obj)
	obj.position = pos
	return obj

func box(pos: Vector3, size3: Vector3, hex: String) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size3
	return part(mesh, pos, hex)

func oval(pos: Vector3, size3: Vector3, hex: String) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radial_segments = 16
	mesh.rings = 10
	var obj := part(mesh, pos, hex)
	obj.scale = size3
	return obj

func tube(pos: Vector3, r: float, height: float, hex: String, top: float = -1) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.radial_segments = 16
	mesh.bottom_radius = r
	mesh.top_radius = top if top >= 0 else r
	mesh.height = height
	return part(mesh, pos, hex)

func signboard(words: String, pos: Vector3, size_px: int, hex: String) -> Label3D:
	var label := Label3D.new()
	label.text = words
	label.pixel_size = 0.001
	label.font_size = size_px
	label.outline_size = 0
	label.modulate = Color(hex)
	add_child(label)
	label.position = pos
	return label
