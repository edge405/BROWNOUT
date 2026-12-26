class_name Field
extends TownMap
## The barangay as a battlefield. Same walls as the legacy map, except the counter can be climbed at the window,
## and paths bend around barricades and around ground the pack has learned to fear.

const LAMP := Vector2(0.0, 2.75)
const SILL := Rect2(-1.15, -0.55, 2.3, 1.15)        ## The counter at the window: climbed, slowly.
const BENCH := Vector2(2.55, 5.95)
const FRONT := Vector2(0.0, -2.2)
const BACK := Vector2(4.6, 6.0)
const PLAZA := Vector2(-1.0, -26.5)
const NESTS: Array[Dictionary] = [
	{id = "balete", at = Vector2(-23.2, -22.6)},
	{id = "bahay", at = Vector2(18.2, 19.4)},
	{id = "sagingan", at = Vector2(-22.6, 21.2)},
	{id = "sulok", at = Vector2(29.0, -30.0)},
	{id = "plasa", at = Vector2(2.0, -30.6)},
	{id = "silangan", at = Vector2(24.0, -6.0)},
	{id = "kanluran", at = Vector2(-29.0, 0.0)},
	{id = "timog", at = Vector2(-3.0, 21.6)},
]

static var _field: Field

var barricades := {}               ## Build id to its Rect2.
var _dread := {}                   ## Cell to added path cost, for traps that have been noticed.

static func take() -> Field:
	if not _field:
		_field = Field.new()
	_field.clear()
	return _field

static func drop() -> void:
	_field = null

func clear() -> void:
	for id: int in barricades.keys():
		barricade(id, Rect2(), false)
	for c: Vector2i in _dread.keys():
		_nav.set_point_weight_scale(c, 1.0)
	_dread.clear()

func _store() -> void:
	super()
	# Swap the counter for two halves with a gap to climb through.
	for i in range(walls.size() - 1, -1, -1):
		if walls[i] == Rect2(-3.2, -0.40, 6.4, 0.97):
			walls[i] = Rect2(-3.2, -0.40, 2.0, 0.97)
	_wall(Rect2(1.2, -0.40, 2.0, 0.97), false)

static func on_sill(p: Vector2) -> bool:
	return SILL.has_point(p)

func _weigh(r: Rect2, by: float) -> void:
	var a := ((r.position - BOUNDS.position) / CELL).floor()
	var b := ((r.end - BOUNDS.position) / CELL).floor()
	for x in range(int(a.x), int(b.x) + 1):
		for y in range(int(a.y), int(b.y) + 1):
			var c := Vector2i(x, y)
			if _nav.is_in_boundsv(c):
				_dread[c] = maxf(0.0, float(_dread.get(c, 0.0)) + by)
				_nav.set_point_weight_scale(c, 1.0 + _dread[c])

func barricade(id: int, r: Rect2, up: bool) -> void:
	if up:
		barricades[id] = r
		_weigh(r.grow(0.3), 16.0)
	elif barricades.has(id):
		_weigh((barricades[id] as Rect2).grow(0.3), -16.0)
		barricades.erase(id)

func fears() -> Dictionary:
	return _dread

## Puts every barricade and every feared place back as another field had them.
func recall(walls_: Dictionary, dread: Dictionary) -> void:
	clear()
	for id: Variant in walls_:
		if id is int and walls_[id] is Rect2:
			barricades[id] = walls_[id]
	for c: Variant in dread:
		if c is Vector2i and dread[c] is float and _nav.is_in_boundsv(c):
			_dread[c] = dread[c]
			_nav.set_point_weight_scale(c, 1.0 + maxf(0.0, dread[c]))

## The pack remembers where it bled.
func fear(at: Vector2, by := 3.0) -> void:
	_weigh(Rect2(at - Vector2.ONE * 0.9, Vector2.ONE * 1.8), by)

func _clear_walk(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 0.2) + 1
	for i in n + 1:
		var c := Vector2i(((a.lerp(b, float(i) / n) - BOUNDS.position) / CELL).floor())
		if _nav.is_point_solid(c) or _nav.get_point_weight_scale(c) > 1.5:
			return false
	return true

func blocking() -> Array:
	return barricades.values()

## Nearest open ground to `p`.
func near(p: Vector2) -> Vector2:
	return _nav.get_point_position(_cell(p))

func reachable(a: Vector2, b: Vector2) -> bool:
	return _nav.get_id_path(_cell(a), _cell(b)).size() > 0
