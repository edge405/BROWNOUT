class_name Intent
extends RefCounted
## What one player asks for in one tick. Bots, keyboards and the network all speak through this.

const HIT := 1
const GUARD := 2
const RUN := 4
const USE := 8
const DODGE := 16
const SALT := 32
const FIRE := 64
const HEAL := 128
const TORCH := 256           ## Held state of the flashlight, not a press.

const EDGES := [HIT, GUARD, USE, DODGE, SALT, FIRE, HEAL]

var move := Vector2.ZERO     ## x right, y back, as Input.get_vector gives it.
var yaw := 0.0
var pitch := 0.0
var bits := 0
var weapon := ""             ## Asks for this weapon in hand. Empty keeps the present one.
var orders: Array = []       ## Rare requests: ["build", kind, x, z, turn], ["bench", id], ["charm", id].

func has(bit: int) -> bool:
	return bits & bit != 0
