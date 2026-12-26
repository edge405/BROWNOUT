extends Node
## A bot plays a real barangay night for the camera. Run with --write-movie build/film.avi --fixed-fps 24.
## --night=N --from=SECONDS --for=SECONDS --skill=expert

func _ready() -> void:
	var opt := {"night": "3", "from": "40", "for": "40", "skill": "expert"}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and opt.has(kv[0]):
			opt[kv[0]] = kv[1]
	var run := TownRun.begin("town", 21)
	run.night = int(opt.night)
	run.upgrades = ["cctv"]
	var s := LocalSession.new(run)
	var bot := TownBot.new(1, opt.skill, 4)
	while s.sim.t < float(opt.from) and s.sim.ending == "":
		s.sim.step({1: bot.think(s.sim)})
	s.sim.events.clear()
	var night := TownNight.new(s, run, s.sim.config)
	night.eye.auto = func(_snap: Dictionary) -> Cmd: return Cmd.unpack(bot.think(s.sim))
	add_child(night)
	night.hud._card_t = 0.5
	await get_tree().create_timer(float(opt["for"])).timeout
	get_tree().quit()
