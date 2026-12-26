class_name Boons
extends RefCounted
## "Pamana ni Lola": one purchase between nights. Effects are read by key where they apply.

const ALL := {
	"pilak": {name = "Pilak na lente", en = "Flashlight drains 35% slower.", cost = 70},
	"kampana": {name = "Kampanilya", en = "A bell rings when something changes at the window.", cost = 90},
	"suki": {name = "Bangkito sa labas", en = "Customers wait 25% longer.", cost = 80},
	"kandado": {name = "Bagong kandado", en = "The shutter clears the window twice as fast.", cost = 60},
	"bigkis": {name = "Binasbasang asin", en = "Each salt line stops the Tiktik twice.", cost = 75},
	"langis": {name = "Langis ng makina", en = "The generator burns 30% less and runs quieter.", cost = 80},
	"anting": {name = "Anting-anting", en = "Absorbs the next harm. Breaks after one use.", cost = 110},
	"tsinelas": {name = "Bagong tsinelas", en = "Move 18% faster, and quietly.", cost = 65},
	"dasal": {name = "Dasal", en = "Relight one candle.", cost = 120, instant = true},
}

static func offer(seed_value: int, owned: Array, candles: int, most := RunState.MAX_CANDLES) -> Array[String]:
	var pool: Array[String] = []
	for id: String in ALL:
		if not id in owned and (id != "dasal" or candles < most) and (id != "anting" or most > 1):
			pool.append(id)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "boons"])
	var out: Array[String] = []
	while out.size() < 3 and not pool.is_empty():
		out.append(pool.pop_at(rng.randi_range(0, pool.size() - 1)))
	return out
