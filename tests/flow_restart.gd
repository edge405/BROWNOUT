extends Node
## Nights begun and dropped over and over leave nothing behind: no nodes, orphans, objects or creeping memory.

var bad := 0
var checks := 0

func ok(yes: bool, what: String) -> void:
	checks += 1
	if not yes:
		bad += 1
		print("FAILED: ", what)

func count() -> Array:
	return [Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.MEMORY_STATIC) / 1048576.0]

func town(i: int) -> void:
	var run := TownRun.begin("town", 5 + i)
	run.night = i % 6
	var s := LocalSession.new(run)
	var n := TownNight.new(s, run, s.sim.config)
	add_child(n)
	for f in 40:
		await get_tree().process_frame
	n.free()

func window(i: int) -> void:
	var run := RunState.begin("story", 5 + i)
	run.night = i % 5
	var n := Night.new(run)
	add_child(n)
	for f in 40:
		await get_tree().process_frame
	n.free()

func _ready() -> void:
	for kind: Callable in [town, window]:
		var name := String(kind.get_method())
		# Once round every night fills the caches that are meant to stay.
		for i in 6:
			await kind.call(i)
		for f in 20:
			await get_tree().process_frame
		var a := count()
		for i in 12:
			await kind.call(i)
		for f in 20:
			await get_tree().process_frame
		var b := count()
		ok(b[0] - a[0] <= 4, "%s: nodes %d to %d" % [name, a[0], b[0]])
		ok(b[1] <= a[1], "%s: orphans %d to %d" % [name, a[1], b[1]])
		ok(b[2] - a[2] < 60, "%s: objects %d to %d" % [name, a[2], b[2]])
		ok(b[3] - a[3] < 6.0, "%s: memory %.1f to %.1f MB" % [name, a[3], b[3]])
		print("INFO %s after 12 more nights: nodes %+d, orphans %+d, objects %+d, memory %+.1f MB" % [name, b[0] - a[0], b[1] - a[1], b[2] - a[2], b[3] - a[3]])
	print("%s flow_restart: %d checks, %d failed" % ["PASS" if bad == 0 else "FAIL", checks, bad])
	get_tree().quit(1 if bad else 0)
