class_name TownWords
extends RefCounted
## What the interface says when something happens. Tagalog first, English under it.

const POINTS := {served = "SALAMAT", caught_out = "HINDI TAO", turned_away = "TAO SIYA", walked_off = "UMALIS", delivered = "NAIHATID", evidence = "NATUKLASAN", saved = "NAILIGTAS", repaired = "NAAYOS", banished = "NAITABOY",
	warded = "NAPIGILAN", faced = "HINARAP", legs = "ANG KALAHATI", offered = "ALAY", escaped = "NAKAILAG", atang = "ATANG", omen = "KABABALAGHAN", harm = "NAMATAY ANG KANDILA", folk_lost = "MAY NAWALA", wrong_item = "MALI"}

## Small yellow hints.
const HINTS := {
	no_power = ["Walang kuryente.", "It needs power. Start the generator or fix the transformer."], no_door = ["Walang pinto rito.", "Stand near a door to bar it."], no_use = ["Hindi 'yan magagamit.", "Hold a tool, salt, batteries or a candle, then press R."],
	too_far = ["Lumapit sa bintana.", "Stand at the counter and face the window to pull the shutter down."], battery_dead = ["Ubos na ang baterya.", "The battery is dead. A lit store charges it, or hold batteries and press R."], winded = ["Hingal ka na.", "Out of breath. Walk until it comes back."],
	grid_on = ["May kuryente na!", "The lane lights are on. Light keeps most things back, and more people come."], fuse_blows = ["Pumutok ulit ang transformer.", "The transformer blew. The lane is dark again."], cam_breaks = ["Nasira ang isang kamera.", "The storm took a camera."],
	kapre_stirs = ["May umuungol sa puno.", "Something in the tree has noticed you. Press X to ask to pass, or leave."], kapre_warns = ["Galit na siya. Umalis ka!", "It is angry. Leave now, or press X."], kapre_helps = ["May humila sa dilim.", "Something huge pulled it off you."],
	ligaw = ["Parang napadaan ka na rito.", "You have been on this path before. Hold X, standing still, to turn your shirt inside out."], wrong_turn = ["Mali ang kanto.", "Wrong corner. The road is turning you around. Hold X."], ligaw_ends = ["Tama na ang daan.", "The road is the road again."],
	stomp = ["HUWAG KANG TUMAKBO.", "Do not run. Stand still until it passes."], tikbalang_beaten = ["Hindi ka natakot.", "It snorts, and lets you go."], weep = ["May umiiyak.", "Someone is weeping. Put out your light and look for her."],
	rosa_rests = ["Kumuha siya ng init.", "She holds her hands to the candle. The weeping stops."], shirt = ["Baligtad na ang damit mo.", "Shirt inside out. The road cannot fool you for a while."], tiktik_calls = ["Tinawag ka niya.", "It has called something to you. Get inside or hide."],
	tiktik_burned = ["Lumipad palayo.", "Your light burned it. It flies off."], tool_breaks = ["Naputol ang buntot pagi.", "The whip frayed apart."], lure_sprung = ["HINDI SIYA TAO!", "That was not your neighbour. Run."], driven_off = ["Umalis siya sa bubong!", "You drove her off that roof. Now she wants you. Get under cover."],
	legs_salted = ["Hindi na siya makakabalik.", "Salt on what she left behind. She will not come down again tonight."], sever = ["May nahati sa dilim.", "Somewhere out there, something left half of itself standing."], shutter_breaks = ["Bumigay ang bintana!", "The shutter gave way!"],
	prusisyon = ["May prusisyon. Walang yabag.", "A procession, with no footsteps. Put out your light, keep off the road, and watch."], napansin = ["Lumilingon sila.", "They are turning to look. Light out. Step back."], inagaw = ["Kinuha nila ang ilaw mo.", "They took your light with them."],
	prusisyon_ends = ["Wala na sila.", "They are gone. So is the quiet."], santelmo = ["May asul na apoy sa malayo.", "A blue fire, far off. Go to it slowly, without your light, and it may lead you."], santelmo_flees = ["Natakot ang apoy.", "The fire bursts and is gone, and the lane lights with it."], santelmo_out = ["Namatay ang asul na apoy.", "The blue fire went out."],
	church_bell = ["Tahimik ang lahat.", "The bell. For a little while, nothing moves out there."], salted = ["", ""], delivery_late = ["Hindi na siya naghintay.", "They stopped waiting for that delivery."], revived = ["Kaya mo pa.", "Back on your feet."],
}
const NEED := {piyus = ["Kailangan ng piyus.", "It needs a fuse. They hang by the back door."], tabako = ["Kailangan ng tabako.", "He likes tobacco."], asin = ["Kailangan ng asin.", "You need salt, from the store shelf."]}

