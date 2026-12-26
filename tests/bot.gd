extends Node
## Shared helpers for behaviour tests. Everything the player does goes through input events.
var checks := 0
var failed := 0
var night: Night
var suite := ""
var _downs := {}

func _ready() -> void:
	suite = (get_script() as Script).resource_path.get_file().get_basename()
	process_mode = Node.PROCESS_MODE_ALWAYS
	_go.call_deferred()
func _go() -> void:
	seed(5)
	await run()
	for a: String in _downs.keys(): release(a)
	if night: night.free(); night = null
	Sfx.hush()
	await frames(3)
	print("%s %s: %d checks, %d failed" % ["PASS" if failed == 0 else "FAIL", suite, checks, failed])
	get_tree().quit(1 if failed else 0)
func run() -> void: pass
func ok(v: bool, what: String) -> void:
	checks += 1
	if not v:
		failed += 1
		printerr("FAILED: ", what)
func info(t: String) -> void: print("INFO ", t)
func frames(n: int) -> void:
	for i in n: await get_tree().physics_frame
	await get_tree().process_frame
func wait(s: float) -> void: await frames(int(ceil(s * 60.0)))
func until(c: Callable, limit := 20.0) -> bool:
	var n := int(limit * 60.0)
	while n > 0:
		if c.call(): return true
		n -= 1
		await get_tree().process_frame
	return false
func _key(action: String, down: bool) -> void:
	var src: InputEventKey
	for e in InputMap.action_get_events(action):
		if e is InputEventKey: src = e; break
	var k := InputEventKey.new()
	k.physical_keycode = src.physical_keycode; k.keycode = src.physical_keycode; k.pressed = down
	Input.parse_input_event(k); Input.flush_buffered_events()
func hold(action: String) -> void: _downs[action] = true; _key(action, true)
func release(action: String) -> void: _downs.erase(action); _key(action, false)
func tap(action: String) -> void:
	_key(action, true); await frames(1); _key(action, false); await frames(1)
func refuse() -> void:
	hold("refuse"); await wait(0.55); release("refuse"); await frames(2)
func start(n := 1, mode := "story", s := 7, mods: Array = []) -> void:
	if night: night.free()
	var r := RunState.begin(mode, s, mods); r.night = n
	night = Night.new(r); add_child(night); night.window.timer = 1.0e9; night.roof.brain.enabled = false; night._inbox = []
	await frames(3)
func visit(person := "berto", tell := "", order := ["kape"], extra := {}) -> void:
	var v := Visit.new(); v.person = person; v.tell = tell; v.order.assign(order); v.index = night.window.index; night.window.index += 1
	for k: String in extra: v.set(k, extra[k])
	night.window._call(v)
	await until(func() -> bool: return night.window.phase == WindowService.Phase.WAITING, 5.0); await frames(2)
## Walks with real movement keys until within `near` metres.
func walk(to: Vector3, near := 0.12, limit := 9.0) -> bool:
	var p := night.player
	hold("forward")
	var good := await until(func() -> bool:
		var d := to - p.global_position; d.y = 0.0
		p._yaw = atan2(-d.x, -d.z)
		return d.length() < near, limit)
	release("forward"); await frames(8)
	return good
func face(at: Vector3) -> void: night.player.look_toward(at); await frames(2)
func spot(id: String) -> Vector3:
	var at: Vector3 = night.store.stock.points[id]
	return [Vector3(-1.75, 0, at.z), Vector3(at.x, 0, 3.55), Vector3(1.75, 0, at.z)][Store.BAYS[id][0]]
func fetch(id: String) -> void:
	await walk(spot(id)); await face(night.store.stock.points[id]); await tap("use")
func to_window() -> void: await walk(Vector3(0, 0, 1.15)); await face(WindowService.FACE)
