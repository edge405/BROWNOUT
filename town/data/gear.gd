class_name Gear
extends RefCounted
## Tools for outside, and everything the town store screen sells between nights.

## Tools hung by the back door. `uses` is durability per piece.
const TOOLS := {
	"piyus": {name = "piyus", en = "fuse", uses = 1, cost = 25, tip = "Fits the transformer at the west end of the lane."},
	"tabla": {name = "tabla", en = "plank", uses = 1, cost = 15, tip = "R near a door or the window: bars it for three blows."},
	"tabako": {name = "tabako", en = "tobacco", uses = 1, cost = 20, tip = "An offering. Leave it under the tree that glows."},
	"pagi": {name = "buntot pagi", en = "stingray whip", uses = 3, cost = 85, tip = "R to strike. Drives off anything with flesh. Three blows, then it frays."},
}
const PEGS: Array[String] = ["piyus", "tabla", "tabako", "pagi"]

## Permanent improvements, kept for the whole run.
const UPGRADES := {
	"cctv": {name = "CCTV", en = "Four cameras and a monitor. Needs power. Some things cannot hide from a lens.", cost = 140},
	"trangka": {name = "Bakal na trangka", en = "Doors and shutter take two more blows.", cost = 90},
	"lente": {name = "Pilak na lente", en = "Flashlight drains 35% slower.", cost = 80},
	"muffler": {name = "Tambutso", en = "The generator can be heard only half as far.", cost = 85},
	"bayong": {name = "Bayong", en = "Carry one more thing.", cost = 95},
	"tsinelas": {name = "Bagong tsinelas", en = "Your walk is as quiet as a crouch.", cost = 70},
	"bangko": {name = "Bangkito sa labas", en = "Customers wait 25% longer.", cost = 75},
	"poste": {name = "Dagdag na kable", en = "A repaired transformer lasts 50% longer.", cost = 90},
}

static func usable(id: String) -> bool:
	return TOOLS.has(id) and id != "piyus" and id != "tabako" or id in ["asin", "baterya", "kandila"]

static func describe(id: String, english := false) -> String:
	var d: Dictionary = TOOLS.get(id, Items.ALL.get(id, {}))
	return d.get("en" if english else "name", id)
