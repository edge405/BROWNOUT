class_name MoneyProp
extends Node3D
## Payment on the counter. Real bills stay bills. False ones are leaves, but only under the light.

var _bills := Node3D.new()
var _leaves := Node3D.new()
var _false := false
var _seen := 0.0

func _ready() -> void:
	add_child(_bills)
	add_child(_leaves)
	for i in 3:
		var bill := MeshInstance3D.new()
		var q := PlaneMesh.new()
		q.size = Vector2(0.155, 0.066)
		q.subdivide_width = 6
		bill.mesh = q
		bill.material_override = Materials.label("bill")
		_bills.add_child(bill)
		bill.transform = Transform3D(Basis(Vector3.UP, 0.25 + i * 0.22) * Basis(Vector3.BACK, 0.03 * (i - 1)), Vector3(i * 0.02, 0.003 + i * 0.004, i * 0.013))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 8
	for s in N:
		for side: float in [-1.0, 1.0]:
			var p := func(t: float, e: float) -> Vector3: return Vector3((t - 0.5) * 0.17, 0.020 * sin(t * 3.0) + 0.014 * e, side * e * 0.040 * sin(pow(t, 0.8) * PI))
			var t0 := float(s) / N
			var t1 := float(s + 1) / N
			var quad := [p.call(t0, 0.0), p.call(t1, 0.0), p.call(t1, 1.0), p.call(t0, 1.0)]
			for i: int in ([0, 2, 1, 0, 3, 2] if side < 0.0 else [0, 1, 2, 0, 2, 3]):
				st.set_color(Color("4a3a1c") if i < 2 else Color("6b5a26"))
				st.add_vertex(quad[i])
	st.generate_normals()
	var mesh := st.commit()
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.7
	for i in 5:
		var leaf := MeshInstance3D.new()
		leaf.mesh = mesh
		leaf.material_override = m
		_leaves.add_child(leaf)
		leaf.transform = Transform3D(Basis(Vector3.UP, i * 1.35), Vector3(sin(i * 2.1) * 0.045, 0.004 + i * 0.004, cos(i * 1.7) * 0.03))
	clear_away()

func lay(leaves: bool) -> void:
	_false = leaves
	_seen = 0.0
	visible = true
	_bills.visible = true
	_leaves.visible = false

func clear_away() -> void:
	visible = false

func showing_leaves() -> bool:
	return visible and _leaves.visible

func reveal(lit: bool, delta: float) -> void:
	if not _false:
		return
	_seen = clampf(_seen + (delta * 4.0 if lit else -delta * 1.5), 0.0, 1.0)
	var now := _seen > 0.5
	if now != _leaves.visible:
		_leaves.visible = now
		_bills.visible = not now
		if now:
			Sfx.at("pack", global_position, -10.0, 0.7)
