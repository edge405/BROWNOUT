class_name WatchNights
extends RefCounted
## What each night brings. Beasts come out of nests, and every nest has only so many.

const NIGHTS: Array[Dictionary] = [
	{id = "una", weather = "ulan", dusk = 75.0, boss = "balo", boss_at = 600.0, calls = 2, drain = 0.085,
		gap = [62.0, 80.0], pool = ["aso", "tiyanak", "multo", "tikbalang"], most = 6,
		nests = [
			{id = "balete", stock = 11, wards = ["aso", "aso"], keeper = "kapre"},
			{id = "bahay", stock = 10, wards = ["tiyanak", "tiyanak", "tiyanak", "multo"]},
			{id = "sagingan", stock = 11, wards = ["tikbalang", "aso"]}]},
	{id = "dalawa", weather = "hamog", dusk = 70.0, boss = "barang", boss_at = 620.0, calls = 2, drain = 0.085,
		gap = [58.0, 76.0], pool = ["aso", "tiyanak", "multo", "tikbalang", "santelmo"], most = 6,
		nests = [
			{id = "silangan", stock = 11, wards = ["santelmo", "aso"]},
			{id = "timog", stock = 11, wards = ["tiyanak", "tiyanak", "santelmo"]},
			{id = "kanluran", stock = 12, wards = ["multo", "aso", "santelmo"]}],
		lurkers = [["santelmo", Vector2(12.0, -9.0)], ["tiyanak", Vector2(-19.0, 12.6)], ["tiyanak", Vector2(-20.4, 14.2)], ["aso", Vector2(-19.0, -8.0)], ["santelmo", Vector2(6.0, -22.0)], ["aso", Vector2(27.0, 9.6)]]},
	{id = "huli", weather = "bagyo", dusk = 70.0, boss = "bakunawa", boss_at = 620.0, calls = 2, drain = 0.085, moon = true, pots = true, last = true,
		gap = [56.0, 74.0], pool = ["aso", "tiyanak", "multo", "tikbalang", "santelmo", "sigbin"], most = 6,
		nests = [
			{id = "sulok", stock = 11, wards = ["sigbin", "tikbalang"]},
			{id = "plasa", stock = 11, wards = ["sigbin", "multo", "aso"]},
			{id = "sagingan", stock = 12, wards = ["sigbin", "sigbin", "aso"]}],
		lurkers = [["sigbin", Vector2(12.0, -9.0)], ["tiyanak", Vector2(-19.0, 12.6)], ["sigbin", Vector2(-12.0, -14.0)], ["aso", Vector2(-19.0, -8.0)], ["santelmo", Vector2(6.0, -20.0)], ["aso", Vector2(27.0, 9.6)]]},
]

## Pots and basins hung out along the street and the plaza, for the night something comes for the moon.
const POTS: Array[Vector2] = [Vector2(-4.3, -2.0), Vector2(6.4, -4.2), Vector2(-9.0, -7.0), Vector2(1.0, -8.2), Vector2(-6.0, -20.6), Vector2(4.6, -21.4)]

## The night without a morning: a broken nest comes back somewhere else, stronger, while the lamp burns down faster
## and faster. Standing still always loses, and so in the end does everyone; the question is how much you broke.
const ENDLESS := {id = "walang_umaga", endless = true, weather = "bagyo", dusk = 60.0, boss = "balo", bosses = ["balo", "barang", "bakunawa"], pots = true, boss_at = 1.0e9, calls = 2, drain = 0.085,
	gap = [56.0, 74.0], pool = ["aso", "tiyanak", "multo", "tikbalang", "santelmo", "sigbin"], most = 6,
	nests = [
		{id = "balete", stock = 8, wards = ["aso"]},
		{id = "bahay", stock = 8, wards = ["tiyanak", "tiyanak"]},
		{id = "sagingan", stock = 8, wards = ["tiyanak", "aso"]}]}
const REST := 32.0                   ## Seconds before a broken nest takes root elsewhere.
const EVERY := 4                     ## The widow comes after this many nests.
## Who guards a nest that has come back, from the first to the last kind.
const WARDS: Array[Array] = [["tiyanak", "tiyanak"], ["aso", "tiyanak"], ["aso", "santelmo"], ["multo", "tiyanak"], ["tikbalang"], ["sigbin", "multo"], ["tikbalang", "aso"], ["kapre"], ["tikbalang", "multo"], ["kapre", "aso"]]

## How a nest's stock is spent.
const PRICE := {"tiyanak": 1, "aso": 2, "santelmo": 2, "sigbin": 2, "multo": 3, "tikbalang": 4, "kapre": 6}

## `hurt` multiplies their blows, `wind` how long they show one coming, `tokens` how many strike at once, `feed` how fast
## they put out the lamp, `factor` the score.
const LEVELS := {
	"madali": {hurt = 0.65, wind = 1.18, tokens = 1, feed = 0.65, factor = 0.7},
	"tanod": {hurt = 1.0, wind = 1.0, tokens = 2, feed = 1.0, factor = 1.0},
	"bangungot": {hurt = 1.35, wind = 0.88, tokens = 3, feed = 1.0, factor = 1.5},
}
const LEVEL_ORDER := ["madali", "tanod", "bangungot"]

## Heaps worth searching: where, and what may lie there. Further from the store is better.
const PILES: Array[Dictionary] = [
	{at = Vector2(1.2, 7.4), has = {kahoy = 2, bakal = 1}}, {at = Vector2(-5.6, 3.4), has = {kahoy = 2, asin = 1}}, {at = Vector2(6.6, 3.6), has = {kahoy = 2, bakal = 1}},
	{at = Vector2(7.6, -3.6), has = {bakal = 2, gas = 1}}, {at = Vector2(-10.6, -7.6), has = {kahoy = 3}}, {at = Vector2(11.9, -12.4), has = {bakal = 2, kahoy = 1}},
	{at = Vector2(-6.2, -11.4), has = {asin = 2, gas = 1}}, {at = Vector2(-1.4, -14.6), has = {bakal = 2, asin = 1}},
	{at = Vector2(-16.0, 4.0), has = {kahoy = 2, gas = 1}}, {at = Vector2(16.2, 4.2), has = {bakal = 2, asin = 1}},
	{at = Vector2(-29.6, -6.0), has = {bakal = 3, gas = 1}}, {at = Vector2(29.6, -5.2), has = {gas = 2, bakal = 1}},
	{at = Vector2(18.0, -30.6), has = {asin = 4}}, {at = Vector2(5.4, -31.2), has = {kahoy = 3, gas = 1}},
	{at = Vector2(12.0, 16.4), has = {bakal = 3, asin = 2}}, {at = Vector2(20.8, 19.4), has = {gas = 2, bakal = 2}},
	{at = Vector2(-28.6, 20.2), has = {kahoy = 3, gas = 2}}, {at = Vector2(-26.8, -28.6), has = {bakal = 3, asin = 2}}, {at = Vector2(2.8, 18.6), has = {asin = 2, kahoy = 2}}, {at = Vector2(29.0, 21.4), has = {bakal = 3, gas = 1}},
]
const TABAKO := Vector2(-3.4, -12.7)              ## On the desk in the barangay hall.
const BELL := Vector2(20.4, -31.6)

## Things waiting out there before anyone sends them.
const LURKERS: Array[Array] = [["tiyanak", Vector2(-12.6, 16.0)], ["tiyanak", Vector2(-14.4, 17.6)], ["aso", Vector2(-19.0, -8.0)], ["aso", Vector2(27.0, 9.6)], ["tiyanak", Vector2(4.6, 17.2)], ["multo", Vector2(18.0, -26.0)]]
