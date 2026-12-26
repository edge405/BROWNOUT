class_name WatchLanPages
extends RefCounted
## Menus for sharing the watch over a local network: host or join, and the wait for each other.

const MODES := ["watch", "race"]
var ui: Screens
var address := ""

func _init(owner: Screens) -> void:
	ui = owner

static func name_of(mode: String) -> String:
	if mode in MODES:
		return Lang.say("MODE_" + mode.to_upper())
	return Lang.t(LanPages.MODES.get(mode, ["?"])[0])

func menu(found: Dictionary, note := "") -> void:
	var v := ui.page(0.66, 800, true)
	v.add_child(Look.label(Lang.say("WATCH_LAN"), 46, Look.PAPER, "title"))
	v.add_child(ui.para(Look.label(Lang.say("LAN_SUB"), 20, Look.DIM), 780))
	ui.gap(v, 2)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	v.add_child(row)
	for m: String in MODES:
		ui.card(row, 393, Lang.say("LAN_HOST"), name_of(m), Lang.say("MODE_%s_SUB" % m.to_upper()), "lan_host", [m, false], true, 130)
	ui.gap(v, 2)
	v.add_child(Look.label(Lang.say("LAN_JOIN"), 25, Look.AMBER, "strong"))
	var any := false
	for ip: String in found:
		var f: Dictionary = found[ip]
		if f.mode in MODES:
			any = true
			var good: bool = f.proto == Wire.PROTO
			ui.button(v, "%s   ·   %s   ·   %s%s" % [f.name, name_of(f.mode), ip, "" if good else "   (%s)" % Lang.say("LAN_OTHER_VERSION")], "lan_join", [ip, f.port], good)
	if not any:
		v.add_child(Look.label(Lang.say("LAN_LISTENING"), 20, Look.DIM))
	var line := HBoxContainer.new()
	line.add_theme_constant_override("separation", 10)
	v.add_child(line)
	var box := LineEdit.new()
	box.placeholder_text = Lang.say("LAN_ADDRESS")
	address = address if address != "" else Profile.town.host
	box.text = address
	box.max_length = 60
	box.custom_minimum_size.x = 360
	box.text_changed.connect(func(t: String) -> void: address = t)
	line.add_child(box)
	ui.button(line, Lang.say("LAN_JOIN_TYPED"), "lan_join_typed")
	if note != "":
		v.add_child(ui.para(Look.label(Lang.t(note), 22, Look.RED, "strong"), 780))
	ui.button(v, Lang.say("BACK"), "watch")
	ui.focus_first()

func dialing(where: String) -> void:
	var v := ui.page(0.70, 520)
	v.add_child(Look.label(Lang.say("LAN_DIALING", {where = where}), 28, Look.PAPER, "strong"))
	ui.button(v, Lang.say("LAN_CANCEL"), "lan", "watch")
	ui.focus_first()

## `seat` true when this machine hosts.
func lobby(mode: String, seat: bool, me: String, other: String, level: String, which: int, addresses: Array, choice := false) -> void:
	var v := ui.page(0.66, 760, true)
	v.add_child(Look.label(name_of(mode), 54, Look.PAPER, "title"))
	v.add_child(ui.para(Look.label(Lang.say("MODE_%s_SUB" % mode.to_upper()), 22, Look.DIM), 740))
	ui.gap(v, 4)
	v.add_child(Look.label("%s   %s" % [me, Lang.say("LAN_YOU")], 30, Look.AMBER, "strong"))
	v.add_child(Look.label(other if other != "" else Lang.say("LAN_NOBODY"), 30, Look.PAPER if other != "" else Look.DIM, "strong"))
	if seat and other == "" and not addresses.is_empty():
		v.add_child(ui.para(Look.label(Lang.say("LAN_ADDRESSES", {where = ("  %s  " % Lang.say("LAN_OR")).join(PackedStringArray(addresses))}), 21, Look.DIM), 740))
	ui.gap(v, 4)
	var name := Lang.say("LEVEL_" + level.to_upper())
	var night := WatchPages.night_name(which)
	if seat:
		ui.button(v, Lang.say("LAN_START"), "lan_start", null, other != "")
		if choice:
			ui.button(v, Lang.say("LAN_NIGHT", {night = night}), "lan_night")
		ui.button(v, Lang.say("LAN_LEVEL", {level = name}), "lan_level")
	else:
		v.add_child(Look.label(Lang.say("LAN_NIGHT_IS", {night = night}), 24))
		v.add_child(Look.label(Lang.say("LAN_LEVEL_IS", {level = name}), 24))
		v.add_child(Look.label(Lang.say("LAN_HOST_STARTS"), 22, Look.DIM))
	ui.button(v, Lang.say("LAN_LEAVE"), "title")
	ui.focus_first()
