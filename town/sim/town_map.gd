class_name TownMap
extends RefCounted
## The barangay as plain data: walls, roofs, doors, places. The simulation, the pathfinder and the
## 3D scene all read this one description. The store sits at the origin; north is -Z. 2D points are (x, z).

const BOUNDS := Rect2(-33, -35, 66, 60)
const CELL := 0.5
const FINE := 0.25
const BUCKET := 4.0

## Houses. `door` is where people come out. `open` houses have walls you can walk between.
const HOUSES: Array[Dictionary] = [
	{id = "berto", rect = Rect2(-14, 0.6, 5.6, 5.8), door = Vector2(-11, 0.1), face = -1, wall = "block", tint = "8d8a83"},
	{id = "nena", rect = Rect2(8.4, 0.6, 5.6, 5.8), door = Vector2(11, 0.1), face = -1, wall = "paint", tint = "8a6f5b"},
	{id = "dado", rect = Rect2(-25, 0.8, 7.5, 6.0), door = Vector2(-21, 0.3), face = -1, wall = "paint", tint = "66806f"},
	{id = "ising", rect = Rect2(17.5, 0.8, 7.5, 6.0), door = Vector2(21, 0.3), face = -1, wall = "block", tint = "928a7c"},
	{id = "tess", rect = Rect2(-17, -15, 6, 6), door = Vector2(-14, -8.5), face = 1, wall = "paint", tint = "9a7f86"},
	{id = "joy", rect = Rect2(4, -15, 6, 6), door = Vector2(7, -8.5), face = 1, wall = "paint", tint = "7f94a0"},
	{id = "boyet", rect = Rect2(14, -15, 6.5, 6), door = Vector2(17, -8.5), face = 1, wall = "block", tint = "85807a"},
	{id = "botika", rect = Rect2(-28, -15, 7, 6), door = Vector2(-24.5, -8.5), face = 1, wall = "block", tint = "7f8a8c", shop = true},
	{id = "barbero", rect = Rect2(24, -15, 6, 6), door = Vector2(27, -8.5), face = 1, wall = "paint", tint = "7a6a52", shop = true},
	{id = "kap", rect = Rect2(24.5, 12.5, 6.5, 7.5), door = Vector2(27, 12.0), face = -1, wall = "block", tint = "a08a5c"},
]
const HOME_OF := {"berto": 0, "nena": 1, "dado": 2, "ising": 3, "tess": 4, "joy": 5, "boyet": 6, "totoy": 6, "kap": 9}

