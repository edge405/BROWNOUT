class_name Armory
extends RefCounted
## Everything the player can hold, build, brew or learn. Plain data; the rules live in Fighter and Battle.
## Times are seconds, lengths metres, `arc` is half the swing in degrees.

const MELEE := {
	"itak": {
		light = [
			{wind = 0.13, live = 0.09, rest = 0.21, dmg = 15.0, poise = 11.0, reach = 2.15, arc = 52.0, cost = 9.0, step = 2.2, side = 1},
			{wind = 0.12, live = 0.09, rest = 0.21, dmg = 15.0, poise = 11.0, reach = 2.15, arc = 52.0, cost = 9.0, step = 2.2, side = -1},
			{wind = 0.19, live = 0.10, rest = 0.32, dmg = 25.0, poise = 24.0, reach = 2.25, arc = 34.0, cost = 13.0, step = 3.2, side = 0}],
		heavy = {wind = 0.38, live = 0.11, rest = 0.40, dmg = 42.0, poise = 48.0, reach = 2.35, arc = 38.0, cost = 24.0, step = 4.4, side = 0},
		type = "talim", guard = 1.0},
	"sibat": {
		light = [
			{wind = 0.18, live = 0.09, rest = 0.27, dmg = 19.0, poise = 12.0, reach = 3.25, arc = 15.0, cost = 10.0, step = 1.6, side = 0},
			{wind = 0.16, live = 0.09, rest = 0.32, dmg = 21.0, poise = 14.0, reach = 3.35, arc = 15.0, cost = 11.0, step = 2.0, side = 1}],
		heavy = {wind = 0.42, live = 0.14, rest = 0.42, dmg = 50.0, poise = 42.0, reach = 3.6, arc = 16.0, cost = 26.0, step = 7.0, side = 0},
		type = "tusok", guard = 1.15},
	"buntot": {
		light = [
			{wind = 0.17, live = 0.12, rest = 0.24, dmg = 10.0, poise = 24.0, reach = 3.0, arc = 74.0, cost = 9.0, step = 0.6, side = 1},
			{wind = 0.15, live = 0.12, rest = 0.27, dmg = 11.0, poise = 26.0, reach = 3.0, arc = 74.0, cost = 9.0, step = 0.6, side = -1}],
		heavy = {wind = 0.44, live = 0.16, rest = 0.42, dmg = 26.0, poise = 60.0, reach = 3.2, arc = 180.0, cost = 25.0, step = 0.0, side = 1},
		type = "latigo", guard = 1.5},
}
const RANGED := {
	"tirador": {draw = 0.52, dmg = [7.0, 21.0], poise = [3.0, 14.0], speed = [16.0, 34.0], type = "bato", cost = 5.0},
	"sumpak": {draw = 0.10, reload = 1.75, dmg = 9.5, pellets = 8, spread = 5.5, range = 13.0, poise = 9.0, type = "bala", scrap = 1},
}
const RAISE := 0.22              ## Seconds to bring the other weapon up.

## What everything out there is made of. Four things, spent directly; nothing is crafted in between.
const STUFF := ["kahoy", "bakal", "asin", "gas"]
const MAX_STUFF := 24
const MAX_FLASKS := 3

const BUILDS := {
	"harang": {cost = {kahoy = 3}, hp = 150.0, size = Vector2(2.1, 0.5), solid = true},
	"suyak": {cost = {kahoy = 2, bakal = 1}, uses = 6, size = Vector2(1.7, 1.3), dmg = 28.0, slow = 1.1},
	"guhit": {cost = {asin = 2}, uses = 4, size = Vector2(2.4, 0.35), dmg = 18.0},
	"sulo": {cost = {kahoy = 1, gas = 1}, life = 150.0, size = Vector2(0.4, 0.4), radius = 5.5},
}
const BUILD_ORDER := ["harang", "suyak", "guhit", "sulo"]

## The workbench. `need` hides a line until its weapon is owned.
const BENCH := {
	"talas1": {cost = {bakal = 3, kahoy = 1}, need = ""},
	"talas2": {cost = {bakal = 6, kahoy = 2}, need = "talas1"},
	"sibat": {cost = {kahoy = 4, bakal = 2}, need = ""},
	"buntot": {cost = {kahoy = 1, asin = 4}, need = ""},
	"sumpak": {cost = {bakal = 6, kahoy = 3}, need = ""},
	"basbas": {cost = {asin = 5, gas = 1}, need = ""},
}
const BENCH_ORDER := ["talas1", "talas2", "sibat", "buntot", "sumpak", "basbas"]

## Charms. One of three is chosen for every nest broken. `school` groups them into ways to play.
const CHARMS := {
	"ganti": {school = "mandirigma"},        # a parry heals, and the next heavy blow is instant
	"init": {school = "mandirigma"},         # hurt means strong
	"tibay": {school = "mandirigma"},        # guarding costs less and shoves back
	"lawin": {school = "mangangaso"},        # quick draw, harder head shots
	"gaan": {school = "mangangaso"},         # cheap dodges, longer grace
	"bitag": {school = "mangangaso"},        # traps last longer and bite harder
	"kulo": {school = "albularyo"},          # salt reaches further and burns
	"santelmo": {school = "albularyo"},      # fire lasts and spreads wider
	"ningas": {school = "albularyo"},        # things in your light are hurt more, and the lamp mends
}
const SCHOOLS := ["mandirigma", "mangangaso", "albularyo"]

## Who keeps watch: chosen before the night, once the first one has been won. Each is better at one thing and pays for it.
## `cups` flasks, `hp` health, `heal` what a flask gives, `blade`, `sling` and `heavy` multiply damage or, for heavy, its cost.
const CALLINGS := {
	"mandirigma": {owned = ["sibat"], stuff = {}, cups = 3, hp = 100.0, heal = 1.0, blade = 1.0, sling = 0.85, heavy = 0.65},
	"mangangaso": {owned = [], stuff = {bakal = 2, kahoy = 3}, cups = 3, hp = 80.0, heal = 1.0, blade = 1.0, sling = 1.4, heavy = 1.0},
	"albularyo": {owned = [], stuff = {asin = 3, gas = 1}, cups = 3, hp = 100.0, heal = 1.25, blade = 0.8, sling = 1.0, heavy = 1.0},
}

const SALT := {reach = 3.6, arc = 38.0, dmg = 12.0, poise = 26.0, wind = 0.16, rest = 0.30}
const FIRE := {speed = 12.5, radius = 2.2, dmg = 24.0, burn = 11.0, life = 5.0, wind = 0.24, rest = 0.32}
const FLASK := {time = 1.05, heal = 45.0}

static func afford(have: Dictionary, cost: Dictionary) -> bool:
	for k: String in cost:
		if int(have.get(k, 0)) < int(cost[k]):
			return false
	return true

static func pay(have: Dictionary, cost: Dictionary) -> void:
	for k: String in cost:
		have[k] = int(have[k]) - int(cost[k])
