class_name Items
extends RefCounted
## Everything the store sells. `use` marks goods the player can spend on themselves.

const ALL := {
	"kape": {name = "kape", en = "coffee", price = 12, shape = "box", stock = 5},
	"gatas": {name = "gatas", en = "evaporated milk", price = 32, shape = "can", stock = 5},
	"asin": {name = "asin", en = "salt", price = 10, shape = "bag", stock = 4, use = "salt"},
	"suka": {name = "suka", en = "vinegar", price = 18, shape = "bottle", stock = 5},
	"toyo": {name = "toyo", en = "soy sauce", price = 20, shape = "bottle", stock = 5},
	"sardinas": {name = "sardinas", en = "sardines", price = 27, shape = "can", stock = 5},
	"pancit": {name = "pancit", en = "pancit canton", price = 16, shape = "bag", stock = 5},
	"kandila": {name = "kandila", en = "candles", price = 25, shape = "box", stock = 5},
	"posporo": {name = "posporo", en = "matches", price = 8, shape = "small", stock = 5},
	"sabon": {name = "sabon", en = "soap", price = 15, shape = "small", stock = 5},
	"baterya": {name = "baterya", en = "batteries", price = 35, shape = "small", stock = 4, use = "battery"},
	"noodles": {name = "mami", en = "chicken noodles", price = 14, shape = "bag", stock = 5},
}

static func names(ids: Array, english := false) -> String:
	var out: Array[String] = []
	for id: String in ids:
		out.append(ALL[id].en if english else ALL[id].name)
	return (" and " if english else " at ").join(out)

static func price(ids: Array) -> int:
	var sum := 0
	for id: String in ids:
		sum += ALL[id].price
	return sum

## Capitalises the word after each full stop, since product names are stored in lower case.
static func sentence(text: String) -> String:
	var parts := text.split(". ")
	for i in parts.size():
		if parts[i] != "":
			parts[i] = parts[i][0].to_upper() + parts[i].substr(1)
	return ". ".join(parts)
