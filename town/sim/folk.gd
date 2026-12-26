class_name Folk
extends Walker
## A neighbour with somewhere to be. Also the shape an impostor walks in: `fake` never leaves the simulation
## as a fact, only as the clue it carries.

const PACE := 1.75

var person := ""
var uid := randi() & 0xffffff   ## Lets views follow a body. Random, so it never hints at who is false.
var home := 0
var state := "home"          ## home, going, staying, errand, window, back, fleeing, taken
var plans: Array = []        ## [seconds into the night, place, stay seconds]
var timer := 0.0
var goal := Vector2.ZERO
var fake := false
var visit: Visit
var third := false
var puppet := 0              ## Player id when an aswang player walks in this shape.
var spoke := 0.0

func at_home() -> bool:
	return state == "home"

func outside() -> bool:
	return state in ["going", "staying", "errand", "back", "fleeing"]

func door() -> Vector2:
	return TownMap.HOUSES[home].door if home < TownMap.HOUSES.size() else TownMap.WINDOW_OUT

func tick(sim: TownSim, dt: float) -> void:
	timer -= dt
	spoke = maxf(0.0, spoke - dt)
	if puppet > 0:
		return
	match state:
		"home":
			moving = 0.0
			if not plans.is_empty() and sim.t > plans[0][0] and sim.quiet <= 0.0:
				var p: Array = plans.pop_front()
				goal = TownMap.PLACES[p[1]] + Vector2(sim.rng.randf_range(-1.0, 1.0), sim.rng.randf_range(-0.8, 0.8))
				timer = p[2]
				state = "going"
				reroute()
		"going":
			var stay := timer
			if walk_to(sim, goal, PACE, dt) or blocked >= 0:
				state = "staying"
				moving = 0.0
			timer = stay + dt
		"staying":
			moving = 0.0
			yaw += sin(sim.t * 0.7 + home) * 0.3 * dt
			if timer <= 0.0:
				go_home()
		"errand":
			if walk_to(sim, goal, PACE, dt, 0.12):
				state = "window"
				yaw = PI
				sim.counter.arrived(self)
			elif blocked >= 0:
				go_home()
		"window":
			moving = 0.0
			yaw = lerp_angle(yaw, PI, 1.0 - exp(-6.0 * dt))
		"back", "fleeing":
			if walk_to(sim, goal, 3.4 if state == "fleeing" else PACE, dt, 0.4):
				state = "gone" if fake else "home"
				moving = 0.0

func to_window() -> void:
	state = "errand"
	goal = TownMap.WINDOW_OUT
	reroute()

func go_home() -> void:
	state = "back"
	goal = door() if not fake else (Vector2(-31, -4.6) if pos.x < 0.0 else Vector2(31, -4.6))
	reroute()

func scare(sim: TownSim, from: Vector2) -> void:
	if state == "fleeing" or fake or state == "home":
		return
	if state in ["errand", "window"]:
		sim.counter.lost_customer(self)
	state = "fleeing"
	goal = door()
	reroute()
	sim.tell("folk_scream", pos, {who = person, from = from})

func wet() -> bool:
	return not (visit and visit.tell == "dry")
