extends Node
## Autoload "Sfx". Plays named sounds from assets/audio, flat or placed in the world.

const LOOPS := ["rain_roof", "rain_street", "generator", "breath", "drone", "frogs", "radio", "wind", "chase", "heart_loop", "crickets", "dasal", "santelmo"]
const VOICES := 20

var _bank := {}
var _flat: Array[AudioStreamPlayer] = []
var _placed: Array[AudioStreamPlayer3D] = []
var _loops := {}
var played := {}     ## Name -> count. Lets tests check that a cue was issued.

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 10:
		var p := AudioStreamPlayer.new()
		p.bus = "Sfx"
		add_child(p)
		_flat.append(p)
	for i in VOICES:
		var p := AudioStreamPlayer3D.new()
		p.bus = "Sfx"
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
	p.pitch_scale = pitch
	p.play()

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
		p.bus = bus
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
