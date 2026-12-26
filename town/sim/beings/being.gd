class_name Being
extends Walker
## Base for everything that is not a person. Each kind has its own senses, warning, hunt and weakness.
## Shared rule of fairness: `warn` must be heard or seen before anything can hurt you.

var kind := ""
var level := 1               ## 1 gentle to 5 cruel.
var state := "rest"
var timer := 0.0
var h := 0.0                 ## Height above ground.
var hunting := false
var prey := -1               ## Keeper id.
var gone := false            ## Out for the night.
var stun := 0.0

func setup(sim: TownSim, power: int) -> void:
	level = clampi(power, 1, 5)
	timer = sim.rng.randf_range(12.0, 24.0) / (0.7 + 0.15 * level)

func tick(_sim: TownSim, _dt: float) -> void:
	pass

## What a client needs to draw it. Empty when the viewer has no way of knowing.
func view(_sim: TownSim, _k: Keeper) -> Array:
	return [kind, snappedf(pos.x, 0.01), snappedf(pos.y, 0.01), snappedf(h, 0.01), snappedf(yaw, 0.01), state, snappedf(moving, 0.1)]

func set_state(s: String, seconds := 0.0) -> void:
	state = s
	timer = seconds
	if s in ["rest", "gone"]:
		hunting = false
		prey = -1

func keeper(sim: TownSim) -> Keeper:
	return sim.keepers.get(prey)

func struck(_sim: TownSim, _how: String, _by: Keeper) -> bool:
	return false

func nearest(sim: TownSim, filter := Callable()) -> Keeper:
	var best: Keeper
	var far := INF
	for k: Keeper in sim.keepers.values():
		if k.exposed() and (not filter.is_valid() or filter.call(k)):
			var d := pos.distance_squared_to(k.pos)
			if d < far:
				far = d
				best = k
	return best

## True when a keeper's beam rests on this thing.
func beamed(sim: TownSim, k: Keeper, reach := 13.0, angle := 11.0) -> bool:
	if not k.beam():
		return false
	var at := Vector3(pos.x, h + 0.9 if h < 1.0 else h, pos.y)
	return at.distance_to(k.eye()) < reach and k.angle_to(at) < angle and (h > 3.0 or sim.sight(k.pos, pos))
