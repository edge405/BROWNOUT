class_name TownNights
extends RefCounted
## Difficulty for the barangay. Each campaign night brings one new presence and keeps the old ones.

const STORY: Array[Dictionary] = [
	{title = "Ang Puno", weather = "ulan", length = 300.0, quota = 140, par = 9000, human = 0.70, tells = {hands = 1.0}, teach = "hands", twin = 0.0, latent = 0.0, hide = 0.0, double = 0.0, patience = 48.0, gap = 16.0, beings = {kapre = 2}, deliveries = 70.0, hunters = 1, first = 8.0},
	{title = "Ang Babae sa Ulan", weather = "hamog", length = 330.0, quota = 155, par = 12500, human = 0.64, tells = {hands = 1.0, dry = 1.3}, teach = "dry", twin = 0.2, latent = 0.3, hide = 0.2, double = 0.1, patience = 44.0, gap = 15.0, beings = {kapre = 2, white = 2}, deliveries = 75.0, hunters = 1},
	{title = "Mahinang Tiktik", weather = "ulan", length = 350.0, quota = 165, par = 13500, human = 0.60, tells = {hands = 1.0, dry = 1.0, again = 1.2}, teach = "", twin = 0.35, latent = 0.4, hide = 0.3, double = 0.2, patience = 42.0, gap = 14.0, beings = {kapre = 2, tiktik = 2, aswang = 2}, deliveries = 75.0, hunters = 1},
	{title = "Baligtad", weather = "hamog", length = 370.0, quota = 185, par = 17500, human = 0.57, tells = {hands = 1.0, dry = 1.0, again = 1.0, leaf = 1.4}, teach = "leaf", twin = 0.45, latent = 0.5, hide = 0.3, double = 0.3, patience = 40.0, gap = 13.0, beings = {kapre = 3, white = 2, aswang = 2, tikbalang = 3}, deliveries = 70.0, hunters = 1},
	{title = "Ang Kalahati", weather = "ulan", length = 390.0, quota = 200, par = 16000, human = 0.55, tells = {hands = 1.0, dry = 1.0, again = 1.0, leaf = 1.0}, teach = "", twin = 0.55, latent = 0.5, hide = 0.35, double = 0.35, patience = 38.0, gap = 12.0, beings = {kapre = 3, tiktik = 3, aswang = 3, manananggal = 3}, deliveries = 70.0, hunters = 1},
	{title = "Ang Huling Brownout", weather = "bagyo", length = 420.0, quota = 210, par = 19000, human = 0.52, tells = {hands = 1.0, dry = 1.0, again = 1.0, leaf = 1.0}, teach = "", twin = 0.65, latent = 0.6, hide = 0.4, double = 0.4, patience = 36.0, gap = 11.0, beings = {kapre = 3, white = 3, tiktik = 3, aswang = 4, manananggal = 3, tikbalang = 3}, deliveries = 75.0, hunters = 2, finale = true},
]
## Morning bills by night: electricity, rent on the stall, ice.
const BILLS := [70, 80, 95, 110, 120, 0]
## What the sky does to a night: how far sound carries, seconds between lightning, and how it looks.
const WEATHER := {
	"ulan": {name = "Ulan", en = "Steady rain.", noise = 1.0, storm = 1.0, blow = 0.0, fog = 1.0, rain = 0.75, wind = 0.0},
	"hamog": {name = "Hamog", en = "Mist and drizzle: every step carries.", noise = 1.2, storm = 1.8, blow = 0.0, fog = 1.75, rain = 0.32, wind = -7.0},
	"bagyo": {name = "Bagyo", en = "Storm: it hides your steps, and kills transformers.", noise = 0.72, storm = 0.55, blow = 0.45, fog = 1.15, rain = 1.0, wind = 8.0},
}
const BEINGS := {
	"aswang": {name = "Aswang", en = "Wears faces, runs as a dog, learns your hiding places."},
	"tiktik": {name = "Tiktik", en = "The scout. Faint ticking is close."},
	"manananggal": {name = "Manananggal", en = "Dives on the roofless."},
	"tikbalang": {name = "Tikbalang", en = "Bends the alleys. Never run from it."},
	"white": {name = "White Lady", en = "Your light hides her from you."},
	"kapre": {name = "Kapre", en = "Owns the big trees. Ask to pass."},
}

