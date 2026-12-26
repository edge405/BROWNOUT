extends Node
## Renders every barangay menu with believable contents. Args: --tag=name, page names or nothing for all.
var main: Node; var tag := "pages"
func _ready() -> void: go.call_deferred()
func snap(n: String) -> void:
	await get_tree().create_timer(0.45).timeout; await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute("res://build/town_" + tag); get_tree().root.get_texture().get_image().save_png("res://build/town_%s/%s.png" % [tag, n])
func go() -> void:
	var want: Array = []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--tag="): tag = a.trim_prefix("--tag=")
		if a.begins_with("--lang="): Settings.put("language", a.trim_prefix("--lang="))
		if a.begins_with("--shots="): want = Array(a.trim_prefix("--shots=").split(","))
	for f: String in ["town", "profile"]: DirAccess.remove_absolute("user://%s%s.json" % [Settings.profile, f])
	Profile.load_file(); Profile.data.achievements = ["baryo_1", "tagahatid", "kaharap", "imbestigador", "hindi_tumakbo", "unang_umaga", "malinis"]; Profile.town.looks = {paint = "asul", charm = "kampanilya"}
	var run := TownRun.begin("town", 9); run.night = 1; run.upgrades = ["cctv"]; run.notes = ["larawan", "resibo", "liham", "belo", "talaan"]; run.trust.nena = 3; run.trust.kap = -2; run.lost = ["totoy"]
	Profile.town.papers = run.notes.duplicate(); Profile.town.endings = ["aswang", "isa_pa"]
	var opening := run.to_dict().duplicate(true); var sim := TownSim.new(run, [1]); var bot := TownBot.new(1, "average", 3); while sim.ending == "": sim.step({1: bot.think(sim)})
	var k: Keeper = sim.keepers[1]; var r := {ending = sim.ending, earned = sim.earned, quota = int(sim.config.quota), mistakes = sim.mistakes, title = sim.config.title, par = sim.config.par, skills = TownScore.skills(run.log, sim.tally, run.night), stats = k.stats, trails = sim.trails, opening = opening, length = sim.t, before = 0}
	run.morning(sim.ending); run.pesos = 214; run.debt = 40
	for i in 4: Profile.town.boards["town"] = Profile.town.boards.get("town", []) + [{score = 90210 - i * 11111, who = ["Apo", "Ana", "Jun", "Apo"][i], result = ["pahinga", "tatlo", "white", "manananggal"][i], mode = "town", seed = i, mods = [], rules = TownScore.VERSION}]
	Profile.town.boards["seeded/%d" % TownBook.week_seed()] = [Profile.town.boards.town[1]]; Profile.town.boards["nightmare+isang_kandila"] = [Profile.town.boards.town[2]]
	Profile.town.run = {state = run.to_dict(), nights = [], buys = [], shop = true}
	main = load("res://main.tscn").instantiate(); add_child(main); var u: Screens = main.screens; var t := u.town
	var pages := {title = u.title, setup = t.setup.bind("town"), nightmare = t.setup.bind("nightmare"), seeded = t.setup.bind("seeded"), challenges = t.challenges, evening = t.evening.bind(run), morning = t.morning.bind(r, run, ""), finale = t.finale.bind("pahinga", run, false), dead = t.finale.bind("manananggal", run, true), journal = t.journal.bind(run, "evening"), boards = t.boards.bind("town", "Ana, 79099: number 2"), looks = t.looks, records = u.records, charm = t.looks}
	for n: String in pages:
		if want.is_empty() or n in want:
			(pages[n] as Callable).call()
			if n == "morning": await get_tree().create_timer(6.0).timeout
			await snap(n)
	main.free(); get_tree().quit()
