class_name TownLooks
extends RefCounted
## Things to dress the store with. Earned, never sold, and none of them changes the odds.

const PAINT := {
	"luma": {name = "Lumang berde", en = "The green Lola chose", wall = "64877b", metal = "86a09a", needs = ""},
	"asul": {name = "Asul ng dagat", en = "Sea blue", wall = "4d7391", metal = "6f93ad", needs = "baryo_1"},
	"pula": {name = "Pulang ladrilyo", en = "Brick red", wall = "8f4f42", metal = "a3695a", needs = "nagtapon"},
	"dilaw": {name = "Dilaw na mangga", en = "Mango yellow", wall = "b08c3e", metal = "b99b57", needs = "tagahatid"},
	"itim": {name = "Uling", en = "Charcoal", wall = "3f4448", metal = "565d62", needs = "bangungot"},
}
const CHARM := {
	"wala": {name = "Wala", en = "Nothing", needs = ""},
	"rosaryo": {name = "Rosaryo", en = "A rosary", needs = "kaharap"},
	"parol": {name = "Parol", en = "A star lantern", needs = "baryo_6"},
	"kampanilya": {name = "Kapis", en = "Capiz shell chimes", needs = "imbestigador"},
	"sungay": {name = "Buntot ng kabayo", en = "A lock of the horse's mane", needs = "hindi_tumakbo"},
}
const COATS := {
	"0": {name = "Dilaw", en = "Yellow raincoat", needs = ""}, "1": {name = "Asul", en = "Blue raincoat", needs = ""},
	"2": {name = "Pula", en = "Red raincoat", needs = ""}, "3": {name = "Berde", en = "Green raincoat", needs = ""},
	"4": {name = "Lila", en = "Purple raincoat", needs = "ligtas"}, "5": {name = "Garing", en = "Ivory raincoat", needs = "kaharap"},
	"6": {name = "Kahel", en = "Orange raincoat", needs = "tagahatid"}, "7": {name = "Gabi", en = "Midnight raincoat", needs = "liwayway"},
}
const SLOTS := {paint = PAINT, charm = CHARM, coat = COATS}
const DEFAULTS := {paint = "luma", charm = "wala", coat = "0"}

static func owned(slot: String, id: String, achievements: Array) -> bool:
	return SLOTS[slot].has(id) and (SLOTS[slot][id].needs == "" or SLOTS[slot][id].needs in achievements)

## What is really worn: anything unknown or not earned falls back to the first choice.
static func clean(chosen: Dictionary, achievements: Array) -> Dictionary:
	var out := {}
	for slot: String in SLOTS:
		var id := str(chosen.get(slot, DEFAULTS[slot]))
		out[slot] = id if owned(slot, id, achievements) else DEFAULTS[slot]
	return out