## Buildings you can enter: outer rect, doorways [side, from, to], inner walls.
const HALLS: Array[Dictionary] = [
	{id = "hall", rect = Rect2(-7.5, -16, 8, 7), gaps = [["s", -4.1, -2.9], ["n", -1.6, -0.6]], inner = [], wall = "paint", tint = "7d8f6c", high = 3.1},
	{id = "chapel", rect = Rect2(13, -34, 10, 11), gaps = [["s", 17.1, 18.9], ["e", -31.0, -30.0]], inner = [], wall = "paint", tint = "b9b2a0", high = 4.6},
	{id = "mansion", rect = Rect2(9, 14, 12.5, 10), gaps = [["n", 12.4, 13.6], ["w", 20.5, 21.5]], inner = [Rect2(15.4, 14, 0.2, 3.6), Rect2(15.4, 19.0, 0.2, 5.0)], wall = "block", tint = "77726a", high = 3.6},
]
## Doors that open, close and can be barred. `rect` is the leaf when shut.
const DOORS: Array[Dictionary] = [
	{id = "back", rect = Rect2(1.45, 5.0, 0.95, 0.12), name = "pinto sa likod", en = "back door"},
	{id = "gate", rect = Rect2(3.47, 5.40, 0.10, 1.20), name = "tarangkahan", en = "yard gate"},
	{id = "hall", rect = Rect2(-4.1, -9.1, 1.2, 0.12), name = "pinto ng barangay hall", en = "barangay hall door"},
	{id = "chapel", rect = Rect2(17.1, -23.1, 1.8, 0.12), name = "pinto ng kapilya", en = "chapel door"},
	{id = "mansion", rect = Rect2(12.4, 14.0, 1.2, 0.12), name = "pinto ng lumang bahay", en = "old house door"},
]
const HIDES: Array[Dictionary] = [
	{at = Vector2(0.0, 0.45), out = Vector2(0.0, 1.25), kind = "counter", name = "ilalim ng counter", en = "under the counter"},
	{at = Vector2(0.55, 8.2), out = Vector2(1.2, 7.7), kind = "drum", name = "likod ng drum", en = "behind the drum"},
	{at = Vector2(-6.4, 4.6), out = Vector2(-6.4, 3.6), kind = "drum", name = "drum", en = "drum"},
	{at = Vector2(6.6, -2.0), out = Vector2(6.6, -3.2), kind = "tricycle", name = "traysikel", en = "tricycle"},
	{at = Vector2(-16.0, 5.4), out = Vector2(-16.0, 4.4), kind = "drum", name = "drum", en = "drum"},
	{at = Vector2(-6.7, -14.9), out = Vector2(-5.9, -14.2), kind = "cabinet", name = "aparador", en = "cabinet"},
	{at = Vector2(13.8, -29.0), out = Vector2(14.65, -28.3), kind = "cabinet", name = "kumpisalan", en = "confessional"},
	{at = Vector2(20.6, 22.9), out = Vector2(19.7, 22.2), kind = "cabinet", name = "aparador", en = "wardrobe"},
	{at = Vector2(10.0, 23.0), out = Vector2(10.9, 22.4), kind = "cabinet", name = "ilalim ng hagdan", en = "under the stairs"},
	{at = Vector2(-14.0, 17.0), out = Vector2(-13.2, 16.4), kind = "bush", name = "sagingan", en = "banana thicket"},
	{at = Vector2(-24.0, 20.0), out = Vector2(-23.2, 19.4), kind = "bush", name = "sagingan", en = "banana thicket"},
	{at = Vector2(-8.4, -30.5), out = Vector2(-7.5, -30.0), kind = "drum", name = "likod ng entablado", en = "behind the stage"},
	{at = Vector2(12.2, -11.0), out = Vector2(12.2, -12.2), kind = "drum", name = "drum", en = "drum"},
	{at = Vector2(26.0, -20.0), out = Vector2(25.2, -20.4), kind = "bush", name = "talahiban", en = "tall grass"},
]
const LAMPS: Array[Vector2] = [Vector2(-24, -1.5), Vector2(-12.4, -7.9), Vector2(3.0, -7.9), Vector2(14.8, -1.5), Vector2(22.4, -7.9), Vector2(-10.2, -20.4), Vector2(11.4, -21.0)]
const LAMP_REACH := 6.0
const TREES: Array[Vector2] = [Vector2(-20, -27), Vector2(10.0, -28.5), Vector2(-5.5, 16.5)]
const TREE_R := [1.5, 0.8, 0.9]
const TREE_SIDE := [1.0, 1.0, -1.0]     ## Which way the low limb points, along z.
const LEGS: Array[Vector2] = [Vector2(-27.5, 16.0), Vector2(23.0, 23.6), Vector2(-26.5, -31.5), Vector2(28.5, -30.0), Vector2(-14.5, -31.0), Vector2(19.8, 15.2)]
const CAMS: Array[Dictionary] = [
	{at = Vector3(-3.6, 3.2, -1.4), look = Vector3(-13, 0.6, -4.8), name = "CAM 1  KALSADA KANLURAN", fix = Vector2(-3.9, -1.7)},
	{at = Vector3(3.7, 3.2, -1.4), look = Vector3(13, 0.6, -4.8), name = "CAM 2  KALSADA SILANGAN", fix = Vector2(4.0, -1.7)},
	{at = Vector3(3.4, 3.0, 9.0), look = Vector3(6.4, 0.4, 2.8), name = "CAM 3  ESKINITA", fix = Vector2(4.0, 9.3)},
	{at = Vector3(-9.6, 4.2, -20.6), look = Vector3(1.0, 0.0, -27.5), name = "CAM 4  PLAZA", fix = Vector2(-9.6, -19.7)},
]
## Places where something can be found, with the height it rests at.
const SITES: Array[Vector3] = [
	Vector3(-6.9, 0.80, -10.2), Vector3(-0.2, 0.80, -15.3), Vector3(13.8, 0.06, -33.0), Vector3(22.2, 0.45, -25.0), Vector3(14.6, 0.06, 23.2),
	Vector3(20.8, 0.78, 17.8), Vector3(9.8, 0.06, 15.0), Vector3(-18.4, 0.06, -25.2), Vector3(-29.0, 0.06, 21.6), Vector3(1.0, 0.62, 19.2),
	Vector3(8.2, 0.06, -32.4), Vector3(30.6, 0.06, -4.6), Vector3(-30.6, 0.06, -18.6), Vector3(-3.4, 0.06, 18.4), Vector3(29.6, 0.06, 22.0), Vector3(-19.2, 0.06, 9.8),
]
## Alleys that look alike in fog. The Tikbalang swaps one for another.
const LOOKALIKES: Array[Vector2] = [Vector2(-15.7, 3.0), Vector2(15.7, 3.0), Vector2(-9.2, -12.0), Vector2(2.2, -12.0), Vector2(12.0, -13.4), Vector2(-19.0, -12.0), Vector2(22.2, -12.0), Vector2(-6.0, 11.0), Vector2(23.0, 9.5)]
const FUSE := Vector2(-30.2, -4.8)
const WELL := Vector2(1.0, 20.0)
const BELL := Vector2(20.6, -32.6)
const ALTAR := Vector2(18.0, -32.6)
const DESK := Vector2(-3.4, -13.9)
const WINDOW_OUT := Vector2(0.0, -1.0)
const WAKE := Vector2(-0.6, 2.4)
const PLACES := {"court": Vector2(-1, -25), "chapel": Vector2(18, -27), "well": Vector2(1.0, 18.4), "lane_w": Vector2(-18, -4.6), "lane_e": Vector2(20, -4.8), "plaza": Vector2(5, -21), "trike": Vector2(7.6, -3.4)}

