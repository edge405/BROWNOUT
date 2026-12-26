extends Node
## Whole barangay nights through the real scene: the bot plays by command bytes while bodies, sounds, words and
## the interface follow. Any script error fails the suite. --night=N plays one campaign night.

var bad := 0
var checks := 0
var night: TownNight

func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)

func _ready() -> void:
	var only := -1
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--night="):
			only = int(a.trim_prefix("--night="))
	for n in ([only] if only >= 0 else range(6)):
		await play(n, "expert" if n % 2 == 0 else "average", 40 + n)
	print("%s flow_town: %d checks, %d failed" % ["PASS" if bad == 0 else "FAIL", checks, bad])
	get_tree().quit(1 if bad else 0)

func play(n: int, skill: String, seed_value: int) -> void:
	var run := TownRun.begin("town", seed_value)
	run.night = n
	run.upgrades = ["cctv", "trangka"]
	run.gear = {"piyus": 2, "tabla": 3, "tabako": 1, "pagi": 1}
	var s := LocalSession.new(run)
	night = TownNight.new(s, run, s.sim.config)
	var bot := TownBot.new(1, skill, seed_value)
	var got := [{}]
	night.finished.connect(func(r: Dictionary) -> void: got[0] = r)
	add_child(night)
	night.set_process(false)
	night.eye.auto = func(_snap: Dictionary) -> Cmd: return Cmd.unpack(bot.think(s.sim))
	var seen := {}
	var most := 0
	var guard := 0
	while got[0].is_empty() and guard < 40000:
		guard += 1
		night._process(TownSim.TICK)
		for b: Array in s.now.beings:
			seen[b[0]] = true
		most = maxi(most, night.cast.get_child_count())
		if guard % 40 == 0:
			night.hud._process(TownSim.TICK)
			await get_tree().process_frame
	var r: Dictionary = got[0]
	ok(not r.is_empty(), "night %d ends" % (n + 1))
	if r.is_empty():
		return
	ok(r.ending != "", "night %d has an ending" % (n + 1))
	ok(r.tape.size() == s.sim.ticks * Cmd.SIZE, "every tick is on the tape")
	ok(most < 40, "bodies are reused (%d)" % most)
	# The tape alone must give the same night again.
	var again := TownRun.from_dict(r.opening)
	var sim := TownSim.new(again, [1])
	for i in r.tape.size() / Cmd.SIZE:
		sim.step({1: r.tape.slice(i * Cmd.SIZE, (i + 1) * Cmd.SIZE)})
	ok(sim.digest() == r.digest, "night %d replays to the same state" % (n + 1))
	ok(again.score() == run.score(), "and the same score")
	print("INFO night %d %s: %s, %d pts, P%d/%d, seen %s" % [n + 1, skill, r.ending, run.score(), r.earned, r.quota, ",".join(PackedStringArray(seen.keys()))])
	night.free()
	await get_tree().process_frame
