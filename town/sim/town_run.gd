class_name TownRun
extends RefCounted
## What a barangay run remembers between nights: money, stock, people, evidence, and what the dark has learned.

const VERSION := 1
const MAX_CANDLES := 3
const COOP_NIGHTS := 3
const MAX_LOST := 5
const DEBT_LIMIT := 250

var mode := "town"           ## town, nightmare, seeded, coop, versus
var run_seed := 1
var mods: Array = []
var custom := {}             ## Nightmare settings.
var night := 0
var candles := MAX_CANDLES
var pesos := 60
var debt := 0
var stock := {}
var gear := {"piyus": 1, "tabla": 2, "tabako": 1, "pagi": 0}
var upgrades: Array = []
var lost: Array = []
var trust := {}
var notes: Array = []
var flags := {}
var log: Array = []
var clock := 0.0
var practice := false
var last_bill := 0           ## This morning's bill and what was paid, for the accounts page.
var last_paid := 0
var acc := TownScore.fresh()
## Adaptive memory: where you hide, how you move, what you rely on.
var habits := {hides = {}, light = 0.0, run = 0.0, zones = {}}

static func begin(run_mode: String, seed_value: int, modifiers: Array = [], nightmare := {}) -> TownRun:
	var r := TownRun.new()
	r.mode = run_mode
	r.run_seed = seed_value
	r.mods = modifiers.duplicate()
	r.mods.sort()
	r.custom = nightmare.duplicate(true)
	r.candles = r.max_candles()
	for id: String in Items.ALL:
		r.stock[id] = 4
	for id in People.NEIGHBOURS:
		r.trust[id] = 0
	if run_mode != "town":
		r.gear = {"piyus": 2, "tabla": 3, "tabako": 1, "pagi": 1}
		r.upgrades = ["cctv"]
		r.pesos = 0
	return r

## "One candle" means one, whatever is prayed for, bought or forgiven.
func max_candles() -> int:
	return 1 if "isang_kandila" in mods else MAX_CANDLES

## Sales this night must reach before dawn counts as a win. Where a night decides the run the whole quota
## is due; the campaign's last night, with its own errands, asks for half. Elsewhere a short till costs a candle.
func needed(quota: int) -> int:
	match mode:
		"nightmare", "seeded": return quota
		"coop": return quota if night >= COOP_NIGHTS - 1 else 0
		"town": return quota / 2 if night >= TownNights.STORY.size() - 1 else 0
	return 0

func has(upgrade: String) -> bool:
	return upgrade in upgrades

func add(kind: String, extra := {}) -> int:
	var e := {k = kind, t = snappedf(clock, 0.01), night = night}
	e.merge(extra)
	log.append(e)
	return TownScore.step(acc, e)

func score() -> int:
	return int(round(acc.score * factor()))

func factor() -> float:
	return Modifiers.factor(mods) * (TownNights.custom_factor(custom) if mode == "nightmare" else 1.0)

func earn(amount: int) -> void:
	pesos = maxi(0, pesos + amount)

func trust_add(id: String, n: int) -> void:
	if trust.has(id):
		trust[id] = clampi(int(trust[id]) + n, -5, 5)

func lose(id: String) -> bool:
	if not id in lost and id != People.LOLA:
		lost.append(id)
	return lost.size() >= MAX_LOST

## Morning accounts. What cannot be paid becomes debt, and debt has a limit.
func pay(bills: int) -> int:
	debt += bills
	var paid := mini(pesos, debt)
	pesos -= paid
	debt -= paid
	return paid

## Settles a finished night and moves on. Returns how the run ended, or "" when another night follows.
func morning(cause: String) -> String:
	last_bill = 0
	last_paid = 0
	if cause != "dawn":
		return cause
	if mode != "town":
		return "dawn"
	if night >= TownNights.STORY.size() - 1:
		return TownStory.ending(self)
	last_bill = TownNights.BILLS[night]
	last_paid = pay(last_bill)
	if debt > DEBT_LIMIT:
		return "debt"
	night += 1
	return ""

## The run as a save file would give it back. Every night starts from this, so playing on, loading a save
## and checking a record all begin from exactly the same numbers.
func settled() -> TownRun:
	return from_dict(JSON.parse_string(JSON.stringify(to_dict(), "", true, true)))

func buy(id: String) -> bool:
	var cost := price(id)
	if cost <= 0 or pesos < cost:
		return false
	if Gear.UPGRADES.has(id):
		if has(id):
			return false
		upgrades.append(id)
	elif Gear.TOOLS.has(id):
		gear[id] = int(gear.get(id, 0)) + 1
	elif Items.ALL.has(id):
		if int(stock[id]) >= Items.ALL[id].stock:
			return false
		stock[id] = Items.ALL[id].stock
	elif id == "dasal":
		if candles >= max_candles():
			return false
		candles += 1
	else:
		return false
	pesos -= cost
	return true

## Restocking refills one product at wholesale. A friendly Aling Nena knocks a fifth off.
func price(id: String) -> int:
	if Gear.UPGRADES.has(id):
		return Gear.UPGRADES[id].cost
	if Gear.TOOLS.has(id):
		var c: int = Gear.TOOLS[id].cost
		return c * 7 / 10 if id == "tabla" and int(trust.get("berto", 0)) >= 2 else c
	if Items.ALL.has(id):
		var missing: int = Items.ALL[id].stock - int(stock[id])
		return int(ceil(missing * Items.ALL[id].price * (0.44 if int(trust.get("nena", 0)) >= 2 else 0.55)))
	return 130 if id == "dasal" else 0

func to_dict() -> Dictionary:
	return {version = VERSION, mode = mode, seed = run_seed, mods = mods, custom = custom, night = night, candles = candles, pesos = pesos, debt = debt, stock = stock, gear = gear,
		upgrades = upgrades, lost = lost, trust = trust, notes = notes, flags = flags, log = log, clock = clock, practice = practice, habits = habits}

## Unknown keys are ignored and missing ones keep defaults, so older saves keep loading.
static func from_dict(d: Dictionary) -> TownRun:
	d = d.duplicate(true)
	var r := begin(String(d.get("mode", "town")), int(d.get("seed", 1)), d.get("mods", []), d.get("custom", {}))
	r.night = int(d.get("night", 0))
	r.candles = clampi(int(d.get("candles", 3)), 1, r.max_candles())
	r.pesos = maxi(0, int(d.get("pesos", 0)))
	r.debt = maxi(0, int(d.get("debt", 0)))
	for key: String in ["stock", "gear", "trust"]:
		var mine: Dictionary = r.get(key)
		for id: String in d.get(key, {}):
			if mine.has(id):
				mine[id] = int(d[key][id])
	r.upgrades = (d.get("upgrades", r.upgrades) as Array).filter(func(u: Variant) -> bool: return Gear.UPGRADES.has(u))
	for key: String in ["lost", "notes", "log", "flags"]:
		r.set(key, d.get(key, r.get(key)))
	r.clock = float(d.get("clock", 0.0))
	r.practice = bool(d.get("practice", false))
	r.habits.merge(d.get("habits", {}), true)
	r.acc = TownScore.replay(r.log)
	return r
