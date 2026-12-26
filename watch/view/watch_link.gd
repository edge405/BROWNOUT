class_name WatchLink
extends RefCounted
## Stands between a night on screen and a battle shared with others. Subclasses host one or follow one.

var failed := ""

func step(_eye: WatchEye) -> void:
	pass

func close() -> void:
	pass
