class_name BattleState
extends RefCounted
## A whole battle as plain data, and back. Two games that play the same battle use it to agree again when they have
## drifted apart, and to bring back someone whose connection dropped.

const SKIP := ["battle", "field", "director", "rng", "events", "config", "spec", "fighters", "beasts", "level", "night"]

static func capture(b: Battle) -> PackedByteArray:
	var crew := {}
	for id: int in b.fighters:
		crew[id] = _vars(b.fighters[id])
	var pack: Array = []
	for x: Beast in b.beasts:
		pack.append([x.kind, _vars(x)])
	return var_to_bytes([_vars(b), _vars(b.director), crew, pack, b.rng.seed, b.rng.state, b.field.barricades, b.field.fears()])

## False when the bytes are not a battle. Then nothing has been changed.
static func restore(b: Battle, bytes: PackedByteArray) -> bool:
	var d: Variant = bytes_to_var(bytes)
	if not d is Array or d.size() != 8 or not d[0] is Dictionary or not d[1] is Dictionary or not d[2] is Dictionary or not d[3] is Array or not d[4] is int or not d[5] is int or not d[6] is Dictionary or not d[7] is Dictionary:
		return false
	for row: Variant in d[3]:
		if not row is Array or row.size() != 2 or not Bestiary.ALL.has(row[0]) or not row[1] is Dictionary or not row[1].get("id") is int:
			return false
	for id: Variant in d[2]:
		if not id is int or not d[2][id] is Dictionary:
			return false
	for id: int in b.fighters.keys():
		if not d[2].has(id):
			b.fighters.erase(id)
	for id: int in d[2]:
		if not b.fighters.has(id):
			var f := Fighter.new()
			f.battle = b
			b.fighters[id] = f
	b.beasts.clear()
	for row: Array in d[3]:
		var x := Beast.make(row[0])
		x.battle = b
		x.id = row[1].id
		b.beasts.append(x)
	for i in b.beasts.size():
		_fill(b.beasts[i], d[3][i][1], b)
	for id: int in d[2]:
		_fill(b.fighters[id], d[2][id], b)
	_fill(b, d[0], b)
	_fill(b.director, d[1], b)
	b.rng.seed = d[4]
	b.rng.state = d[5]
	b.field.recall(d[6], d[7])
	return true

## A few numbers that differ soon after anything else does. Tiny differences in rounding are let through.
static func mark(b: Battle) -> int:
	var out: Array = [b.rng.state, roundi(b.lamp * 20.0), b.phase, b.over, b.beasts.size(), b.builds.size()]
	for f: Fighter in b.fighters.values():
		out.append_array([roundi(f.pos.x * 20.0), roundi(f.pos.y * 20.0), roundi(f.hp), f.act, f.weapon])
	for x: Beast in b.beasts:
		out.append_array([x.id, roundi(x.pos.x * 20.0), roundi(x.pos.y * 20.0), roundi(x.hp), x.state])
	return hash(out)

static func _vars(o: Object) -> Dictionary:
	var out := {}
	for p: Dictionary in o.get_property_list():
		if p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE and not p.name in SKIP:
			out[p.name] = _out(o.get(p.name))
	return out

static func _out(v: Variant) -> Variant:
	if v is Fighter:
		return {"@f": v.id}
	if v is Beast:      # one that is gone cannot be found again on the other side
		return {"@b": v.id} if v.battle and v in v.battle.beasts else null
	if v is Array:
		return Array(v).map(_out)
	if v is Dictionary:
		var out := {}
		for k: Variant in v:
			out[k] = _out(v[k])
		return out
	return v if not v is Object else null

static func _fill(o: Object, d: Dictionary, b: Battle) -> void:
	for p: Dictionary in o.get_property_list():
		if not p.usage & PROPERTY_USAGE_SCRIPT_VARIABLE or p.name in SKIP or not d.has(p.name):
			continue
		var v: Variant = _in(d[p.name], b)
		if p.type == TYPE_ARRAY and v is Array:
			(o.get(p.name) as Array).assign(v)
		elif p.type == TYPE_OBJECT or p.type == TYPE_NIL or typeof(v) == p.type:
			o.set(p.name, v)

static func _in(v: Variant, b: Battle) -> Variant:
	if v is Array:
		return (v as Array).map(func(x: Variant) -> Variant: return _in(x, b))
	if v is Dictionary:
		if v.size() == 1 and v.has("@f"):
			return b.fighters.get(v["@f"])
		if v.size() == 1 and v.has("@b"):
			for x: Beast in b.beasts:
				if x.id == v["@b"]:
					return x
			return null
		var out := {}
		for k: Variant in v:
			out[k] = _in(v[k], b)
		return out
	return v
