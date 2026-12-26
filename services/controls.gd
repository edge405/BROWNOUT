extends Node
## Autoload "Controls". Every input action, its default keys, and whatever the player has changed them to.

const MAP := {
	"forward": [KEY_W, KEY_UP], "back": [KEY_S, KEY_DOWN], "left": [KEY_A, KEY_LEFT], "right": [KEY_D, KEY_RIGHT],
	"run": [KEY_SHIFT], "crouch": [KEY_C, KEY_CTRL], "use": [KEY_E], "refuse": [KEY_Q], "light": [KEY_F],
	"spend": [KEY_R], "notes": [KEY_TAB], "pause": [KEY_ESCAPE], "calm": [KEY_X], "drop": [KEY_G],
	"slot1": [KEY_1], "slot2": [KEY_2], "slot3": [KEY_3], "slot4": [KEY_4], "slot5": [KEY_5], "slot_next": [], "slot_prev": [],
	# The watch.
	"hit": [], "guard": [], "dodge": [KEY_SPACE], "act": [KEY_E], "torch": [KEY_F], "salt": [KEY_Q], "fire": [KEY_G], "heal": [KEY_R], "build": [KEY_B],
}
const BUTTONS := {
	"slot_next": MOUSE_BUTTON_WHEEL_DOWN, "slot_prev": MOUSE_BUTTON_WHEEL_UP, "use": MOUSE_BUTTON_LEFT, "light": MOUSE_BUTTON_RIGHT,
	"hit": MOUSE_BUTTON_LEFT, "guard": MOUSE_BUTTON_RIGHT,
}
## Offered in Settings, in this order.
const REBIND := ["forward", "back", "left", "right", "run", "dodge", "hit", "guard", "act", "torch", "salt", "fire", "heal", "build", "slot1", "slot2"]

func _enter_tree() -> void:
	for action: String in MAP:
		if not InputMap.has_action(action):
			InputMap.add_action(action)
	apply()

func apply() -> void:
	for action: String in MAP:
		InputMap.action_erase_events(action)
		if Settings.keys.has(action):
			var chosen := parse(Settings.keys[action])
			if chosen:
				InputMap.action_add_event(action, chosen)
				continue
		for key: Key in MAP[action]:
			var e := InputEventKey.new()
			e.physical_keycode = key
			InputMap.action_add_event(action, e)
		if BUTTONS.has(action):
			var click := InputEventMouseButton.new()
			click.button_index = BUTTONS[action]
			InputMap.action_add_event(action, click)

static func parse(text: String) -> InputEvent:
	if text.begins_with("mouse:"):
		var b := InputEventMouseButton.new()
		b.button_index = clampi(int(text.trim_prefix("mouse:")), 1, 9) as MouseButton
		return b
	if text.begins_with("key:") and int(text.trim_prefix("key:")) > 0:
		var k := InputEventKey.new()
		k.physical_keycode = int(text.trim_prefix("key:")) as Key
		return k
	return null

static func write(e: InputEvent) -> String:
	if e is InputEventMouseButton:
		return "mouse:%d" % e.button_index
	if e is InputEventKey:
		return "key:%d" % (e.physical_keycode if e.physical_keycode else e.keycode)
	return ""

## Gives `action` a new key. Whatever held that key before takes this action's old one, so nothing is left without.
func bind(action: String, e: InputEvent) -> void:
	var text := write(e)
	if text == "" or text == "key:%d" % KEY_ESCAPE:
		return
	var old := write(InputMap.action_get_events(action)[0]) if not InputMap.action_get_events(action).is_empty() else ""
	for other: String in REBIND:
		if other != action:
			for x in InputMap.action_get_events(other):
				if write(x) == text:
					Settings.keys[other] = old
					break
	Settings.keys[action] = text
	Settings.touch()
	apply()

func restore() -> void:
	Settings.keys = {}
	Settings.touch()
	apply()

## What to print on a key cap for this action.
func cap(action: String) -> String:
	for e in InputMap.action_get_events(action):
		if e is InputEventMouseButton:
			return {1: "LMB", 2: "RMB", 3: "MMB", 4: "Wheel", 5: "Wheel"}.get(e.button_index, "M%d" % e.button_index)
		if e is InputEventKey:
			var code: Key = e.physical_keycode
			if DisplayServer.get_name() != "headless":
				var here := DisplayServer.keyboard_get_label_from_physical(code)
				if here:
					code = here
			return OS.get_keycode_string(code)
	return "?"
