class_name RoofWatch
extends Node
## Connects TiktikBrain to its sounds, the roof gaps and the thing itself.

const TELL_ANGLE := 11.0

var night: Night
var brain: TiktikBrain
var body: TiktikBody
var pulse := 0.0            ## Visual twin of the last tick, 0..1.
var _tick_in := 1.0
var _catching := -1.0
var _hid := false

func setup(n: Night) -> void:
	night = n
	brain = TiktikBrain.new(hash([night.run.run_seed, night.run.night]))
	brain.start(night.config.tiktik, night.config.corner)

func busy() -> bool:
	return brain.state == TiktikBrain.State.INSIDE or _catching >= 0.0

func gap_aimed() -> int:
	var eye := night.player.camera.global_position
	for i in Store.GAPS.size():
		if eye.distance_to(Store.GAPS[i]) < 6.0 and eye.z < Store.ROOM_Z and night.player.aims_at(Store.GAPS[i], TELL_ANGLE):
			return i
	return -1

## Salt in hand: throw it if the thing is inside, otherwise lay it under the nearest gap.
func use_salt() -> bool:
	if brain.state == TiktikBrain.State.INSIDE and body:
		if body.global_position.distance_to(night.player.global_position) > 4.5:
			return false
		brain.throw_salt()
		Sfx.at("salt", body.global_position, 2.0)
		Sfx.at("screech", body.global_position, -3.0)
		_warded("asin")
		_remove_body()
		return true
	var here := Vector2(night.player.global_position.x, night.player.global_position.z)
	for i in Store.GAPS.size():
		if here.distance_to(Vector2(Store.GAPS[i].x, Store.GAPS[i].z)) < 1.15 and brain.salt[i] == 0:
			brain.salt[i] = 2 if night.run.has("bigkis") else 1
			night.store.gaps[i].set_salt(brain.salt[i])
			Sfx.at("salt", night.player.global_position)
			return true
	night.hint("Tumapat sa butas ng bubong.", "Stand below a hole in the roof to lay salt.")
	return false

func _warded(how: String) -> void:
	night.points(night.run.add("warded", {how = how}), "TIKTIK")
	night.tally.warded += 1
	if how == "asin":
		Profile.unlock("asin")

func _process(delta: float) -> void:
	pulse = maxf(0.0, pulse - delta * 3.0)
	if _catching >= 0.0:
		_catch(delta)
		return
	var p := night.player
	var gaze := gap_aimed()
	var noise := 1.0
	if night.power.model.running:
		noise += 0.25 if night.run.has("langis") else 0.5
	if p.running() and not p.quiet_steps:
		noise += 0.25
	if night.ending:
		return
	for e in brain.tick(delta, gaze if night.power.model.lit() else -1, noise, p.under_counter(), gaze):
		_event(e)
	if brain.ticking():
		_tick_in -= delta
		if _tick_in <= 0.0:
			_tick_in = lerpf(1.25, 0.85, brain.progress)
			pulse = brain.loudness()
			Sfx.at("tik", Store.GAPS[brain.gap] + Vector3(0, 1.0, 0), lerpf(5.0, -17.0, brain.progress), lerpf(1.0, 0.88, brain.progress))
	var near := brain.state == TiktikBrain.State.CORNER
	Sfx.loop("breath", -7.0 if near else (-2.0 if busy() else -60.0), Store.GAPS[brain.gap] if not body else body.global_position)
	if body:
		_drive_body(delta)

func _event(e: String) -> void:
	var gap := night.store.gaps[brain.gap]
	match e:
		"corner":
			gap.appear(true)
			Sfx.at("crawl", gap.global_position, 2.0, 0.8)
		"burned":
			gap.appear(false)
			Sfx.at("screech", gap.global_position + Vector3.UP, -4.0, 1.1)
			_warded("ilaw")
		"salted":
			gap.set_salt(brain.salt[brain.gap])
			Sfx.at("salt", gap.global_position)
			Sfx.at("screech", gap.global_position + Vector3.UP, -8.0, 1.25)
			_warded("asin")
		"dropped":
			gap.appear(false)
			night.power.knock_out()
			night.player.shake = 1.0
			Sfx.at("drop", gap.global_position)
			body = TiktikBody.new()
			night.add_child(body)
			body.look_at_node = null
			body.drop_at(gap.global_position)
			night.alert("MAGTAGO!", "Get under the counter. Hold C.", 4.0)
			_hid = false
		"lost_you":
			Profile.unlock("walang_hinga")
			_remove_body()
			night.hint("Umalis na.", "It gave up. For now.")
		"caught":
			_catching = 1.5
			night.player.active = false
			Sfx.play("screech", 0.0)
			Sfx.play("sting", -3.0)

func _drive_body(delta: float) -> void:
	if not brain.hunting():
		body.speed = 0.35
		body.goal = body.global_position.move_toward(Vector3(0, 0, 2.4), delta)
		return
	# Patrol along the open side of the counter, pausing to listen.
	var t := 1.0 - brain.timer / TiktikBrain.HUNT
	var from := signf(body.global_position.x) if not _hid else 0.0
	_hid = true
	if from != 0.0:
		body.set_meta("from", from)
	var side: float = body.get_meta("from", 1.0)
	body.speed = 1.15 if t < 0.35 or t > 0.60 else 0.15
	body.goal = Vector3(side * lerpf(0.9, -2.3, smoothstep(0.1, 1.0, t)), 0, 1.35)
	body.look_at_node = night.player.camera if t > 0.35 and t < 0.6 else null

func _catch(delta: float) -> void:
	_catching -= delta
	var cam := night.player.camera
	if body:
		var ahead := cam.global_transform * Vector3(0, 0, -0.62)
		body.speed = 0.0
		body.look_at_node = cam
		body.rotation.y = lerp_angle(body.rotation.y, atan2(cam.global_position.x - body.global_position.x, cam.global_position.z - body.global_position.z), 0.3)
		var face := body.face_node().global_position - body.global_position
		body.global_position = body.global_position.lerp(ahead - face - Vector3(0, 0.12, 0), 1.0 - exp(-9.0 * delta))
	night.player.shake = 1.0
	if _catching < 0.0:
		_remove_body()
		night.player.active = true
		night.harm("tiktik", "Mahinang tiktik, malapit na.", "Faint ticking means it is close. Light the gap, lay salt, or hide.")

func _remove_body() -> void:
	if body:
		body.queue_free()
		body = null
	night.power.flicker(0.4)