const SHUT_WINDOW := Rect2(-1.32, -0.12, 2.64, 0.14)

static var _shared: TownMap

var walls: Array[Rect2] = []
var tall: Array[bool] = []
var roofs: Array[Rect2] = []
var targets: Array[Dictionary] = []
var by_key := {}
var _buckets := {}
var _solid := PackedByteArray()       ## Sight blockers on a fine grid.
var _fw := int(BOUNDS.size.x / FINE)
var _fh := int(BOUNDS.size.y / FINE)
var _nav := AStarGrid2D.new()

static func shared() -> TownMap:
	if not _shared:
		_shared = TownMap.new()
	return _shared

static func release() -> void:
	_shared = null

func _init() -> void:
	_solid.resize(_fw * _fh)
	_store()
	for h in HOUSES:
		_wall(h.rect)
		roofs.append((h.rect as Rect2).grow(0.55))
	for h in HALLS:
		_hall(h)
	for i in TREES.size():
		_wall(Rect2(TREES[i] - Vector2.ONE * TREE_R[i], Vector2.ONE * TREE_R[i] * 2.0))
	for p in LAMPS:
		_wall(Rect2(p - Vector2.ONE * 0.12, Vector2.ONE * 0.24), false)
	# Borders, fences between plots, furniture.
	_wall(Rect2(-33.5, -35.5, 67, 0.6)); _wall(Rect2(-33.5, 24.9, 67, 0.6)); _wall(Rect2(-33.5, -35, 0.6, 60)); _wall(Rect2(32.9, -35, 0.6, 60))
	for r: Rect2 in [Rect2(-17.5, 6.2, 3.5, 0.1), Rect2(14.0, 6.2, 1.2, 0.1), Rect2(16.4, 6.2, 1.1, 0.1), Rect2(-31.6, -7.2, 3.0, 0.1), Rect2(-31.6, -2.6, 3.0, 0.1), Rect2(-31.6, -7.2, 0.1, 4.6),
			Rect2(-9.0, 13.2, 0.1, 6.0), Rect2(8.0, 8.0, 0.1, 3.0), Rect2(-28.0, -20.0, 5.0, 0.1), Rect2(24.0, 8.4, 7.0, 0.1), Rect2(-12.0, -35, 0.1, 5.0)]:
		_wall(r)
	for r: Rect2 in [Rect2(-6.9, 4.25, 0.9, 0.7), Rect2(5.6, -2.5, 2.0, 1.1), Rect2(23.2, -3.05, 4.8, 1.75), Rect2(-16.4, 5.0, 0.8, 0.8), Rect2(-7.3, -15.6, 0.9, 1.2), Rect2(-4.6, -13.6, 2.4, 0.8), Rect2(13.2, -29.7, 1.1, 1.4), Rect2(16.7, -33.4, 2.6, 0.9),
			Rect2(20.1, 22.2, 1.0, 1.5), Rect2(9.2, 22.4, 1.4, 1.4), Rect2(11.7, -11.5, 0.9, 0.9), Rect2(-9.2, -31.6, 1.4, 2.0), Rect2(0.3, 19.3, 1.4, 1.4), Rect2(19.9, 17.2, 1.4, 1.0), Rect2(-7.4, -10.7, 1.0, 1.0), Rect2(-0.7, -15.8, 1.0, 0.9)]:
		_wall(r, r.size.y > 1.1 and r.size.x < 1.6)
	for z in 4:
		_wall(Rect2(14.6, -31.0 + z * 1.7, 2.2, 0.4), false)
		_wall(Rect2(19.2, -31.0 + z * 1.7, 2.2, 0.4), false)
	for x: float in [-8.6, 6.4]:
		_wall(Rect2(x, -27.1, 0.25, 0.25), false)
	for p in bananas():
		_wall(Rect2(p - Vector2.ONE * 0.14, Vector2.ONE * 0.28), false)
	_build_nav()
	_targets()

