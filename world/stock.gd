class_name Stock
extends Node3D
## Sellable goods on the shelves. Tracks what is left and draws it.

var left := {}
var points := {}
var _units := {}

func _ready() -> void:
	for id: String in Items.ALL:
		var bay: Array = Store.BAYS[id]
		var f := Store.shelf_frame(bay[0])
		var at := Vector3(-0.66 + bay[1] * 1.32, [0.80, 1.24][bay[2]], 0.05)
		points[id] = f * (at + Vector3(0, 0.17, 0.05))
		_units[id] = []
		var n: int = Items.ALL[id].stock
		for i in n:
			var unit := ItemMesh.create(id)
			add_child(unit)
			unit.transform = f * Transform3D(Basis(Vector3.UP, sin(i * 2.7 + bay[1]) * 0.07), at + Vector3((i - (n - 1) * 0.5) * 0.225, 0, 0.02 * (i % 2)))
			_units[id].append(unit)
		var tag := Label3D.new()
		tag.text = "%s   P%d" % [String(Items.ALL[id].name).to_upper(), Items.ALL[id].price]
		tag.font = load("res://assets/fonts/BarlowCondensed-SemiBold.ttf")
		tag.font_size = 40
		tag.pixel_size = 0.0011
		tag.outline_size = 0
		tag.modulate = Color("2a1610")
		tag.shaded = true
		add_child(tag)
		tag.transform = f * Transform3D(Basis.IDENTITY, Vector3(at.x, at.y - 0.028, 0.1865))
	var b := MeshBatch.new()
	for id: String in Items.ALL:
		var bay: Array = Store.BAYS[id]
		var f := Store.shelf_frame(bay[0])
		b.box("matte", f * Vector3(-0.66 + bay[1] * 1.32, [0.772, 1.212][bay[2]], 0.181), Vector3(0.42, 0.052, 0.006), Color("e9dcb4"), f.basis, 0.001)
	b.commit(self, false)
	restock()

func restock() -> void:
	for id: String in Items.ALL:
		left[id] = Items.ALL[id].stock
		_draw_units(id)

func take(id: String) -> bool:
	if left[id] <= 0:
		return false
	left[id] -= 1
	_draw_units(id)
	return true

func put_back(id: String) -> void:
	left[id] = mini(left[id] + 1, Items.ALL[id].stock)
	_draw_units(id)

func set_count(id: String, n: int) -> void:
	if left[id] != n:
		left[id] = n
		_draw_units(id)

## If an order asks for something sold out, step to the next product that is not.
func available(id: String, needed := 1) -> String:
	var ids := Items.ALL.keys()
	var at := ids.find(id)
	for i in ids.size():
		var next: String = ids[(at + i) % ids.size()]
		if left[next] >= needed:
			return next
	return id

func _draw_units(id: String) -> void:
	for i in _units[id].size():
		_units[id][i].visible = i < left[id]
