class_name TiktikBrain
extends RefCounted
## The thing on the roof. Its ticking gets quieter as it gets closer, as the old people say.
## It learns: it prefers the gap you look at least, and light takes longer to scare it each time.

enum State { AWAY, STALK, CORNER, INSIDE }

const GAPS := 3
const GRACE := 4.5         ## Seconds to get under the counter after it drops in.
const HUNT := 6.0

var state := State.AWAY
var gap := 0
var progress := 0.0        ## 0 far and loud, 1 at the gap and silent.
var timer := 0.0
var looked: Array[float] = [0.0, 0.0, 0.0]
var salt: Array[int] = [0, 0, 0]
var burned := 0.0          ## Beam time on it so far.
var scare := 0.9           ## Beam time needed.
var approach := 40.0
var corner := 9.0
var enabled := false
var _rng := RandomNumberGenerator.new()

func _init(seed_value := 0) -> void:
	_rng.seed = hash([seed_value, "tiktik"])

func start(approach_seconds: float, corner_seconds: float) -> void:
	enabled = approach_seconds > 0.0
	approach = approach_seconds
	corner = corner_seconds
	_leave(0.5)

func ticking() -> bool:
	return enabled and state == State.STALK

## Audible level: inverse of closeness.
func loudness() -> float:
	return lerpf(1.0, 0.12, progress) if ticking() else 0.0

## beam_gap: gap under the flashlight or -1. noise: 1 quiet, more with generator or running.
func tick(delta: float, beam_gap: int, noise: float, hidden: bool, gaze_gap := -1) -> Array[String]:
	var ev: Array[String] = []
	if not enabled:
		return ev
	for g in GAPS:
		looked[g] = maxf(0.0, looked[g] - delta * 0.04)
	if beam_gap >= 0 or gaze_gap >= 0:
		looked[maxi(beam_gap, gaze_gap)] += delta
	match state:
		State.AWAY:
			timer -= delta * noise
			if timer <= 0.0:
				state = State.STALK
				progress = 0.0
				gap = _choose()
				ev.append("stalk")
		State.STALK:
			progress += delta * noise / approach
			if progress >= 1.0:
				progress = 1.0
				if salt[gap] > 0:
					salt[gap] -= 1
					_leave(1.0)
					ev.append("salted")
				else:
					state = State.CORNER
					timer = corner
					burned = 0.0
					ev.append("corner")
		State.CORNER:
			timer -= delta
			if beam_gap == gap:
				burned += delta
			if burned >= scare:
				scare = minf(scare + 0.2, 2.1)
				_leave(1.0)
				ev.append("burned")
			elif timer <= 0.0:
				state = State.INSIDE
				timer = GRACE + HUNT
				ev.append("dropped")
		State.INSIDE:
			timer -= delta
			if timer <= HUNT and not hidden:
				_leave(1.4)
				ev.append("caught")
			elif timer <= 0.0:
				_leave(1.2)
				ev.append("lost_you")
	return ev

func hunting() -> bool:
	return state == State.INSIDE and timer <= HUNT

func throw_salt() -> bool:
	if state != State.INSIDE:
		return false
	_leave(1.5)
	return true

func _leave(rest: float) -> void:
	state = State.AWAY
	progress = 0.0
	timer = approach * rest * _rng.randf_range(0.30, 0.55)

func _choose() -> int:
	var w: Array[float] = []
	var total := 0.0
	for g in GAPS:
		w.append(1.0 / (0.6 + looked[g]))
		total += w[g]
	var at := _rng.randf() * total
	for g in GAPS:
		at -= w[g]
		if at <= 0.0:
			return g
	return GAPS - 1
