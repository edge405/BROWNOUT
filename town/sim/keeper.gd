class_name Keeper
extends RefCounted
## A storekeeper: movement, senses and what they carry. Rules about places live in TownSim.

const WALK := 2.7
const RUN := 4.35
const CROUCH := 1.35
const RADIUS := 0.24
const EYE := 1.56
const EYE_LOW := 0.72
const BREATH := 6.5          ## Seconds of running.
const SHIRT_HOLD := 2.2
const SHIRT_LASTS := 70.0
const POLITE_LASTS := 35.0

var id := 1
var name := ""
var look := 0                ## Cosmetic index, shown to others.
var pos := TownMap.WAKE
var vel := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var crouched := false
var running := false
var battery := 1.0
var light := false
var breath := 1.0
var winded := false
var hide := -1
var watching := -1           ## Camera index while at the monitor.
var bag: Array = []          ## [id, uses or count]
var slots := 4
var slot := 0
var down := 0.0
var down_how := ""
var safe := 0.0              ## Grace after waking.
var polite := 0.0
var shirt := 0.0             ## Worn inside out.
var calm_hold := 0.0
var turns := 0               ## Wrong turns under the Tikbalang.
var lost_from := Vector2.INF
var refuse_hold := 0.0
var refused := false
var jump := 0                ## Counts teleports, so views know not to slide.
var seen_by := 0.0           ## How close the nearest thing is to noticing you, 0..1.
var alone := true
var gone := false            ## Disconnected.
var stats := {moved = 0.0, dark = 0.0, outside = 0.0, light = 0.0, run = 0.0}
# Refreshed once per tick.
var roofed := true
var lit := false
var store := true

func eye() -> Vector3:
	return Vector3(pos.x, EYE_LOW if crouched or hide >= 0 else EYE, pos.y)

func aim() -> Vector3:
	return Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))

func angle_to(p: Vector3) -> float:
	return rad_to_deg(aim().angle_to(p - eye()))

func beam() -> bool:
	return light and battery > 0.0 and down <= 0.0 and hide < 0

func active() -> bool:
	return down <= 0.0 and not gone

func exposed() -> bool:
	return active() and hide < 0 and safe <= 0.0

## Advances position only. Clients call this too, to predict their own movement.
static func drive(map: TownMap, from: Vector2, speed_now: Vector2, c: Cmd, breath_ok: bool, dt: float, doors: Array) -> Array:
	var top := CROUCH if c.has(Cmd.CROUCH) else (RUN if c.has(Cmd.RUN) and breath_ok else WALK)
	var want := c.move.rotated(-c.yaw) * top
	var v := speed_now.lerp(want, 1.0 - exp((-14.0 if want != Vector2.ZERO else -18.0) * dt))
	var p := map.slide(from, v * dt, RADIUS, doors)
	return [p, v]

func tick(sim: TownSim, c: Cmd, dt: float) -> void:
	yaw = c.yaw
	pitch = c.pitch
	slot = clampi(c.slot, 0, slots - 1)
	safe = maxf(0.0, safe - dt)
	polite = maxf(0.0, polite - dt)
	shirt = maxf(0.0, shirt - dt)
	running = false
	if hide >= 0 or watching >= 0:
		vel = Vector2.ZERO
		if watching >= 0 and c.move != Vector2.ZERO:
			watching = -1
	else:
		crouched = c.has(Cmd.CROUCH)
		var was := pos
		var r := drive(sim.map, pos, vel, c, not winded, dt, sim.shut)
		pos = r[0]
		vel = (pos - was) / dt if (pos - was).length() < vel.length() * dt * 0.5 else r[1]
		running = c.has(Cmd.RUN) and not winded and not crouched and c.move != Vector2.ZERO
		stats.moved += was.distance_to(pos)
	if running:
		breath = maxf(0.0, breath - dt / BREATH)
		stats.run += dt
		if breath <= 0.0:
			winded = true
			sim.tell("winded", pos, {}, id)
	else:
		breath = minf(1.0, breath + dt / 8.0)
		if breath > 0.35:
			winded = false
	roofed = sim.map.roofed(pos)
	store = TownMap.in_store(pos)
	if not TownMap.in_plot(pos):
		stats.outside += dt
	if c.has(Cmd.LIGHT) and battery > 0.0:
		light = not light
		sim.tell("click", pos, {on = light}, id)
	if beam():
		stats.light += dt
		battery = maxf(0.0, battery - dt / PowerModel.BATTERY_SECONDS * (0.65 if sim.run.has("lente") else 1.0))
		if battery <= 0.0:
			light = false
			sim.tell("battery_dead", pos, {}, id)
	elif store and sim.powered():
		battery = minf(1.0, battery + dt / PowerModel.CHARGE_SECONDS)
	lit = sim.is_lit(pos)
	# X: say it, keep holding to turn the shirt inside out.
	if c.has(Cmd.CALM):
		if calm_hold == 0.0:
			polite = POLITE_LASTS
			sim.tell("tabi", pos, {who = id})
			sim.noise(pos, 3.0)
		if calm_hold < SHIRT_HOLD:
			calm_hold += dt if vel.length() < 0.6 else 0.0
			calm_hold = maxf(calm_hold, 0.001)
			if calm_hold >= SHIRT_HOLD:
				shirt = SHIRT_LASTS
				sim.tell("shirt", pos, {}, id)
	else:
		calm_hold = 0.0
	if vel.length() > 0.5:
		var quiet: bool = sim.run.has("tsinelas")
		sim.noise(pos, 1.2 if crouched or quiet and not running else (9.5 if running else 4.0), id)

# --- bag

func count(item: String) -> int:
	var n := 0
	for e: Array in bag:
		if e[0] == item:
			n += 1
	return n

func held() -> String:
	return bag[slot][0] if slot < bag.size() else ""

func give(item: String, uses := 1) -> bool:
	if bag.size() >= slots:
		return false
	bag.append([item, uses])
	return true

func take(item: String) -> bool:
	var i := slot if held() == item else -1
	if i < 0:
		for k in bag.size():
			if bag[k][0] == item:
				i = k
				break
	if i < 0:
		return false
	bag.remove_at(i)
	return true

## Wears down the held tool. Returns true when that was its last use.
func wear() -> bool:
	bag[slot][1] -= 1
	if bag[slot][1] <= 0:
		bag.remove_at(slot)
		return true
	return false