static func bananas() -> Array[Vector2]:
	var out: Array[Vector2] = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 77
	for i in 30:
		var p := Vector2(-30.0 + (i % 6) * 3.7 + rng.randf_range(-0.9, 0.9), 14.4 + (i / 6) * 2.1 + rng.randf_range(-0.6, 0.6))
		if p.x < -10.2:
			out.append(p)
	return out

func _store() -> void:
	roofs.append(Rect2(-3.35, -1.15, 6.7, 6.35))
	roofs.append(Rect2(1.55, 6.75, 2.0, 2.05))
	for r: Rect2 in [Rect2(-3.40, -0.4, 0.2, 5.5), Rect2(3.20, -0.4, 0.2, 5.5), Rect2(-3.29, 5.0, 4.74, 0.12), Rect2(2.40, 5.0, 0.86, 0.12),
			Rect2(-3.25, -0.11, 1.96, 0.12), Rect2(1.29, -0.11, 1.96, 0.12), Rect2(-0.77, 5.0, 0.1, 3.9), Rect2(3.47, 6.6, 0.1, 2.3), Rect2(3.47, 5.0, 0.1, 0.40), Rect2(-0.8, 8.8, 4.4, 0.1),
			Rect2(-3.18, 1.62, 0.36, 2.66), Rect2(2.82, 1.62, 0.36, 2.66), Rect2(-1.68, 4.62, 2.66, 0.36)]:
		_wall(r)
	for r: Rect2 in [Rect2(-3.2, -0.40, 6.4, 0.97), Rect2(-3.02, 0.68, 0.6, 0.6), Rect2(2.5, 0.78, 0.55, 0.4), Rect2(-3.19, 4.44, 0.66, 0.56), Rect2(2.12, 7.30, 0.86, 0.6), Rect2(-0.55, 7.95, 0.6, 0.6)]:
		_wall(r, false)

