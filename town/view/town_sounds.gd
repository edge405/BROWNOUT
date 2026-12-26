class_name TownSounds
extends Node
## Turns what the simulation says happened into sound. Placed sounds use the event's own position.

## event: [sound, volume, height, variants]. Height -1 plays it flat, in the head.
const TABLE := {
	take = ["pack", -7.0, -1.0, 0], putdown = ["putdown", -7.0, -1.0, 0], no = ["ui", -10.0, -1.0, 0], need = ["ui", -8.0, -1.0, 0], no_power = ["ui", -8.0, -1.0, 0], no_use = ["ui", -10.0, -1.0, 0], no_door = ["ui", -10.0, -1.0, 0],
	click = ["click", -6.0, -1.0, 0], battery_in = ["click", -2.0, -1.0, 0], battery_dead = ["click", -2.0, -1.0, 0], knock = ["knock", -4.0, 1.4, 0], knock_home = ["knock", -3.0, 1.2, 0], coins = ["coins", -3.0, 1.0, 0],
	handed = ["pack", -4.0, 1.1, 0], knuckles = ["knuckles", 0.0, 1.2, 0], window_attack = ["screech", -3.0, 1.4, 0], shutter_down = ["shutter_down", 2.0, 1.6, 0], shutter_up = ["shutter_up", 0.0, 1.6, 0],
	shutter_breaks = ["splinter", 3.0, 1.4, 0], pound = ["pound", 2.0, 1.2, 3], door_open = ["door_open", -4.0, 1.0, 0], door_shut = ["door_shut", -3.0, 1.0, 0], door_breaks = ["splinter", 4.0, 1.0, 0],
	bar = ["hammer", -1.0, 1.0, 0], unbar = ["creak", -3.0, 1.0, 0], cord_grab = ["cord", -8.0, 0.6, 0], cord_slip = ["cord_slip", -2.0, 0.6, 0], cord_catch = ["cord", 0.0, 0.6, 0], cord_start = ["gen_start", 2.0, 0.6, 0],
	gen_stop = ["gen_stop", 1.0, 0.6, 0], refuel = ["drop", -12.0, 0.4, 0], grid_on = ["fuse_in", 3.0, 2.0, 0], fuse_blows = ["fuse_blow", 6.0, 4.0, 0], church_bell = ["church_bell", 9.0, 4.6, 0],
	cam_breaks = ["static", 0.0, 3.0, 0], cam_fixed = ["click", 0.0, 1.5, 0], note = ["paper", -2.0, -1.0, 0], delivered = ["coins", -4.0, 1.1, 0], gift = ["chime", -8.0, -1.0, 0], rite = ["paper", -4.0, -1.0, 0],
	delivery = ["sms", -9.0, -1.0, 0], delivery_late = ["sms", -9.0, -1.0, 0], folk_scream = ["scream_far", 2.0, 1.4, 0], folk_taken = ["scream_far", 6.0, 1.4, 0], salt = ["salt", -2.0, -1.0, 0], salted = ["hiss", 2.0, 0.8, 0],
	candle = ["snuff", -8.0, 0.1, 0], whip = ["whip", 0.0, -1.0, 0], whip_hit = ["bark", 0.0, 0.8, 0], tool_breaks = ["splinter", -9.0, -1.0, 0], rustle = ["rustle", -4.0, 0.7, 0], rummage = ["rustle", 3.0, 0.7, 0],
	sniff = ["sniff", 4.0, 0.7, 0], howl = ["howl", 5.0, 0.8, 0], stalk_broken = ["growl", 2.0, 0.8, 2], climbs_in = ["thud", 3.0, 0.9, 0], lure = ["whisper", 2.0, 1.4, 0], lure_sprung = ["screech", 1.0, 1.3, 0], shift = ["cloth", 2.0, 1.0, 0],
	weep = ["weep", 1.0, 1.4, 0], rosa_rests = ["hum", 0.0, 1.4, 0], rosa_fades = ["snuff", 0.0, 1.4, 0], creak = ["leaves", 0.0, 4.0, 0], kapre_stirs = ["kapre_rumble", 0.0, 4.0, 0], kapre_warns = ["kapre_rumble", 6.0, 4.0, 0],
	kapre_gift = ["kapre_laugh", 3.0, 4.0, 0], kapre_helps = ["kapre_laugh", 6.0, 4.0, 0], ligaw = ["leaves", 2.0, -1.0, 0], wrong_turn = ["leaves", 0.0, -1.0, 0], stomp = ["hoof", 6.0, 0.2, 2], tikbalang_beaten = ["chime", -6.0, -1.0, 0],
	tiktik_calls = ["screech", 2.0, 4.0, 0], tiktik_burned = ["flutter", 4.0, 4.5, 0], sever = ["shriek", -4.0, 2.0, 0], shriek = ["shriek", 6.0, 4.5, 0], shriek_far = ["shriek", 2.0, 6.0, 0], swoop = ["swoop", 4.0, 1.2, 0],
	legs_salted = ["hiss", 4.0, 0.8, 0], roof_scratch = ["crawl", 7.0, 3.5, 0], driven_off = ["shriek", 0.0, 4.0, 0], tabi = ["tabi", -8.0, -1.0, 0], shirt = ["cloth", -4.0, -1.0, 0], winded = ["gasp", -4.0, -1.0, 0],
	prusisyon = ["church_bell", -6.0, 3.0, 0], napansin = ["whisper", 0.0, -1.0, 0], inagaw = ["power_out", 0.0, -1.0, 0], santelmo = ["whisper", -4.0, 1.0, 0], santelmo_flees = ["fuse_blow", 0.0, 1.2, 0], santelmo_out = ["snuff", 0.0, 1.0, 0],
	caught = ["sting", 0.0, -1.0, 0], wake = ["gasp", -2.0, -1.0, 0], revived = ["chime", -6.0, -1.0, 0],
}
## Sounds that travel: unit size multiplied, so they are heard across the barangay.
const FAR := ["howl", "church_bell", "shriek", "shriek_far", "fuse_blows", "folk_taken", "folk_scream", "delivery", "grid_on", "weep", "sever", "rosa_rests", "roof_scratch", "prusisyon", "santelmo", "santelmo_flees"]

