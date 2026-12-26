class_name WatchLink
extends RefCounted
## Stands between a night on screen and somebody else's. `WatchPeer` shares one battle, `WatchRace` runs two side by side.

var failed := ""
var send := func(_kind: int, _data: Variant) -> void: pass

## Plays one tick. `ask` gives this player's Intent for (battle, fighter). False when it has to wait for the other side.
func step(_ask: Callable) -> bool:
	return true

func pace() -> float:
	return 1.0

## A message from the other side. False if it made no sense.
func hear(_kind: int, _data: Variant) -> bool:
	return false

## The key of a line about the connection, or nothing.
func trouble() -> String:
	return ""

## The guest's own side has lost the host and is calling again.
func lost() -> void:
	pass

func guest_gone() -> void:
	pass

## The other player dropped out and may return; the night goes on meanwhile.
func away() -> bool:
	return false

func guest_back() -> Dictionary:
	return {}

func back(_brief: Dictionary) -> void:
	pass

func close() -> void:
	pass
