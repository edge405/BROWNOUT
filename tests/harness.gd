extends SceneTree
## Loads a test node after autoloads exist: godot --script tests/harness.gd -- --run=flow_window
func _initialize() -> void:
	_go.call_deferred()
func _go() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--run="):
			root.add_child(load("res://tests/%s.gd" % a.trim_prefix("--run=")).new())
