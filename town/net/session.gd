class_name Session
extends RefCounted
## Where a night comes from. The view asks for commands to be played and gets snapshots and events back;
## it never knows whether the simulation is here or on another machine.

var me := 1
var before := {}             ## Two latest snapshots, to draw between them.
var now := {}
var alpha := 0.0             ## 0 at `before`, 1 at `now`.
var events: Array[Dictionary] = []
var own := Vector2.ZERO      ## This player, drawn between ticks.
var own_velocity := Vector2.ZERO
var failed := ""             ## Why the connection ended, if it did.

## `sample` returns the Cmd for one tick. Called zero or more times.
func advance(_delta: float, _sample: Callable) -> void:
	pass

func take_events() -> Array[Dictionary]:
	var out := events
	events = []
	return out

## A line for the screen while the connection is in doubt.
func trouble() -> String:
	return ""

func pausable() -> bool:
	return true

func result() -> Dictionary:
	return {}

func close() -> void:
	pass
