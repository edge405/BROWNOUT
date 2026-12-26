extends Node
## Autoload "Sfx". Plays named sounds from assets/audio, flat or placed in the world.

const LOOPS := ["rain_roof", "rain_street", "generator", "breath", "drone", "frogs", "radio", "wind", "chase", "heart_loop", "crickets", "dasal", "santelmo", "videoke", "tv", "tambol", "kulintang", "fire_loop"]
const VOICES := 20

var _bank := {}
var _flat: Array[AudioStreamPlayer] = []
var _placed: Array[AudioStreamPlayer3D] = []
var _loops := {}
var occluder := Callable()  ## func(from: Vector3) -> bool, true when a wall stands between a sound and the ear.
var _echo := AudioEffectReverb.new()
var _indoors := -1
var played := {}     ## Name -> count. Lets tests check that a cue was issued.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# Placed sounds share the air of wherever the player stands; Muffled ones arrive through a wall first.
	for bus: Array in [["Air", "Sfx"], ["Muffled", "Air"]]:
		if AudioServer.get_bus_index(bus[0]) < 0:
			AudioServer.add_bus()
			var i := AudioServer.bus_count - 1
			AudioServer.set_bus_name(i, bus[0])
			AudioServer.set_bus_send(i, bus[1])
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Air"), _echo)
	var wall := AudioEffectLowPassFilter.new()
	wall.cutoff_hz = 760.0
	wall.resonance = 0.4
	AudioServer.add_bus_effect(AudioServer.get_bus_index("Muffled"), wall)
	air(false)
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_flat.append(p)
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Air"
		p.unit_size = 4.0
		p.max_db = 3.0
		p.attenuation_filter_cutoff_hz = 9000.0
		add_child(p)
		_placed.append(p)

func stream(id: String) -> AudioStreamWAV:
	if not _bank.has(id):
		var s: AudioStreamWAV = load("res://assets/audio/%s.wav" % id)
		if id in LOOPS:
			s = s.duplicate()
			s.loop_mode = AudioStreamWAV.LOOP_FORWARD
			s.loop_begin = 0
			s.loop_end = int(s.get_length() * s.mix_rate)
		_bank[id] = s
	return _bank[id]

func play(id: String, db := 0.0, pitch := 1.0) -> void:
	played[id] = int(played.get(id, 0)) + 1
	var p := _free_voice(_flat)
	p.stream = stream(id)
	p.volume_db = db
	p.pitch_scale = pitch
	p.play()

func at(id: String, where: Vector3, db := 0.0, pitch := 1.0) -> void:
	played[id] = int(played.get(id, 0)) + 1
	var p := _free_voice(_placed)
	p.stream = stream(id)
	p.global_position = where
	p.volume_db = db
	p.bus = "Muffled" if occluder.is_valid() and occluder.call(where) else "Air"
	p.pitch_scale = pitch
	p.play()

## Small room of boards and iron, or a wet lane between block walls.
func air(indoors: bool) -> void:
	if _indoors == int(indoors):
		return
	_indoors = int(indoors)
	_echo.room_size = 0.22 if indoors else 0.62
	_echo.damping = 0.75 if indoors else 0.55
	_echo.predelay_msec = 12.0 if indoors else 65.0
	_echo.wet = 0.10 if indoors else 0.13
	_echo.dry = 1.0
	_echo.hipass = 0.15

func any(prefix: String, count: int, where: Variant = null, db := 0.0) -> void:
	var id := prefix + str(randi_range(1, count))
	if where is Vector3:
		at(id, where, db, randf_range(0.93, 1.07))
	else:
		play(id, db, randf_range(0.93, 1.07))

func _free_voice(pool: Array) -> Node:
	for p: Node in pool:
		if not p.playing:
			return p
	var first: Node = pool.pop_front()
	pool.append(first)
	return first

## Starts, moves or fades a loop. db below -55 stops it.
func loop(id: String, db: float, where: Variant = null, bus := "Sfx") -> void:
	if not _loops.has(id):
		if db <= -55.0:
			return
		var p: Node = AudioStreamPlayer3D.new() if where is Vector3 else AudioStreamPlayer.new()
		p.stream = stream(id)
		p.bus = "Air" if where is Vector3 and bus == "Sfx" else bus
		p.volume_db = -60.0
		if p is AudioStreamPlayer3D:
			p.unit_size = 4.0
		add_child(p)
		p.play()
		_loops[id] = {player = p, want = db}
	_loops[id].want = db
	if where is Vector3:
		_loops[id].player.global_position = where

func hush() -> void:
	for id: String in _loops:
		_loops[id].want = -60.0
	for p in _placed + _flat:
		p.stop()

func _process(delta: float) -> void:
	for id: String in _loops.keys():
		var l: Dictionary = _loops[id]
		var p: Node = l.player
		p.volume_db = lerpf(p.volume_db, l.want, 1.0 - exp(-3.5 * delta))
		if l.want <= -55.0 and p.volume_db < -52.0:
			p.queue_free()
			_loops.erase(id)
