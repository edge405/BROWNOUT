class_name Cmd
extends RefCounted
## One tick of one player's input, packed into 8 bytes. The same bytes drive offline play, the network
## and stored replays, so all three behave identically.

const RUN := 1
const CROUCH := 2
const REFUSE := 4
const LIGHT := 8       ## Edges from here to APPLY: true only on the tick of the press.
const USE := 16
const APPLY := 32
const CALM := 64       ## Held.
const DROP := 128
const FORM := 256      ## Aswang player: change shape, next face, howl, cut the power.
const FACE := 512
const HOWL := 1024
const CUT := 2048
const EDGES := LIGHT | USE | APPLY | DROP | FORM | FACE | HOWL | CUT
const NONE := 255
const SIZE := 8

var move := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var buttons := 0
var slot := 0
var target := NONE

func has(bit: int) -> bool:
	return buttons & bit != 0

func pack() -> PackedByteArray:
	var b := PackedByteArray()
	b.resize(SIZE)
	b.encode_u16(0, buttons)
	b.encode_u16(2, int(round(fposmod(yaw, TAU) / TAU * 65536.0)) & 0xffff)
	b.encode_s16(4, clampi(int(round(pitch / PI * 65534.0)), -32767, 32767))
	b[6] = (int(signf(move.x)) + 1) * 3 + int(signf(move.y)) + 1 | clampi(slot, 0, 15) << 4
	b[7] = target
	return b

## Accepts anything a peer may send. Returns null when it is not a command.
static func unpack(b: PackedByteArray) -> Cmd:
	if b.size() != SIZE:
		return null
	var c := Cmd.new()
	c.buttons = b.decode_u16(0) & 0x0fff
	c.yaw = b.decode_u16(2) / 65536.0 * TAU
	c.pitch = clampf(b.decode_s16(4) / 65534.0 * PI, -1.5, 1.5)
	var m := mini(b[6] & 15, 8)
	c.move = Vector2(m / 3 - 1, m % 3 - 1).normalized()
	c.slot = b[6] >> 4
	c.target = b[7]
	return c

## The same input a tick later, when no new packet came: held keys stay, presses do not repeat.
static func repeat(b: PackedByteArray) -> PackedByteArray:
	var out := b.duplicate()
	out.encode_u16(0, b.decode_u16(0) & ~EDGES)
	return out