func _hall(h: Dictionary) -> void:
	var r: Rect2 = h.rect
	roofs.append(r.grow(0.5))
	for side: String in ["n", "s", "e", "w"]:
		var flat := side in ["n", "s"]
		var from := r.position.x if flat else r.position.y
		var to := r.end.x if flat else r.end.y
		var cuts: Array = []
		for g: Array in h.gaps:
			if g[0] == side:
				cuts.append(g)
		var at := from
		for g: Array in cuts + [[side, to, to]]:
			if g[1] - at > 0.01:
				match side:
					"n": _wall(Rect2(at, r.position.y, g[1] - at, 0.14))
					"s": _wall(Rect2(at, r.end.y - 0.14, g[1] - at, 0.14))
					"w": _wall(Rect2(r.position.x, at, 0.14, g[1] - at))
					"e": _wall(Rect2(r.end.x - 0.14, at, 0.14, g[1] - at))
			at = g[2]
	for w: Rect2 in h.inner:
		_wall(w)

func _wall(r: Rect2, is_tall := true) -> void:
	var i := walls.size()
	walls.append(r)
	tall.append(is_tall)
	var a := ((r.position - Vector2.ONE * 0.6) / BUCKET).floor()
	var b := ((r.end + Vector2.ONE * 0.6) / BUCKET).floor()
	for x in range(int(a.x), int(b.x) + 1):
		for y in range(int(a.y), int(b.y) + 1):
			var k := Vector2i(x, y)
			if not _buckets.has(k):
				_buckets[k] = PackedInt32Array()
			_buckets[k].append(i)
	if is_tall:
		var o := (r.position - BOUNDS.position) / FINE
		var e := (r.end - BOUNDS.position) / FINE
		for y in range(maxi(0, int(floor(o.y))), mini(_fh, int(ceil(e.y)))):
			for x in range(maxi(0, int(floor(o.x))), mini(_fw, int(ceil(e.x)))):
				_solid[y * _fw + x] = 1

func _build_nav() -> void:
	_nav.region = Rect2i(0, 0, int(BOUNDS.size.x / CELL), int(BOUNDS.size.y / CELL))
	_nav.cell_size = Vector2.ONE * CELL
	_nav.offset = BOUNDS.position + Vector2.ONE * CELL * 0.5
	_nav.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_nav.update()
	for w in walls:
		var g := w.grow(0.27)
		var a := ((g.position - BOUNDS.position) / CELL - Vector2.ONE * 0.5).ceil()
		var b := ((g.end - BOUNDS.position) / CELL - Vector2.ONE * 0.5).floor()
		for x in range(maxi(0, int(a.x)), mini(_nav.region.size.x - 1, int(b.x)) + 1):
			for y in range(maxi(0, int(a.y)), mini(_nav.region.size.y - 1, int(b.y)) + 1):
				_nav.set_point_solid(Vector2i(x, y))

func _cell(p: Vector2) -> Vector2i:
	var c := Vector2i(((p - BOUNDS.position) / CELL).floor())
	c = c.clamp(Vector2i.ZERO, _nav.region.size - Vector2i.ONE)
	if not _nav.is_point_solid(c):
		return c
	for ring in range(1, 7):
		var best := Vector2i(-1, -1)
		var far := INF
		for x in range(-ring, ring + 1):
			for y in range(-ring, ring + 1):
				if maxi(absi(x), absi(y)) != ring:
					continue
				var n := c + Vector2i(x, y)
				if _nav.is_in_boundsv(n) and not _nav.is_point_solid(n):
					var d := _nav.get_point_position(n).distance_squared_to(p)
					if d < far:
						far = d
						best = n
		if best.x >= 0:
			return best
	return c

