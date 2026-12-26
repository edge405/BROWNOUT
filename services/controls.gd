extends Node
## Autoload "Controls". Registers input actions in one place.

const MAP := {
	"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"run": [KEY_SHIFT], "crouch": [KEY_C, KEY_CTRL], "use": [KEY_E], "refuse": [KEY_Q], "light": [KEY_F],
	"spend": [KEY_R], "notes": [KEY_TAB], "pause": [KEY_ESCAPE],
}

func _enter_tree() -> void:
	for action: String in MAP:
		if InputMap.has_action(action):
			continue
		InputMap.add_action(action)
		for key: Key in MAP[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	InputMap.action_add_event("use", click)
	var right := InputEventMouseButton.new()
	right.button_index = MOUSE_BUTTON_RIGHT
	InputMap.action_add_event("light", right)
