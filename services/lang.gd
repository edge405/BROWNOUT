extends Node
## Autoload "Lang". Every sentence a player can read lives in lang/<code>.json, one file per language, under the same keys.
## Text falls back to English when a language has no line yet. Changing the language takes effect at once.

const ORDER := ["en", "fil", "hil"]
const NAMES := {"en": "English", "fil": "Filipino (Tagalog)", "hil": "Hiligaynon"}

var _tables := {}
var _pairs := {}       ## English to Filipino, for the earlier editions, whose words live beside their code.
var _thirds := {}      ## The few of those that have a Hiligaynon line too.

func _enter_tree() -> void:
	for row: Array in JSON.parse_string(FileAccess.get_file_as_string("res://lang/earlier.json")):
		_pairs[row[0]] = row[1]
		if row.size() > 2:
			_thirds[row[0]] = row[2]
	for code: String in ORDER:
		var table := read(code)
		_tables[code] = table
		var t := Translation.new()
		t.locale = code
		for key: String in read("en"):
			t.add_message(key, table.get(key, _tables.en.get(key, key)))
		# Either half of a pair finds the half that suits the language, so a label may be given whichever is at hand.
		for en: String in _pairs:
			var line: String = en if code == "en" else (_thirds.get(en, _pairs[en]) if code == "hil" else _pairs[en])
			t.add_message(en, line)
			t.add_message(_pairs[en], line)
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

func english() -> bool:
	return now() == "en"

## A line of the earlier editions, or a pattern to be filled in, in the chosen language. Labels and buttons do this themselves.
func t(text: String) -> String:
	return String(TranslationServer.translate(text)) if text != "" else ""

## The name of a night. Endless ones are counted: "Oras 4".
func title(name: String) -> String:
	return t("Oras %d") % int(name) if name.begins_with("Oras ") else t(name)

## One line out of two. The table's Filipino wins over the one given, which was often shorter because English stood under it.
func pair(fil: String, en: String) -> String:
	if english():
		return en if en != "" else t(fil)
	return _pairs[en] if _pairs.has(en) else (fil if fil != "" else en)

## A tool or something from the shelves, by the name used in the chosen language.
func goods(id: String) -> String:
	return Gear.describe(id, english())
