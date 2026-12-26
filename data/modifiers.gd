class_name Modifiers
extends RefCounted
## Optional handicaps, and one kindness. Entries marked `town` apply only in the barangay. Factors multiply into the final score.

const ALL := {
	"may_gabay": {name = "May Gabay", en = "Guided. Every other catch only warns, and buyers wait longer.", factor = 0.6, town = true},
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
