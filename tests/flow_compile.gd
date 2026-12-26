extends "res://tests/bot.gd"
## Every script and shader in the project loads, including those no other test happens to reach.
func scan(dir: String) -> void:
	for d in DirAccess.get_directories_at(dir):
		if d not in ["build", ".godot", "art", "release", "docs"]: scan(dir.path_join(d))
	for f in DirAccess.get_files_at(dir):
		if f.get_extension() in ["gd", "gdshader", "tscn"] and not f.begins_with("run"):
			var r: Resource = load(dir.path_join(f)); ok(r != null and (not r is GDScript or (r as GDScript).can_instantiate() or (r as GDScript).is_abstract()), dir.path_join(f))
func run() -> void:
	scan("res://")
