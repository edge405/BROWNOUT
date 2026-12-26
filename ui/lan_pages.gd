class_name LanPages
extends RefCounted
## Menus for shared nights on a local network: host, join, lobby and results.

const MODES := {
	"coop": ["DALAWANG TINDERO", "Three nights, two storekeepers, three shared candles. If one falls, the other has eleven seconds to reach them."],
	"versus": ["TINDERO AT ASWANG", "One keeps the store: reach dawn with a candle lit and the quota met. The other wears faces, howls, cuts the power and hunts."],
}
var ui: Screens
var address := ""

func _init(owner: Screens) -> void:
	ui = owner

func menu(found: Dictionary, note := "") -> void:
	var v := ui.page(0.66, 760, true)
	v.add_child(Look.label("DALAWANG MANLALARO", 60, Look.PAPER, "title"))
	v.add_child(ui.para(Look.label("Two computers on the same network. Nothing leaves it. Windows may ask to allow the game on private networks.", 21, Look.DIM), 740))
	ui.button(v, "Magbukas: Dalawang Tindero\nHost co-op. Keep one store together", "lan_host", ["coop", false])
	ui.button(v, "Magbukas: Tindero at Aswang\nHost a duel. You keep the store first", "lan_host", ["versus", false])
	ui.gap(v, 4)
	v.add_child(Look.label("Sumali   ·   Join", 25, Look.AMBER, "strong"))
	if found.is_empty():
		v.add_child(Look.label("Listening for open games on this network...", 20, Look.DIM))
	for ip: String in found:
		var f: Dictionary = found[ip]
		ui.button(v, "%s   ·   %s   ·   %s%s" % [f.name, String(MODES.get(f.mode, ["?"])[0]).capitalize(), ip, "" if f.proto == Wire.PROTO else "   (other version)"], "lan_join", [ip, f.port], f.proto == Wire.PROTO)
	var row := HBoxContainer.new()
	v.add_child(row)
	var box := LineEdit.new()
	box.placeholder_text = "Address, such as 192.168.1.20"
	box.text = address if address != "" else Profile.town.host
	box.max_length = 60
	box.custom_minimum_size.x = 340
	box.text_changed.connect(func(t: String) -> void: address = t)
	address = box.text
	row.add_child(box)
	ui.button(row, "Join this address", "lan_join_typed")
	if note != "":
		v.add_child(ui.para(Look.label(note, 22, Look.RED, "strong"), 740))
	ui.button(v, "Back", "title")
	ui.focus_first()

func dialing(where: String) -> void:
	var v := ui.page(0.70, 520)
	v.add_child(Look.label("Kumokonekta sa %s..." % where, 28, Look.PAPER, "strong"))
	ui.button(v, "Cancel", "lan")
	ui.focus_first()

## `seat` true when this machine hosts.
func lobby(mode: String, seat: bool, me: String, other: String, hunts: bool, addresses: Array, night: int) -> void:
	var v := ui.page(0.66, 760, true)
	v.add_child(Look.label(MODES[mode][0], 60, Look.PAPER, "title"))
	v.add_child(ui.para(Look.label(MODES[mode][1], 22, Look.DIM), 740))
	ui.gap(v, 6)
	var roles := ["Tindero", "Tindero"] if mode == "coop" else (["Aswang", "Tindero"] if hunts else ["Tindero", "Aswang"])
	v.add_child(Look.label("%s   ·   %s   (you)" % [me, roles[0]], 30, Look.AMBER, "strong"))
	v.add_child(Look.label("%s   ·   %s" % [other, roles[1]] if other != "" else "Hinihintay ang kasama...", 30, Look.PAPER if other != "" else Look.DIM, "strong"))
	if seat and other == "":
		v.add_child(ui.para(Look.label("Waiting for someone to join. They will see this game in their list, or can type:   " + "   or   ".join(PackedStringArray(addresses)), 21, Look.DIM), 740))
	if mode == "coop" and night > 0:
		v.add_child(Look.label("Night %d of %d" % [night + 1, LanFlow.COOP_NIGHTS], 24, Look.DIM))
	ui.gap(v, 6)
	if seat:
		ui.button(v, "Simulan   ·   Start the night", "lan_start", null, other != "")
		if mode == "versus":
			ui.button(v, "Palitan ang papel   ·   Swap roles", "lan_swap")
	else:
		v.add_child(Look.label("The host starts the night.", 22, Look.DIM))
	ui.button(v, "Umalis   ·   Leave", "title")
	ui.focus_first()

static func keeper_won(r: Dictionary) -> bool:
	return r.get("ending", "") == "dawn" and int(r.get("earned", 0)) >= int(r.get("quota", 0))

func result(r: Dictionary, mode: String, hunts: bool, seat: bool, more: bool) -> void:
	var v := ui.page(0.82, 1100)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 34)
	v.add_child(h)
	var map := TownMapCard.new()
	map.custom_minimum_size = Vector2(500, 454)
	map.trails = r.get("trails", [])
	h.add_child(map)
	var tw := map.create_tween()
	tw.tween_method(func(x: float) -> void:
		map.reveal = x
		map.queue_redraw(), 0.0, 1.0, 9.0)
	var b := VBoxContainer.new()
	b.custom_minimum_size.x = 540
	h.add_child(b)
	var ending: String = r.get("ending", "")
	var won := keeper_won(r) != hunts if mode == "versus" else ending == "dawn"
	var head := "PANALO KA" if won else "TALO KA"
	if mode == "coop":
		head = "UMAGA NA" if won else String(TownStory.ENDINGS[TownStory.ending_id(ending)][0])
	if ending == "":
		head = "NAPUTOL"
	b.add_child(Look.label(head, 66, Look.AMBER if won else Look.RED, "title"))
	var why := ""
	if ending == "":
		why = "The other player left."
	elif mode == "versus":
		why = "Dawn came with a candle still lit and the store paid for." if keeper_won(r) else ("Dawn came, but the store did not make its quota." if ending == "dawn" else "The last candle went out.")
	else:
		why = "You both made it to dawn." if won else String(TownStory.ENDINGS[TownStory.ending_id(ending)][1])
	b.add_child(ui.para(Look.label(why, 24), 530))
	ui.gap(b, 6)
	for line: String in ["Score  %d" % int(r.get("score", 0)), "Sales P%d of P%d" % [int(r.get("earned", 0)), int(r.get("quota", 0))], "Candles left  %d" % int(r.get("candles", 0)), "%d:%02d on shift" % [int(r.get("length", 0)) / 60, int(r.get("length", 0)) % 60]]:
		b.add_child(Look.label(line, 24, Look.PAPER, "strong"))
	b.add_child(Look.label("The map shows where everyone really was.", 19, Look.DIM))
	ui.gap(b, 8)
	if seat:
		if more:
			ui.button(b, "Susunod na gabi   ·   Next night", "lan_next")
		else:
			ui.button(b, "Isa pa   ·   Again", "lan_again")
			if mode == "versus":
				ui.button(b, "Palitan ang papel   ·   Swap roles and play", "lan_swap_play")
	else:
		b.add_child(Look.label("The host chooses what comes next.", 21, Look.DIM))
	ui.button(b, "Umalis   ·   Leave", "title")
	ui.focus_first()
