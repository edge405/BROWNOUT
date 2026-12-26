class_name PowerModel
extends RefCounted
## Battery, fuel and the generator's pull cord.

const BATTERY_SECONDS := 85.0
const FUEL_SECONDS := 80.0
const CHARGE_SECONDS := 150.0
const SWEEP := 1.15         ## Seconds for the pull marker to cross the gauge.
const GOOD := Vector2(0.62, 0.86)

var battery := 1.0
var light_on := false
var fuel := 0.5
var cans := 2
var running := false
var allowed := true
var pulls_needed := 1
var grid := true            ## City power, before the brownout.
var pull := -1.0            ## Marker position 0..1 while pulling, otherwise -1.
var battery_thrift := 1.0
var fuel_thrift := 1.0
var _dir := 1.0

func bulb_lit() -> bool:
	return grid or running

func lit() -> bool:
	return light_on and battery > 0.0

func tick(delta: float) -> Array[String]:
	var events: Array[String] = []
	if light_on:
		battery = maxf(0.0, battery - delta / BATTERY_SECONDS * battery_thrift)
		if battery <= 0.0:
			light_on = false
			events.append("battery_dead")
	elif running:
		battery = minf(1.0, battery + delta / CHARGE_SECONDS)
	if running:
		fuel = maxf(0.0, fuel - delta / FUEL_SECONDS * fuel_thrift)
		if fuel <= 0.0:
			running = false
			events.append("generator_stopped")
	if pull >= 0.0:
		pull += _dir * delta / SWEEP
		if pull >= 1.0 or pull <= 0.0:
			_dir = -_dir
			pull = clampf(pull, 0.0, 1.0)
	return events

func toggle_light() -> bool:
	light_on = not light_on and battery > 0.0
	return light_on

func swap_battery() -> void:
	battery = 1.0

func refuel() -> bool:
	if cans <= 0 or fuel > 0.6:
		return false
	cans -= 1
	fuel = 1.0
	return true

func break_down() -> void:
	running = false
	pulls_needed = 2

## First press grabs the cord, second press pulls it.
func work_cord() -> String:
	if not allowed or running or fuel <= 0.0:
		return "no"
	if pull < 0.0:
		pull = 0.0
		_dir = 1.0
		return "grab"
	var good := pull >= GOOD.x and pull <= GOOD.y
	pull = -1.0
	if not good:
		return "slip"
	pulls_needed -= 1
	if pulls_needed > 0:
		return "catch"
	pulls_needed = 1
	running = true
	return "start"

func let_go() -> void:
	pull = -1.0
