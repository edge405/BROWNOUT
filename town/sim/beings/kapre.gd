class_name KapreBeing
extends Being
## The smoker in the big trees. He does not hunt: he owns ground. Say "tabi-tabi po" and pass.
## Leave tobacco and he takes your side. Warning: ember, smoke, creaking wood. He moves between trees.

var tree := 0
var anger := 0.0
var friend := false

func setup(sim: TownSim, power: int) -> void:
	super(sim, power)
	kind = "kapre"
	tree = sim.rng.randi_range(0, 2)
	_sit()
	set_state("sit", sim.rng.randf_range(50.0, 90.0))

func _sit() -> void:
	pos = TownMap.TREES[tree]
	h = 3.4

func tick(sim: TownSim, dt: float) -> void:
	timer -= dt
	var near := nearest(sim, func(k: Keeper) -> bool: return k.pos.distance_to(pos) < 7.5)
	if near:
		face(near.pos, dt)
	if timer <= 0.0 and not near:
		tree = (tree + sim.rng.randi_range(1, 2)) % 3
		_sit()
		timer = sim.rng.randf_range(60.0, 100.0)
		sim.tell("creak", pos)
	if friend:
		state = "friend"
		for b: Being in sim.beings:
			if b != self and b.hunting and b.pos.distance_to(pos) < 11.0 and b.struck(sim, "kapre", near):
				sim.tell("kapre_helps", pos)
		return
	if near and near.polite <= 0.0:
		if anger == 0.0:
			sim.tell("kapre_stirs", pos, {}, near.id)
		var was := anger
		anger += dt * (1.5 if near.running or near.beam() and near.angle_to(Vector3(pos.x, h, pos.y)) < 14.0 else 1.0) / (5.5 - 0.5 * level)
		state = "stir"
		if was < 0.55 and anger >= 0.55:
			sim.tell("kapre_warns", pos, {}, near.id)
		if anger >= 1.0:
			anger = 0.0
			sim.hurt(near, "kapre", self)
	else:
		anger = maxf(0.0, anger - dt * 0.4)
		if anger == 0.0:
			state = "sit"

## Tobacco buys a friend for the night, and one useful secret.
func offer(sim: TownSim, k: Keeper) -> void:
	friend = true
	anger = 0.0
	sim.score("offered", {}, k)
	sim.run.flags["kapre_gifts"] = int(sim.run.flags.get("kapre_gifts", 0)) + 1
	var where := Vector2.INF
	for b: Being in sim.beings:
		if b is ManananggalBeing and b.legs >= 0 and not b.gone:
			where = TownMap.LEGS[b.legs]
	if where == Vector2.INF:
		for i in sim.sites:
			where = Vector2(TownMap.SITES[i].x, TownMap.SITES[i].z)
			break
	sim.tell("kapre_gift", pos, {to = where}, k.id)

func view(sim: TownSim, k: Keeper) -> Array:
	return super(sim, k) + [snappedf(anger, 0.01), tree]
