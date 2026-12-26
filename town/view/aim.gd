class_name Aim
extends RefCounted
## Picks what the player means to use, and words the prompt. The authority checks the choice again.

## Half-angle in degrees, at one metre, that each kind of thing fills.
const SIZE := {shelf = 15.0, gear = 9.0, window = 34.0, gen = 26.0, fuel = 18.0, cctv = 17.0, fuse = 24.0, bell = 20.0, altar = 34.0, desk = 34.0, well = 36.0,
	door = 34.0, hide = 26.0, home = 34.0, tree = 40.0, legs = 34.0, cam = 30.0, site = 22.0, folk = 26.0, pack = 26.0, mate = 40.0}
const FREE := ["window", "door", "hide", "home"]
const WIDE := ["well", "altar", "desk", "tree"]

static func pick(s: Dictionary, eye: Vector3, forward: Vector3, shut: Array[Rect2], prompt: Callable) -> Dictionary:
	var flat := Vector2(eye.x, eye.z)
	var map := TownMap.shared()
	var best := {}
	var least := 1.0
	for list: Array in [map.targets, Snapshot.moving_targets(s)]:
		for g: Dictionary in list:
			var at: Vector3 = g.at
			var ground := Vector2(at.x, at.z)
			var d := flat.distance_to(ground)
			if d > float(g.reach) + 0.2:
				continue
			var angle := rad_to_deg(forward.angle_to(at - eye))
			var fit := angle / minf(38.0, float(SIZE[g.kind]) / maxf(0.6, eye.distance_to(at)) * 1.5)
			if fit >= least or prompt.call(g) == "":
				continue
			if g.kind not in FREE and not map.sight(flat, ground, shut, 1.3 if g.kind in WIDE else 0.75):
				continue
			least = fit
			best = g
	return best

## "Tagalog|English", or "" when there is nothing to do there.
static func words(s: Dictionary, g: Dictionary) -> String:
	var me: Dictionary = s.me
	var bag: Array = me.bag
	var held: String = bag[me.slot][0] if me.slot < bag.size() else ""
	var full: bool = bag.size() >= me.slots
	var i := int(g.key) if (g.key as String).is_valid_int() else 0
	match g.kind:
		"shelf", "gear":
			var goods: bool = g.kind == "shelf"
			var name := Gear.describe(g.key)
			var en := Gear.describe(g.key, true)
			var n := int((s.stock if goods else s.gear).get(g.key, 0))
			if held == g.key and (not goods or n < Items.ALL[g.key].stock) and (goods or int(bag[me.slot][1]) == Gear.TOOLS[g.key].uses):
				return "Ibalik ang %s|Put back the %s" % [name, en]
			if n <= 0:
				return "Ubos na ang %s|No %s left" % [name, en] if goods else ""
			if full:
				return "Puno na ang bayong|You cannot carry more"
			return "Kunin ang %s (%d)|Take the %s" % [name, n, en]
		"window":
			if not TownMap.in_store(Vector2(me.x, me.z)):
				return ""
			if s.shut > 0.5:
				return "Buksan ang bintana|Raise the shutter" if s.raise else ""
			if s.phase != TownCounter.Phase.WAITING:
				return ""
			for b: Array in [bag[me.slot]] + bag if held != "" else bag:
				if b[0] in s.want:
					return "Iabot ang %s|Hand over the %s" % [Items.names([b[0]]), Items.names([b[0]], true)]
			if s.ask:
				return "“Pakita ng kamay.”|Ask to see their hands"
			return "Iabot ang %s|Offer the %s" % [Gear.describe(held), Gear.describe(held, true)] if Items.ALL.has(held) else "“Ano po ulit?”|Ask again"
		"gen":
			if not s.gen[4] or s.gen[0]:
				return ""
			if s.gen[1] <= 0.0:
				return "Walang gasolina|Out of fuel"
			return "Hilahin!|Pull now" if s.gen[3] >= 0.0 else "Paandarin ang generator|Start the generator"
		"fuel":
			return "Lagyan ng gasolina|Refuel" if s.gen[2] > 0 and s.gen[1] <= 0.6 else ""
		"cctv":
			return "Tingnan ang CCTV|Watch the cameras" if s.get("cctv", false) else ""
		"fuse":
			if s.grid:
				return ""
			return "Ikabit ang piyus|Fit the fuse" if _has(bag, "piyus") else "Pundido. Kailangan ng piyus|Blown. It needs a fuse"
		"bell":
			return "Patunugin ang kampana (%d)|Ring the bell" % s.bell if s.bell > 0 else ""
		"altar":
			return "Altar ni San Roque|The altar"
		"desk":
			return "Radyo ng kapitan|The captain's desk"
		"well":
			return "Selyadong balon|The sealed well"
		"door":
			var d: Dictionary = TownMap.DOORS[i]
			if s.doors[i] >> 1 > 0:
				return "Tanggalin ang tabla|Take the plank off"
			return ("Isara ang %s|Close the %s" if s.doors[i] & 1 else "Buksan ang %s|Open the %s") % [d.name, d.en]
		"hide":
			return "Magtago: %s|Hide %s" % [TownMap.HIDES[i].name, TownMap.HIDES[i].en if (TownMap.HIDES[i].en as String).begins_with("under") or (TownMap.HIDES[i].en as String).begins_with("behind") else "in the " + TownMap.HIDES[i].en]
		"home":
			if not s.delivery.is_empty() and s.delivery.home == i:
				if _has(bag, s.delivery.item):
					return "Ihatid ang %s|Deliver the %s" % [Gear.describe(s.delivery.item), Gear.describe(s.delivery.item, true)]
				return "Hinihintay ang %s|Waiting for %s" % [Gear.describe(s.delivery.item), Gear.describe(s.delivery.item, true)]
			return "Kumatok|Knock"
		"tree":
			for b: Array in s.beings:
				if b[0] == "kapre" and b[8] == i and b[5] != "friend":
					return "Mag-alay ng tabako|Offer tobacco" if _has(bag, "tabako") else ""
			return ""
		"legs":
			for b: Array in s.beings:
				if b[0] == "half" and Vector2(b[1], b[2]).distance_to(TownMap.LEGS[i]) < 0.5:
					return "Budburan ng asin|Salt what she left" if _has(bag, "asin") else "Kailangan ng asin|You need salt"
			return ""
		"cam":
			return "Ayusin ang kamera|Fix the camera" if s.get("cctv", false) and not s.cams[i] else ""
		"site":
			return "Damputin|Pick it up" if i in s.sites else ""
		"folk":
			return "Kausapin si %s|Talk to %s" % [People.get_person(g.key).name, People.get_person(g.key).name]
		"pack":
			return "Kunin ang mga gamit|Take the dropped things"
		"mate":
			return "Itayo siya|Help them up"
	return ""

static func _has(bag: Array, id: String) -> bool:
	return bag.any(func(e: Array) -> bool: return e[0] == id)