## Walkable route, corners cut where the way is clear.
func path(a: Vector2, b: Vector2) -> PackedVector2Array:
	var raw := _nav.get_point_path(_cell(a), _cell(b))
	if raw.size() < 3:
		return raw
	var out := PackedVector2Array([raw[0]])
	var i := 0
	while i < raw.size() - 1:
		var j := mini(i + 12, raw.size() - 1)
		while j > i + 1 and not _clear_walk(raw[i], raw[j]):
			j -= 1
		out.append(raw[j])
		i = j
	return out

func _clear_walk(a: Vector2, b: Vector2) -> bool:
	var n := int(a.distance_to(b) / 0.2) + 1
	for i in n + 1:
		var c := Vector2i(((a.lerp(b, float(i) / n) - BOUNDS.position) / CELL).floor())
		if _nav.is_point_solid(c):
			return false
	return true

func walkable(p: Vector2) -> bool:
	var c := Vector2i(((p - BOUNDS.position) / CELL).floor())
	return _nav.is_in_boundsv(c) and not _nav.is_point_solid(c)

## Line of sight past walls. `extra` holds shut doors.
func sight(a: Vector2, b: Vector2, extra: Array = [], stop := 0.0) -> bool:
	var d := a.distance_to(b) - stop
	if d <= 0.0:
		return true
	var dir := (b - a).normalized()
	var end := a + dir * d
	for r: Rect2 in extra:
		if crosses(r, a, end):
			return false
	var n := int(d / 0.2) + 1
	var step := dir * (d / n)
	var p := (a - BOUNDS.position) / FINE
	step /= FINE
	for i in n:
		p += step
		var x := int(p.x)
		var y := int(p.y)
		if x < 0 or y < 0 or x >= _fw or y >= _fh or _solid[y * _fw + x]:
			return false
	return true

static func crosses(r: Rect2, a: Vector2, b: Vector2) -> bool:
	if r.has_point(a) or r.has_point(b):
		return true
	var d := b - a
	var t0 := 0.0
	var t1 := 1.0
	for i in 2:
		if absf(d[i]) < 0.00001:
			if a[i] < r.position[i] or a[i] > r.end[i]:
				return false
		else:
			var u := (r.position[i] - a[i]) / d[i]
			var v := (r.end[i] - a[i]) / d[i]
			t0 = maxf(t0, minf(u, v))
			t1 = minf(t1, maxf(u, v))
	return t0 <= t1

## Moves a circle and slides it along walls. Shared by the authority and by client prediction.
func slide(from: Vector2, move: Vector2, radius: float, extra: Array = []) -> Vector2:
	var p := from + move
	for k in 2:
		var near: PackedInt32Array = _buckets.get(Vector2i((p / BUCKET).floor()), PackedInt32Array())
		for i in near:
			p = _push(walls[i], p, radius)
		for r: Rect2 in extra:
			p = _push(r, p, radius)
	return p

static func _push(r: Rect2, p: Vector2, radius: float) -> Vector2:
	var q := Vector2(clampf(p.x, r.position.x, r.end.x), clampf(p.y, r.position.y, r.end.y))
	var d := p - q
	var l := d.length_squared()
	if l >= radius * radius:
		return p
	if l > 0.000001:
		return q + d / sqrt(l) * radius
	# Centre is inside: leave by the nearest face.
	var gaps := [p.x - r.position.x, r.end.x - p.x, p.y - r.position.y, r.end.y - p.y]
	match gaps.find(gaps.min()):
		0: return Vector2(r.position.x - radius, p.y)
		1: return Vector2(r.end.x + radius, p.y)
		2: return Vector2(p.x, r.position.y - radius)
	return Vector2(p.x, r.end.y + radius)

func roofed(p: Vector2) -> bool:
	for r in roofs:
		if r.has_point(p):
			return true
	return false

static func in_store(p: Vector2) -> bool:
	return p.x > -3.3 and p.x < 3.3 and p.y > -0.1 and p.y < 5.1

