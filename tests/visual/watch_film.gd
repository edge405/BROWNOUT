extends Node
## A bot plays the watch for the camera, by the same intents a person gives.
## Run with --write-movie build/watch.avi --fixed-fps 30 and --from=SECONDS --for=SECONDS --skill=expert --seed=3 --level=tanod --night=1 --lang=en --boss

func _ready() -> void:
	var opt := {"from": "70", "for": "40", "skill": "expert", "seed": "3", "level": "tanod", "lang": "en", "until": "", "night": "0"}
	var boss := false
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=")
		if kv.size() == 2 and opt.has(kv[0]): opt[kv[0]] = kv[1]
		if a == "--boss": boss = true
	Settings.values.language = opt.lang
	Settings.values.hints = false
	Settings.apply()
	var b := Battle.new(int(opt.night), opt.level, int(opt.seed))
	var bot := WatchBot.new(1, opt.skill, 4)
	while b.over == "" and (b.phase != "boss" if boss else b.t < float(opt.from)):
		b.step({1: bot.think(b)})
		b.events.clear()
	if boss:
		for i in int(float(opt.from) / Battle.TICK):
			b.step({1: bot.think(b)})
			b.events.clear()
	print("INFO starts at %.0f s, phase %s, lamp %.0f" % [b.t, b.phase, b.lamp])
	var night := WatchNight.new(b)
	night.eye.auto = func(at: Battle) -> Intent: return bot.think(at)
	add_child(night)
	var end := {}
	night.finished.connect(func(r: Dictionary) -> void: end.merge(r))
	var left := float(opt["for"])
	while left > 0.0 and end.is_empty():
		await get_tree().process_frame
		left -= get_process_delta_time()
	print("INFO ends at %.0f s, lamp %.0f, over '%s'" % [b.t, b.lamp, b.over])
	get_tree().quit()