static func for_run(run: TownRun) -> Dictionary:
	var c: Dictionary
	match run.mode:
		"nightmare": c = nightmare(run.custom)
		"seeded": c = seeded(run.run_seed)
		"coop": c = coop(run)
		"versus": c = versus()
		_: c = STORY[clampi(run.night, 0, STORY.size() - 1)].duplicate(true)
	if run.mode in ["nightmare", "versus"]:
		c.weather = WEATHER.keys()[absi(hash([run.run_seed, "sky"])) % 3]
	if run.mode == "town":
		c.notes = TownStory.notes_for(run)
	return c

static func seeded(seed_value: int) -> Dictionary:
	var c := STORY[4].duplicate(true)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([seed_value, "week"])
	var kinds := BEINGS.keys()
	c.beings = {"aswang": 3}
	while c.beings.size() < 4:
		c.beings[kinds[rng.randi_range(0, kinds.size() - 1)]] = 3
	c.merge({weather = WEATHER.keys()[rng.randi_range(0, 2)], title = "Hamon ng Baryo", length = 360.0, quota = 190, par = 15000, teach = "", notes = ["x1", "x2", "x3"], folk_prey = true}, true)
	return c

## Custom nightmare: each presence 0..5, plus pace and scarcity.
static func nightmare(custom: Dictionary) -> Dictionary:
	var c := STORY[4].duplicate(true)
	c.beings = {}
	for k: String in BEINGS:
		var n := clampi(int(custom.get(k, 2)), 0, 5)
		if n > 0:
			c.beings[k] = n
	var pace := clampi(int(custom.get("pace", 2)), 0, 5)
	c.merge({title = "Sariling Bangungot", length = 360.0, quota = 120 + pace * 20, teach = "", hunters = 1 + (1 if threat(custom) >= 14 else 0) + (1 if threat(custom) >= 24 else 0),
		patience = 48.0 - pace * 4.0, gap = 16.0 - pace * 2.0, human = 0.66 - pace * 0.05, notes = ["x1", "x2", "x3"], par = 8500 + threat(custom) * 420 + pace * 900}, true)
	return c

static func threat(custom: Dictionary) -> int:
	var n := 0
	for k: String in BEINGS:
		n += clampi(int(custom.get(k, 2)), 0, 5)
	return n

static func custom_factor(custom: Dictionary) -> float:
	return snappedf(0.5 + threat(custom) * 0.045 + clampi(int(custom.get("pace", 2)), 0, 5) * 0.08, 0.01)

static func coop(run: TownRun) -> Dictionary:
	var c := STORY[clampi(run.night + 2, 2, 5)].duplicate(true)
	c.merge({title = "Dalawang Tindero", quota = int(c.quota) * 4 / 3, teach = "", gap = float(c.gap) * 0.62, hunters = 2, deliveries = 50.0, finale = false, notes = ["x1", "x2", "x3", "x4"]}, true)
	return c

static func versus() -> Dictionary:
	var c := STORY[2].duplicate(true)
	c.merge({title = "Tindero at Aswang", length = 300.0, quota = 130, par = 9000, tells = {}, human = 1.0, teach = "", gap = 9.0, beings = {}, deliveries = 55.0, hunters = 2, notes = ["x1", "x2"], folk_prey = false}, true)
	return c

## Where each neighbour goes at night, jittered by the seed. [seconds, place, stay].
static func routine(id: String, run: TownRun, length: float) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([run.run_seed, run.night, id, "routine"])
	var plan: Array = {
		"kap": [[0.10, "lane_w", 12.0], [0.42, "plaza", 14.0], [0.74, "lane_e", 12.0]],
		"dado": [[0.30, "trike", 26.0]],
		"joy": [[0.55, "lane_e", 6.0]],
		"ising": [[0.48, "chapel", 30.0]],
		"totoy": [[0.22, "court", 20.0], [0.66, "lane_w", 10.0]],
		"boyet": [[0.36, "plaza", 24.0]],
		"tess": [[0.60, "chapel", 18.0]],
		"nena": [[0.16, "well", 14.0]],
		"berto": [[0.40, "lane_w", 10.0]],
	}.get(id, [])
	var out: Array = []
	for p: Array in plan:
		out.append([length * (p[0] + rng.randf_range(-0.08, 0.08)), p[1], p[2] * rng.randf_range(0.8, 1.3)])
	return out