var wind := 0.0              ## Decibels, from the weather.
var wet := 0.0
var _hush := 0.0

func hear(e: Dictionary, eye: Vector3) -> void:
	if not TABLE.has(e.k):
		return
	var row: Array = TABLE[e.k]
	var id: String = row[0]
	if row[3] > 0:
		id += str(randi_range(1, row[3]))
	if row[2] < 0.0:
		Sfx.play(id, row[1], randf_range(0.97, 1.03))
		return
	var at := Vector3(e.x, row[2], e.z)
	if e.k in FAR:
		# Pull distant cries closer so direction stays readable in the rain.
		at = eye + (at - eye).limit_length(13.0)
	Sfx.at(id, at, row[1], randf_range(0.97, 1.03))

## 0 when the night is ordinary, 1 when something that hunts is close.
static func hush(s: Dictionary, own: Vector2) -> float:
	var near := 0.0
	for b: Array in s.beings:
		if not b[0] in ["kapre", "tiktik", "half"] and b[5] != "lure":
			near = maxf(near, smoothstep(27.0, 13.0, Vector2(b[1], b[2]).distance_to(own)))
	return near

## Weather, engine and fear, by place.
func ambience(s: Dictionary, own: Vector2, ending: bool) -> void:
	var me: Dictionary = s.me
	var inside := TownMap.shared().roofed(own)
	Sfx.air(inside)
	Sfx.loop("rain_roof", (0.0 if inside else -9.0) + wet if not ending else -20.0)
	Sfx.loop("rain_street", (-9.0 if inside else -2.0) + wet if not ending else -20.0)
	Sfx.loop("wind", (-22.0 if inside else -13.0) + wind)
	Sfx.loop("drone", -21.0, null, "Music")
	# Frogs stop for whatever hunts. It is the earliest warning there is.
	_hush = lerpf(_hush, hush(s, own), 0.03)
	Sfx.loop("frogs", lerpf(-15.0, -52.0, _hush), Vector3(-20, 0, 14))
	Sfx.loop("crickets", lerpf(-27.0, -60.0, _hush) if not inside else -60.0, Vector3(16, 0, 18))
	Sfx.loop("radio", -10.0 if s.lit and not ending else -60.0, Vector3(2.55, 1.10, 0.42), "Music")
	Sfx.loop("generator", 2.0 if s.gen[0] else -60.0, Vector3(2.55, 0.5, 7.5))
	Sfx.loop("chase", -6.0 if me.get("chased", false) and not ending else -60.0, null, "Music")
	var fear: float = maxf(me.get("seen", 0.0), 0.6 if me.hide >= 0 and me.get("chased", false) else 0.0)
	Sfx.loop("heart_loop", remap(clampf(fear, 0.25, 1.0), 0.25, 1.0, -24.0, -4.0) if fear > 0.25 and not ending else -60.0)
