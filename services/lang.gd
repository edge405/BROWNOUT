extends Node
## Autoload "Lang". Every sentence a player can read lives in lang/<code>.json, one file per language, under the same keys.
## Text falls back to English when a language has no line yet. Changing the language takes effect at once.

const ORDER := ["en", "fil", "hil"]
const NAMES := {"en": "English", "fil": "Filipino (Tagalog)", "hil": "Hiligaynon"}

var _tables := {}

func _enter_tree() -> void:
	for code: String in ORDER:
		var table := read(code)
		_tables[code] = table
		var t := Translation.new()
		t.locale = code
		for key: String in read("en"):
			t.add_message(key, table.get(key, _tables.en.get(key, key)))
		TranslationServer.add_translation(t)

static func read(code: String) -> Dictionary:
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string("res://lang/%s.json" % code))
	return parsed if parsed is Dictionary else {}

func use(code: String) -> void:
	if TranslationServer.get_locale() != code:
		TranslationServer.set_locale(code)

func now() -> String:
	return TranslationServer.get_locale()

## True when this language has its own line for `key`.
func has(key: String, code := "") -> bool:
	return (_tables[code if code != "" else "en"] as Dictionary).has(key)

func say(key: String, with := {}) -> String:
	var s := String(TranslationServer.translate(key))
	return s.format(with) if not with.is_empty() else s
