extends "res://tests/bot.gd"
## The Tiktik in the real store: burn, salt, hide by walking there, throw salt, get caught.
var B := TiktikBrain.State
func stalk(gap := 2) -> void:
	var b := night.roof.brain; b.enabled = true; b.state = B.STALK; b.gap = gap; b.progress = 0.97; b.approach = 30.0; b.corner = 6.0
func run() -> void:
	await start(2); var b := night.roof.brain
	stalk(); await wait(0.1); b.progress = 0.2; night.roof._tick_in = 0.0; await frames(3); var loud := night.roof.pulse; b.progress = 0.9; night.roof.pulse = 0.0; night.roof._tick_in = 0.0; await frames(3); ok(Sfx.played.get("tik", 0) >= 2 and night.roof.pulse < loud, "ticks are heard, shown, and fade as it nears")
	ok(await until(func() -> bool: return b.state == B.CORNER, 5.0), "reaches the gap"); await wait(0.8); ok(night.store.gaps[2]._figure.visible, "eyes at the gap")
	await walk(Vector3(0.6, 0, 2.0)); await face(Store.GAPS[2]); await wait(0.8); ok(b.burned == 0.0, "looking alone does nothing"); await tap("light"); ok(await until(func() -> bool: return b.state == B.AWAY, 3.0) and night.tally.warded == 1, "light burns it off"); await tap("light")
	await fetch("asin"); await walk(Vector3(2.0, 0, 2.3), 0.3); await tap("spend"); ok(b.salt[2] == 1 and night.player.held.is_empty() and night.store.gaps[2]._salt.visible, "salt laid under the gap"); stalk(); ok(await until(func() -> bool: return b.state == B.AWAY, 5.0) and b.salt[2] == 0 and not night.store.gaps[2]._salt.visible, "salt stops it once")
	stalk(1); b.corner = 0.3; night.power.model.running = true; ok(await until(func() -> bool: return b.state == B.INSIDE, 6.0) and night.roof.body != null and not night.power.model.running, "drops in and kills the power")
	hold("crouch"); await wait(0.3); ok(await walk(Vector3(0, 0, 0.45), 0.15, 4.0), "can crawl under the counter in time"); ok(night.player.under_counter(), "hidden"); ok(await until(func() -> bool: return b.state == B.AWAY, 14.0) and night.run.candles == 3, "survives by hiding"); release("crouch"); await wait(0.3); ok(night.player.crouching, "cannot stand up into the counter"); hold("crouch"); await walk(Vector3(0, 0, 1.5)); release("crouch"); await wait(0.4); ok(not night.player.crouching, "stands again")
	await visit("berto", "", ["kape"]); var w := night.window.waited; stalk(0); b.corner = 0.2; await until(func() -> bool: return b.state == B.INSIDE, 6.0); w = night.window.waited; await wait(1.0); ok(absf(night.window.waited - w) < 0.05, "customer patience holds while it hunts")
	ok(await until(func() -> bool: return night.roof._catching > 0.0, 8.0), "catches you in the open"); await wait(1.8); ok(night.run.candles == 2 and night.player.active and night.roof.body == null, "one candle, control returns")
	stalk(0); b.corner = 0.2; night.player.give("asin"); await until(func() -> bool: return b.state == B.INSIDE, 6.0); await walk(Vector3(-0.6, 0, 1.6), 0.3); await tap("spend"); ok(b.state == B.AWAY and night.player.held.is_empty(), "thrown salt drives it out")
	night.run.candles = 1; stalk(1); b.corner = 0.2; ok(await until(func() -> bool: return night.failed == "tiktik", 16.0), "last candle ends the run")