static func in_plot(p: Vector2) -> bool:
	return in_store(p) or p.x > -0.75 and p.x < 3.5 and p.y >= 5.0 and p.y < 8.9

## Narrow or overgrown ground, where the Tikbalang can turn you around.
static func confusing(p: Vector2) -> bool:
	if in_plot(p) or p.y > -8.4 and p.y < 0.4 or absf(p.x) < 5.0 and p.y > -1.0 and p.y < 9.0:
		return false
	return not (p.x > -10.0 and p.x < 12.0 and p.y < -19.0)

static func zone(p: Vector2) -> String:
	if in_store(p): return "tindahan"
	if in_plot(p): return "bakuran"
	for h in HALLS:
		if (h.rect as Rect2).has_point(p):
			return {"hall": "barangay hall", "chapel": "kapilya", "mansion": "lumang bahay"}[h.id]
	if p.y > -8.6 and p.y < 0.5: return "kalsada"
	if p.x < -9.0 and p.y > 13.0: return "sagingan"
	if p.y < -20.0 and p.x < -11.0: return "balete"
	if p.y < -19.0 and p.x < 12.0: return "plaza"
	if p.y > 13.0: return "balon"
	return "eskinita"

func _add(kind: String, key: String, at: Vector3, reach := 2.0) -> void:
	var id := targets.size()
	targets.append({id = id, kind = kind, key = key, at = at, reach = reach})
	by_key[kind + ":" + key] = id

func _targets() -> void:
	for id: String in Items.ALL:
		var bay: Array = Store.BAYS[id]
		_add("shelf", id, Store.shelf_frame(bay[0]) * Vector3(-0.66 + bay[1] * 1.32, [0.80, 1.24][bay[2]] + 0.17, 0.10), 2.3)
	var k := 0
	for id: String in Gear.PEGS:
		_add("gear", id, Vector3(2.62, 1.70 - k * 0.30, 4.90), 2.1)
		k += 1
	_add("window", "", Vector3(0, 1.40, -0.30), 2.6)
	_add("gen", "", Vector3(2.55, 0.5, 7.5), 2.0)
	_add("fuel", "", Vector3(1.68, 0.24, 8.0), 1.9)
	_add("cctv", "", Vector3(-2.55, 1.32, 0.42), 2.1)
	_add("fuse", "", Vector3(FUSE.x, 1.4, FUSE.y), 2.2)
	_add("bell", "", Vector3(BELL.x, 1.4, BELL.y), 2.0)
	_add("altar", "", Vector3(ALTAR.x, 1.0, ALTAR.y + 0.2), 2.4)
	_add("desk", "", Vector3(DESK.x, 0.85, DESK.y + 0.5), 2.2)
	_add("well", "", Vector3(WELL.x, 0.7, WELL.y), 2.3)
	for i in DOORS.size():
		var c := (DOORS[i].rect as Rect2).get_center()
		_add("door", str(i), Vector3(c.x, 1.05, c.y), 2.1)
	for i in HIDES.size():
		_add("hide", str(i), Vector3(HIDES[i].at.x, 0.7 if i else 0.55, HIDES[i].at.y), 1.9)
	for i in HOUSES.size():
		if not HOUSES[i].get("shop", false):
			var d: Vector2 = HOUSES[i].door
			_add("home", str(i), Vector3(d.x, 1.1, d.y + 0.45 * -HOUSES[i].face), 2.1)
	for i in TREES.size():
		_add("tree", str(i), Vector3(TREES[i].x, 0.5, TREES[i].y + TREE_R[i] * TREE_SIDE[i]), 3.6)
	for i in LEGS.size():
		_add("legs", str(i), Vector3(LEGS[i].x, 0.7, LEGS[i].y), 2.2)
	for i in CAMS.size():
		_add("cam", str(i), Vector3(CAMS[i].fix.x, 1.5, CAMS[i].fix.y), 2.2)
	for i in SITES.size():
		_add("site", str(i), SITES[i] + Vector3(0, 0.05, 0), 2.1)