## Red lessons after losing a candle.
const HARM := {
	kapre = ["Hindi ka nagpaalam.", "The Kapre owns the big trees. Press X near them to ask to pass, and never shine a light at him."],
	white = ["Hinawakan ka niya.", "The White Lady comes to light. Put yours out and look straight at her until she fades, or leave a candle."],
	tikbalang = ["Naligaw ka.", "Running feeds the Tikbalang. Stand still when hooves come. Hold X to turn your shirt inside out."],
	manananggal = ["Mula sa itaas.", "Loud wings mean she is close. Under any roof she cannot reach you. When she shrieks, step aside."],
	aswang = ["Hindi 'yon aso.", "After the howl, get behind a closed door or into a hiding place. Salt or the whip will stop it."],
	found = ["Alam na niya ang taguan mo.", "It remembers where you hid before. Choose another place."],
	waited = ["Pinaghintay mo siya.", "Whatever waits too long at the window comes in. Check, then hold Q."],
	sold = ["Pinagbentahan mo ang hindi tao.", "You served something that was not a neighbour."],
	quota = ["Kulang ang benta.", "You missed the quota. A closed window is not a safe one."],
}

const CHAT := {
	berto = ["Magsara ka ng pinto, ha. May dala akong tabla.", "Keep your doors shut. I can spare a plank."], nena = ["Asin sa may pinto, 'nak. Lola ko pa ang nagturo.", "Salt by the door, child. My own grandmother taught me."],
	totoy = ["Bawal daw tumakbo 'pag may kabayo.", "They say never run from the horse."], joy = ["Hindi ko siya makita 'pag may ilaw ako.", "I cannot see her when my light is on."],
	dado = ["'Yung transformer sa dulo, piyus lang 'yon.", "That transformer at the end just needs a fuse."], ising = ["Kilala ko si Rosa. Maganda ang boses niya.", "I knew Rosa. She sang beautifully."],
	boyet = ["Umikot ako nang umikot, pre. Iisa ang kanto.", "I walked in circles. It was all one corner."], tess = ["'Pag malakas ang pakpak, sumilong ka agad.", "When the wings are loud, get under a roof."],
	kap = ["Matagal nang sarado ang balon. Wala kang mahihita roon.", "That well has been sealed for years. There is nothing for you there."], lina = ["Apo...", "Apo..."],
}
const HOME := ["Sino 'yan? Bukas na lang.", "Who is it? Come back tomorrow."]
const EMPTY_HOME := ["Walang sumasagot.", "Nobody answers."]

## Speech at the window.
static func speech(d: Dictionary) -> Array:
	var p := People.get_person(d.who)
	var items: Array = d.items
	match d.key:
		"order": return [WindowService.sentence(String(p.order_line) % Items.names(items)), WindowService.sentence(Items.names(items, true)) + ", please."]
		"hurry": return ["Matagal pa ba?", "Is it going to be long?"]
		"left": return ["'Wag na nga.", "Never mind, then."]
		"show": return ["Heto po.", "Here."]
		"wrong": return ["Hindi 'yan. %s po." % WindowService.sentence(Items.names(items)), "Not that. %s." % WindowService.sentence(Items.names(items, true))]
		"give": return ["Akin na.", "Give it."]
		"more": return ["At saka %s." % Items.names(items), "And the %s." % Items.names(items, true)]
		"thanks": return [p.thanks, "Thank you."]
		"refused": return [p.refused, "Hey! It's me!"]
	return ["", ""]

static func where(at: Vector2) -> Array:
	var ew := "kanluran" if at.x < -6.0 else ("silangan" if at.x > 6.0 else "")
	var en := "west" if at.x < -6.0 else ("east" if at.x > 6.0 else "")
	var side := "tapat" if at.y < -5.0 else "tabi"
	return ["%s%s" % [side, ", " + ew if ew != "" else ""], ("across the lane" if at.y < -5.0 else "this side") + (", " + en if en != "" else "")]
