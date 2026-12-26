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
		tag.text = "%s  P%d" % [String(Items.ALL[id].name).capitalize(), Items.ALL[id].price]
		tag.font = load("res://assets/fonts/Kalam-Bold.ttf")
		tag.font_size = 52
		tag.pixel_size = 0.0011
		tag.outline_size = 0
		tag.modulate = Color("8d1b14") if bay[1] else Color("1d2a5c")
		tag.shaded = true
		add_child(tag)
		tag.transform = f * Transform3D(_lean(id), Vector3(at.x, at.y - 0.034, 0.1875))
	var b := MeshBatch.new()
	for id: String in Items.ALL:
		var bay: Array = Store.BAYS[id]
		var f := Store.shelf_frame(bay[0])
		b.box("matte", f * Vector3(-0.66 + bay[1] * 1.32, [0.80, 1.24][bay[2]] - 0.034, 0.182), Vector3(0.40, 0.078, 0.005), Color("cdb287") if bay[2] else Color("e6dbbd"), f.basis * _lean(id), 0.001)
	b.commit(self, false)
	restock()

## Cards are cut from old boxes and tacked on by hand, so none hangs quite straight.
static func _lean(id: String) -> Basis:
	return Basis(Vector3.BACK, sin(id.hash() % 97) * 0.035)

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
