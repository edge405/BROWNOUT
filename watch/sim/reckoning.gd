class_name Reckoning
extends RefCounted
## Turns a finished night into a score that can be read line by line. Only things that cannot be farmed are paid:
## nests, the widow, the light that is left, time, and how cleanly it was done.

const RULES := 1
const PAR := 720.0             ## Seconds from nightfall. Getting ready costs nothing.
const RANKS := [["S", 9000], ["A", 7400], ["B", 5800], ["C", 4200], ["D", 0]]

static func of(b: Battle) -> Dictionary:
	var f := {kills = 0, parries = 0, slips = 0, crits = 0, taken = 0.0, falls = 0, traps = 0, sales = 0, dealt = 0.0}
	for g: Fighter in b.fighters.values():
		for k: String in f:
			f[k] += g.tally[k]
	var crew := b.fighters.size()
	var won := b.over == "won"
	if b.config.get("endless", false):
		return _endless(b, f, crew)
	var lines: Array = []
	lines.append(["nests", b.tally.nests, b.tally.nests * 900])
	if won:
		lines.append(["boss_" + b.boss.kind if b.boss and b.boss.kind != "balo" else "boss", 1, 2500])
		lines.append(["lamp", int(b.lamp), int(b.lamp) * 18])
		lines.append(["time", int(b.t - b.tally.dusk), clampi(int((PAR - b.t + b.tally.dusk) * 4.0), 0, 1600)])
		lines.append(["clean", int(f.taken), clampi(1200 - int(f.taken / crew * 4.0), 0, 1200)])
	lines.append(["skill", f.parries + f.slips, mini(f.parries * 35 + f.slips * 25, 900)])
	if f.falls > 0:
		lines.append(["falls", f.falls, -f.falls * 350])
	var sum := 0
	for l: Array in lines:
		sum += l[2]
	var factor: float = WatchNights.LEVELS[b.level].factor
	var score := maxi(0, int(round(sum * factor)))
	var rank := "-"
	if won:
		for r: Array in RANKS:
			if sum >= r[1]:
				rank = r[0]
				break
	return {won = won, last = b.config.get("last", false), how = b.over, score = score, factor = factor, rank = rank, lines = lines, t = b.t, lamp = b.lamp, level = b.level, night = b.night, calling = b.fighters.values()[0].calling if b.fighters.size() == 1 else "",
		nests = b.tally.nests, tally = f, killed = b.tally.killed, half = b.tally.half, friend = b.tally.friend, rules = RULES, crew = crew, lesson = lesson(b)}

## Without a morning only what was broken counts. Skill is paid per nest, so waiting around for parries earns nothing.
static func _endless(b: Battle, f: Dictionary, crew: int) -> Dictionary:
	var lines: Array = [["nests", b.tally.nests, b.tally.nests * 500], ["bosses", b.tally.bosses, b.tally.bosses * 1500], ["skill", f.parries + f.slips, mini(f.parries * 25 + f.slips * 20, 120 * b.tally.nests)]]
	if f.falls > 0:
		lines.append(["falls", f.falls, -f.falls * 200])
	var sum := 0
	for l: Array in lines:
		sum += l[2]
	var factor: float = WatchNights.LEVELS[b.level].factor
	return {won = false, endless = true, how = b.over, score = maxi(0, int(round(sum * factor))), factor = factor, rank = "-", lines = lines, t = b.t, lamp = 0.0, level = b.level, night = b.night, calling = b.fighters.values()[0].calling if b.fighters.size() == 1 else "",
		nests = b.tally.nests, tally = f, killed = b.tally.killed, half = b.tally.half, friend = b.tally.friend, rules = RULES, crew = crew, lesson = lesson(b)}

## The one thing most worth knowing after a loss, as a text key.
static func lesson(b: Battle) -> String:
	if b.over == "won":
		return ""
	var f: Fighter = b.fighters.get(b.get_meta("me", 1), b.fighters.values()[0])
	if f.tally.falls >= 2:
		var h := f.last_hurt
		if h.get("red", false) and h.get("guard", false): return "LESSON_RED"
		if h.get("winded", false): return "LESSON_WINDED"
		if h.get("kind", "") == "tikbalang": return "LESSON_TIKBALANG"
		if h.get("kind", "") == "multo": return "LESSON_MULTO"
		if h.get("kind", "") == "kapre": return "LESSON_KAPRE"
		if h.get("kind", "") == "balo": return "LESSON_BALO"
		if h.get("kind", "") == "santelmo": return "LESSON_SANTELMO"
		if h.get("kind", "") in ["barang", "larawan"]: return "LESSON_BARANG"
		if h.get("kind", "") == "bakunawa": return "LESSON_BAKUNAWA"
		if h.get("kind", "") == "sigbin": return "LESSON_SIGBIN"
		return "LESSON_GUARD"
	if b.boss is Serpent: return "LESSON_BAKUNAWA"
	if b.tally.nests == 0: return "LESSON_NESTS"
	if b.builds.is_empty(): return "LESSON_BUILD"
	return "LESSON_LAMP"
