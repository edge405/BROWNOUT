class_name LocalSession
extends Session
## A night played on this machine alone. Records every command so the score can be proven later.

const MAX_STEPS := 5         ## After a long stall the night resumes instead of racing to catch up.

var sim: TownSim
var tape := PackedByteArray()
var opening := {}            ## The run as it was before the first tick.
var _acc := 0.0

## `players` are the keepers. `hunter_id` seats a player as the aswang. `who` is the one at this screen.
func _init(run: TownRun, players: Array = [1], hunter_id := 0, who := 1) -> void:
	opening = run.to_dict().duplicate(true)
	sim = TownSim.new(run, players)
	me = who
	if hunter_id > 0:
		sim.hunter = AswangPlayer.new()
		sim.hunter.id = hunter_id
	now = Snapshot.make(sim, me)
	before = now
	own = Vector2(now.me.x, now.me.z)

## Every player's command for one tick.
func _gather(mine: PackedByteArray) -> Dictionary:
	return {me: mine}

func _stepped() -> void:
	pass

func advance(delta: float, sample: Callable) -> void:
	_acc = minf(_acc + delta, TownSim.TICK * MAX_STEPS)
	while _acc >= TownSim.TICK:
		_acc -= TownSim.TICK
		if sim.ending != "":
			break
		var c: PackedByteArray = (sample.call() as Cmd).pack()
		tape.append_array(c)
		sim.step(_gather(c))
		_stepped()
		for e in sim.events:
			if e.to < 0 or e.to == me:
				events.append(e)
		sim.events.clear()
		before = now
		now = Snapshot.make(sim, me)
	alpha = clampf(_acc / TownSim.TICK, 0.0, 1.0)
	var a := Vector2(before.me.x, before.me.z)
	var b := Vector2(now.me.x, now.me.z)
	own = b if before.me.jump != now.me.jump else a.lerp(b, alpha)
	own_velocity = Vector2(now.me.vx, now.me.vz)

func result() -> Dictionary:
	var k: Keeper = sim.keepers.get(me, sim.keepers.values()[0])
	return {ending = sim.ending, earned = sim.earned, quota = int(sim.config.quota), mistakes = sim.mistakes, tally = sim.tally, title = sim.config.title, par = sim.config.get("par", 10000),
		skills = TownScore.skills(sim.run.log, sim.tally, sim.run.night), stats = k.stats, trails = sim.trails, tape = tape, opening = opening, length = sim.t, digest = sim.digest()}
