class_name Modifiers
extends RefCounted
## Optional handicaps. Factors multiply into the final score.

const ALL := {
	"isang_kandila": {name = "Isang Kandila", en = "One candle. No second chances.", factor = 1.5},
	"walang_kuryente": {name = "Walang Generator", en = "The generator is dead for good.", factor = 1.3},
	"nagmamadali": {name = "Nagmamadali", en = "Everyone waits 25% less.", factor = 1.25},
	"tahimik": {name = "Tahimik", en = "No patience bar, no hints, no translations.", factor = 1.2},
}

static func factor(ids: Array) -> float:
	var f := 1.0
	for id: String in ids:
		f *= ALL[id].factor
	return f
