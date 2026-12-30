class_name Bestiary
extends RefCounted
## Numbers for everything that hunts. `weak` multiplies damage by its type. `red` attacks cannot be blocked, only avoided.
## Every attack has a wind-up long enough to answer; tests hold that line (see tests/unit_watch.gd).

const ALL := {
	"tiyanak": {
		hp = 30.0, poise = 10.0, speed = 4.6, radius = 0.26, high = 0.75, sense = 9.0, token = 1, worth = 40,
		weak = {bato = 1.5, liwanag = 1.0}, shy = true,
		attacks = {
			"talon": {wind = 0.62, live = 0.38, rest = 0.85, from = 4.2, reach = 0.95, arc = 60.0, dmg = 11.0, dash = 8.5, red = false},
		}},
	"aso": {
		hp = 64.0, poise = 24.0, speed = 5.4, radius = 0.36, high = 1.0, sense = 13.0, token = 1, worth = 80,
		weak = {latigo = 2.0, asin = 2.2, apoy = 1.2},
		attacks = {
			"kagat": {wind = 0.50, live = 0.16, rest = 0.55, from = 1.7, reach = 1.75, arc = 48.0, dmg = 13.0, dash = 3.0, red = false},
			"lundag": {wind = 0.66, live = 0.42, rest = 0.80, from = 5.0, reach = 1.15, arc = 60.0, dmg = 18.0, dash = 10.5, red = false},
			"sunggab": {wind = 0.82, live = 0.34, rest = 1.00, from = 3.4, reach = 1.25, arc = 50.0, dmg = 22.0, dash = 8.0, red = true},
		}},
	"tikbalang": {
		hp = 150.0, poise = 62.0, speed = 4.2, radius = 0.45, high = 2.3, sense = 17.0, token = 2, worth = 220,
		weak = {tusok = 1.6, asin = 0.7, bato = 0.8},
		attacks = {
			"sipa": {wind = 0.62, live = 0.16, rest = 0.70, from = 2.2, reach = 2.35, arc = 46.0, dmg = 20.0, dash = 1.5, red = false},
			"arangkada": {wind = 1.05, live = 1.50, rest = 1.05, from = 13.0, reach = 1.35, arc = 75.0, dmg = 32.0, dash = 12.0, red = true, line = true},
		}},
	"multo": {
		hp = 72.0, poise = 30.0, speed = 2.7, radius = 0.32, high = 1.7, sense = 15.0, token = 1, worth = 140,
		weak = {asin = 2.2, talim = 0.8, bala = 0.6}, ghost = true,
		attacks = {
			"haplos": {wind = 0.78, live = 0.20, rest = 0.90, from = 2.0, reach = 2.15, arc = 50.0, dmg = 15.0, dash = 1.0, red = false},
			"hiyaw": {wind = 1.00, live = 0.24, rest = 1.10, from = 5.5, reach = 5.5, arc = 24.0, dmg = 14.0, dash = 0.0, red = true},
		}},
	"kapre": {
		hp = 330.0, poise = 110.0, speed = 2.6, radius = 0.55, high = 2.9, sense = 12.0, token = 2, worth = 420,
		weak = {apoy = 1.6, tusok = 1.1, bato = 0.6, bala = 0.9},
		attacks = {
			"hampas": {wind = 0.88, live = 0.16, rest = 0.95, from = 2.9, reach = 3.1, arc = 62.0, dmg = 27.0, dash = 0.8, red = false},
			"bagsak": {wind = 1.12, live = 0.14, rest = 1.35, from = 3.4, reach = 3.5, arc = 180.0, dmg = 34.0, dash = 0.0, red = true},
			"bato": {wind = 1.00, live = 0.10, rest = 1.00, from = 16.0, reach = 0.0, arc = 0.0, dmg = 22.0, dash = 0.0, red = false, throws = "bato"},
		}},
	"balo": {
		hp = 1750.0, poise = 150.0, speed = 3.7, radius = 0.42, high = 1.9, sense = 60.0, token = 2, worth = 1500, boss = true,
		weak = {asin = 1.35, latigo = 1.3, tusok = 1.1, bala = 0.85},
		attacks = {
			"kalmot": {wind = 0.52, live = 0.14, rest = 0.18, from = 2.3, reach = 2.45, arc = 50.0, dmg = 16.0, dash = 3.2, red = false, chain = "kalmot2"},
			"kalmot2": {wind = 0.34, live = 0.14, rest = 0.75, from = 2.6, reach = 2.55, arc = 50.0, dmg = 18.0, dash = 3.4, red = false},
			"yakap": {wind = 0.95, live = 0.34, rest = 1.15, from = 5.0, reach = 1.45, arc = 46.0, dmg = 30.0, dash = 10.0, red = true},
			"pagaspas": {wind = 0.70, live = 0.20, rest = 0.70, from = 3.2, reach = 3.5, arc = 80.0, dmg = 12.0, dash = 0.0, red = false, shove = 7.0},
			"sisid": {wind = 0.95, live = 0.95, rest = 1.10, from = 14.0, reach = 1.45, arc = 90.0, dmg = 26.0, dash = 14.0, red = false},
			"tili": {wind = 1.15, live = 0.30, rest = 1.00, from = 9.0, reach = 9.0, arc = 17.0, dmg = 20.0, dash = 0.0, red = true},
			"dila": {wind = 0.72, live = 0.16, rest = 0.80, from = 4.6, reach = 4.9, arc = 13.0, dmg = 20.0, dash = 0.0, red = false},
			"huli": {wind = 0.60, live = 0.14, rest = 0.95, from = 2.8, reach = 2.7, arc = 60.0, dmg = 24.0, dash = 4.0, red = false},
		}},
	"santelmo": {
		hp = 46.0, poise = 16.0, speed = 4.2, radius = 0.28, high = 0.65, sense = 18.0, token = 1, worth = 110,
		weak = {bato = 1.8, asin = 1.6, latigo = 1.3, apoy = 0.0, bala = 1.2, tusok = 0.9},
		attacks = {
			"bola": {wind = 0.92, live = 0.10, rest = 1.00, from = 15.0, reach = 0.0, arc = 0.0, dmg = 15.0, dash = 0.0, red = false, throws = "apoy"},
			"sabog": {wind = 1.10, live = 0.16, rest = 1.50, from = 2.3, reach = 2.7, arc = 180.0, dmg = 22.0, dash = 0.0, red = true},
		}},
	"barang": {
		hp = 1450.0, poise = 130.0, speed = 3.3, radius = 0.40, high = 1.85, sense = 60.0, token = 2, worth = 1500, boss = true,
		weak = {apoy = 1.4, asin = 1.2, bato = 1.1, bala = 0.9},
		attacks = {
			"tungkod": {wind = 0.60, live = 0.16, rest = 0.70, from = 2.5, reach = 2.7, arc = 62.0, dmg = 20.0, dash = 1.6, red = false, shove = 5.0, chain = "balik"},
			"balik": {wind = 0.36, live = 0.14, rest = 0.95, from = 0.0, reach = 2.8, arc = 70.0, dmg = 18.0, dash = 1.4, red = false, shove = 5.0},
			"kulisap": {wind = 0.78, live = 0.10, rest = 0.80, from = 15.0, reach = 0.0, arc = 0.0, dmg = 10.0, dash = 0.0, red = false, throws = "kulisap"},
			"hukay": {wind = 0.70, live = 0.10, rest = 0.90, from = 16.0, reach = 0.0, arc = 0.0, dmg = 25.0, dash = 0.0, red = true, throws = "hukay"},
			"sakmal": {wind = 0.68, live = 0.40, rest = 0.85, from = 6.0, reach = 1.35, arc = 55.0, dmg = 20.0, dash = 11.0, red = false},
		}},
	"larawan": {
		hp = 40.0, poise = 99.0, speed = 3.0, radius = 0.36, high = 1.85, sense = 40.0, token = 1, worth = 0,
		weak = {},
		attacks = {
			"kulisap": {wind = 0.95, live = 0.10, rest = 1.00, from = 15.0, reach = 0.0, arc = 0.0, dmg = 6.0, dash = 0.0, red = false, throws = "kulisap"},
		}},
	"manika": {
		hp = 95.0, poise = 999.0, speed = 0.0, radius = 0.30, high = 1.6, sense = 0.0, token = 0, worth = 120, still = true,
		weak = {apoy = 2.2, asin = 0.6, bato = 0.7},
		attacks = {}},
	"bakunawa": {
		hp = 3100.0, poise = 150.0, speed = 4.4, radius = 0.55, high = 1.7, sense = 60.0, token = 2, worth = 1500, boss = true,
		weak = {asin = 1.3, tusok = 1.15, bato = 1.1, apoy = 0.7, bala = 0.9},
		attacks = {
			"sisid": {wind = 0.95, live = 0.95, rest = 1.20, from = 14.0, reach = 1.50, arc = 90.0, dmg = 30.0, dash = 14.0, red = false},
			"buga": {wind = 0.90, live = 0.10, rest = 0.90, from = 16.0, reach = 0.0, arc = 0.0, dmg = 14.0, dash = 0.0, red = false, throws = "tubig", shove = 5.0},
			"tuka": {wind = 0.58, live = 0.16, rest = 0.30, from = 3.0, reach = 2.9, arc = 46.0, dmg = 21.0, dash = 4.0, red = false, chain = "tuka2"},
			"tuka2": {wind = 0.36, live = 0.16, rest = 0.95, from = 0.0, reach = 2.9, arc = 46.0, dmg = 25.0, dash = 4.5, red = false},
			"hambalos": {wind = 1.00, live = 0.22, rest = 1.10, from = 3.4, reach = 4.0, arc = 180.0, dmg = 32.0, dash = 0.0, red = true, shove = 8.0},
			"daluhong": {wind = 1.00, live = 1.20, rest = 1.05, from = 12.0, reach = 1.40, arc = 75.0, dmg = 36.0, dash = 11.5, red = true, line = true},
			"hukay": {wind = 0.80, live = 0.10, rest = 0.90, from = 16.0, reach = 0.0, arc = 0.0, dmg = 28.0, dash = 0.0, red = true, throws = "hukay"},
		}},
	"lunok": {
		hp = 1.0, poise = 999.0, speed = 0.0, radius = 0.50, high = 0.9, sense = 0.0, token = 0, worth = 0, still = true,
		weak = {},
		attacks = {}},
	"sigbin": {
		hp = 70.0, poise = 26.0, speed = 5.0, radius = 0.36, high = 1.0, sense = 16.0, token = 1, worth = 130,
		weak = {tusok = 1.5, asin = 1.4, apoy = 1.2, bato = 1.2},
		attacks = {
			"dakma": {wind = 0.62, live = 0.34, rest = 1.05, from = 4.4, reach = 1.20, arc = 60.0, dmg = 14.0, dash = 9.5, red = false, sap = 34.0},
			"hagupit": {wind = 0.54, live = 0.16, rest = 0.80, from = 2.2, reach = 2.50, arc = 70.0, dmg = 13.0, dash = 0.0, red = false},
		}},
	"kalahati": {
		hp = 170.0, poise = 999.0, speed = 0.0, radius = 0.32, high = 1.0, sense = 0.0, token = 0, worth = 300, still = true,
		weak = {asin = 4.0, apoy = 1.6, talim = 0.6, tusok = 0.6, latigo = 0.7, bato = 0.25, bala = 0.4},
		attacks = {}},
}

static func attack(kind: String, name: String) -> Dictionary:
	return ALL[kind].attacks[name]
