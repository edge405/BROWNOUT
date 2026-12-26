class_name NetBot
extends RefCounted
## Plays the visiting seat from snapshots alone, as a person at that machine would have to.
var c := Cmd.new(); var path := PackedVector2Array(); var at := 0; var goal := Vector2.INF; var press := 0.0; var replan := 0.0
func think(s: Dictionary, own: Vector2) -> Cmd:
	c.buttons = 0; c.move = Vector2.ZERO; c.target = Cmd.NONE; press -= TownSim.TICK; replan -= TownSim.TICK
	if s.me.get("hunter", false): _hunt(s, own)
	elif s.me.down <= 0.0: _keep(s, own)
	return c
func tap(bit: int, target := Cmd.NONE) -> void:
	if press <= 0.0: c.buttons |= bit; c.target = target; press = 0.4
func face(own: Vector2, p: Vector3) -> void:
	var d := (p - Vector3(own.x, 1.56, own.y)).normalized(); c.yaw = atan2(-d.x, -d.z); c.pitch = asin(clampf(d.y, -1, 1))
func go(s: Dictionary, own: Vector2, to: Vector2) -> bool:
	if own.distance_to(to) < 0.5: return true
	if goal.distance_to(to) > 1.0 and replan <= 0.0 or path.is_empty(): goal = to; path = TownMap.shared().path(own, to); at = 1 if path.size() > 1 else 0; replan = 0.6
	if path.is_empty(): return true
	if own.distance_to(path[at]) < 0.4: at += 1
	if at >= path.size(): path = PackedVector2Array(); return true
	var d := path[at] - own; c.yaw = atan2(-d.x, -d.y); c.pitch = 0.0; c.move = Vector2(0, -1)
	for i in s.doors.size():
		var m := (TownMap.DOORS[i].rect as Rect2).get_center()
		if not s.doors[i] & 1 and own.distance_to(m) < 1.4: face(own, Vector3(m.x, 1.05, m.y)); tap(Cmd.USE, TownMap.shared().by_key["door:%d" % i]); return false
	return false
func _keep(s: Dictionary, own: Vector2) -> void:
	for t in Snapshot.moving_targets(s):
		if t.kind == "mate":
			if go(s, own, Vector2(t.at.x, t.at.z)) or own.distance_to(Vector2(t.at.x, t.at.z)) < 1.8: face(own, t.at); tap(Cmd.USE, t.id)
			return
	if not s.me.light: tap(Cmd.LIGHT)
	var best := -1; var near := 1e9
	for i: int in s.sites:
		var p: Vector3 = TownMap.SITES[i]; var d := own.distance_to(Vector2(p.x, p.z))
		if d < near: near = d; best = i
	if best < 0: go(s, own, TownMap.WAKE); return
	var p: Vector3 = TownMap.SITES[best]
	if near < 1.6: face(own, p + Vector3(0, 0.1, 0)); tap(Cmd.USE, TownMap.shared().by_key["site:%d" % best])
	else: go(s, own, Vector2(p.x, p.z))
var plan := ""; var patience := 0.0; var dice := RandomNumberGenerator.new()
func shape(s: Dictionary, form: String) -> bool:
	if s.me.form == form: return true
	c.slot = AswangPlayer.FORMS.find(form); tap(Cmd.FORM); return false
func _hunt(s: Dictionary, own: Vector2) -> void:
	patience -= TownSim.TICK; var door := TownMap.WINDOW_OUT; var me: Dictionary = s.me
	if me.window: return
	var to := Vector2(s.players[0][3], s.players[0][4]) if not s.players.is_empty() else Vector2.INF
	var inside := to != Vector2.INF and TownMap.in_store(to); var here := TownMap.in_store(own)
	if patience <= 0.0:
		patience = 22.0; plan = ["face", "leap", "leap"][dice.randi_range(0, 2)] if inside or to == Vector2.INF else "leap"
		if me.form == "tao" and plan != "face": shape(s, "anino")
	if to != Vector2.INF and own.distance_to(to) < 3.0: plan = "leap"
	if plan == "face":
		if me.lakas < 40.0 and me.form != "tao": go(s, own, door + Vector2(6, -4)); return
		if me.form != "tao" and own.distance_to(door) > 6.0: c.buttons |= Cmd.RUN; go(s, own, door + Vector2(3.5, -3.0)); return
		if not shape(s, "tao"): return
		if go(s, own, door) or own.distance_to(door) < 1.2: tap(Cmd.USE)
		return
	if me.lakas < 46.0 and me.form != "aso" and not here: go(s, own, (to if to != Vector2.INF else door) + Vector2(7, -5)); return   # Gather strength out of reach.
	if me.lakas > 60.0 or me.form == "aso" and me.lakas > 45.0: c.buttons |= Cmd.RUN
	if to != Vector2.INF and own.distance_to(to) < 2.3:
		if shape(s, "aso") and me.pounce <= 0.0: face(own, Vector3(to.x, 1.0, to.y)); tap(Cmd.USE)
		return
	if (inside or to == Vector2.INF) and not here:
		if go(s, own, door) or own.distance_to(door) < 1.3:
			if shape(s, "aso"): tap(Cmd.USE)
		return
	go(s, own, to if to != Vector2.INF else TownMap.WAKE)
