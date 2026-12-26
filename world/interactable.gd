class_name Interactable
extends StaticBody3D
## Something the player can aim at. `prompt` returns "" when there is nothing to do.

var id := ""
var prompt: Callable
var act: Callable

static func create(parent: Node3D, name_id: String, at: Vector3, size: Vector3, prompt_fn: Callable, act_fn: Callable) -> Interactable:
	var node := Interactable.new()
	node.name = "Use_" + name_id
	node.id = name_id
	node.prompt = prompt_fn
	node.act = act_fn
	node.collision_layer = 2
	node.collision_mask = 0
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	node.add_child(shape)
	parent.add_child(node)
	node.position = at
	return node
