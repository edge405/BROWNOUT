extends SceneTree
## Writes the engine's own licence and third-party notices: --script release/licenses.gd -- <file>
func _initialize() -> void:
	var out := "BROWNOUT uses Godot Engine %s, https://godotengine.org\n\n%s\n\nTHIRD-PARTY COMPONENTS IN GODOT\n" % [Engine.get_version_info().string, Engine.get_license_text()]
	for c: Dictionary in Engine.get_copyright_info():
		out += "\n" + c.name + "\n"
		for p: Dictionary in c.parts:
			for line: String in p.copyright: out += "  (c) " + line + "\n"
			out += "  License: " + p.license + "\n"
	var texts := Engine.get_license_info()
	for id: String in texts: out += "\n===== " + id + " =====\n" + texts[id] + "\n"
	var f := FileAccess.open(OS.get_cmdline_user_args()[0], FileAccess.WRITE); f.store_string(out); f.close(); quit()
