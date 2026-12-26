class_name TownStory
extends RefCounted
## The barangay's secret, told through things you find, people you keep alive, and three acts you may choose.
## 1986: Rosa, Lola Lina's sister, vanished in a brownout. Somebody knows why. Something wore her face afterwards.

## kind: relic (Rosa's things), proof (against the one who hid it), pact (Lola's bargain), lore (how to live tonight).
const NOTES := {
	"larawan": {night = 0, kind = "relic", title = "Larawan, 1985", text = "Dalawang babae sa harap ng tindahan. Sa likod: “Rosa at Lina, bago mag-pista.”", en = "Two young women outside the store. On the back: “Rosa and Lina, before the fiesta.” You never knew Lola had a sister."},
	"resibo": {night = 0, kind = "proof", title = "Resibo ng tanso", text = "Setyembre 1986. Apatnapung kilo ng kable, binili sa tanod na si R. Magsino.", en = "September 1986. Forty kilos of copper cable, bought from a night watchman, R. Magsino. The year the lights began to fail."},
	"tabi": {night = 0, kind = "lore", title = "Guhit ng bata", text = "Isang malaking tao sa puno, may tabako. “MAGPAALAM KA MUNA.”", en = "A child's drawing: a huge man in a tree, smoking. “ASK FIRST.” Press X near the big trees. He likes tobacco."},
	"liham": {night = 1, kind = "pact", title = "Liham ni Rosa", text = "“Lina, may nakita ako sa poste kagabi. Kilala ko siya. Bukas ko sasabihin.”", en = "“Lina, I saw someone up the pole last night. I know him. I will tell you tomorrow.” There was no tomorrow."},
	"belo": {night = 1, kind = "relic", title = "Belo", text = "Puting belo, basa pa rin. May burdang R.", en = "A white veil, still wet after all these years, embroidered with an R."},
	"titig": {night = 1, kind = "lore", title = "Nobena, may sulat sa gilid", text = "“Patayin ang ilaw. Tumingin sa kanya. Hindi siya galit, nag-iisa lang.”", en = "“Put out your light. Look at her. She is not angry, only alone.” A lit candle near her sends her off in peace."},
	"talaan": {night = 2, kind = "proof", title = "Talaan ng tanod", text = "Ika-14 ng Setyembre 1986. Punit ang pahina. Isa lang ang naka-duty: Magsino.", en = "14 September 1986. The page is torn out. Only one man was on duty: Magsino."},
	"tiktik": {night = 2, kind = "lore", title = "Papel sa kampanilya", text = "“Malakas, malayo. Mahina, nasa ulo mo na. Sumilong.”", en = "“Loud is far. Faint is over your head. Get under a roof.” It never strikes. It calls the one that does."},
	"utang": {night = 2, kind = "pact", title = "Lumang listahan ni Lola", text = "Hindi pangalan ang nakasulat. “Tuwing brownout: isang kandila. Kapalit ng mukha niya.”", en = "Not a customer's name. “Every brownout, one candle. In exchange for her face.” Lola paid something to keep visiting as Rosa."},
	"singsing": {night = 3, kind = "relic", title = "Singsing", text = "Manipis na ginto. Nakatali sa sinulid na pula.", en = "A thin gold ring, tied with red thread. Someone hid it instead of burying it."},
	"bota": {night = 3, kind = "proof", title = "Bota ng tanod", text = "Isang bota na may putik ng balon. May pangalan sa loob: R. MAGSINO.", en = "One boot, caked with grey well clay. A name inside: R. MAGSINO."},
	"baligtad": {night = 3, kind = "lore", title = "Kamisetang baligtad", text = "“Kapag umiikot ang daan, baligtarin ang damit. 'Pag humabol, huwag tumakbo.”", en = "“When the road turns in circles, wear your shirt inside out.” Hold X. “If it chases, do not run.” Stand still."},
	"semento": {night = 4, kind = "proof", title = "Order ng semento", text = "Pagsasara ng balon, Setyembre 1986. Pirmado ng bagong kapitan: R. Magsino.", en = "Sealing of the well, September 1986. Signed by the newly appointed captain: R. Magsino. He is still captain."},
	"kalahati": {night = 4, kind = "lore", title = "Asin at abo", text = "“Hanapin ang naiwan. Asinan. Hindi na siya makakabalik.”", en = "“Find the half she left standing. Salt it. She cannot come back to it.” Loud wings mean she is close."},
	"kasunduan": {night = 4, kind = "pact", title = "Kasunduan", text = "“Ako ang magbabayad habang buhay ako. Pagkatapos, ang apo ko.”", en = "“I will pay while I live. After me, my grandchild.” Signed Lina. There are three handprints."},
	"teyp": {night = 5, kind = "proof", title = "Teyp ng radyo", text = "Boses ng kapitan, lasing. “Itinulak ko lang siya. Madilim kasi.”", en = "The captain's voice, drunk, over the barangay radio. “I only pushed her. It was so dark.”"},
	"paalam": {night = 5, kind = "pact", title = "Huling sulat ni Lola", text = "“Apo, hindi kita ibinenta. Natakot lang ako. Asinan mo ang balon.”", en = "“I never meant to sell you, apo. I was afraid. Salt the well, and it ends.”"},
	"o_prusisyon": {night = -2, kind = "omen", title = "Ang prusisyon", text = "Siyam silang may kandila. Ang pinakahuli, basa ang buhok. Hindi siya umiiyak ngayong gabi.", en = "Nine of them, with candles. The last one has wet hair. Tonight she is not weeping."},
	"o_santelmo": {night = -2, kind = "omen", title = "Santelmo", text = "Apoy na hindi nakakapaso. Itinuro nito ang ibinaon ng isang nalunod.", en = "A fire that does not burn. It showed you what a drowned man buried."},
	"x1": {night = -1, kind = "lore", title = "Lumang litrato", text = "Baryo, bago nagkakuryente.", en = "The barangay before electricity. Nobody in it is looking at the camera."},
	"x2": {night = -1, kind = "lore", title = "Rosaryo", text = "Kulang ng tatlong butil.", en = "A rosary, three beads short."},
	"x3": {night = -1, kind = "lore", title = "Susi", text = "Walang nakakaalam kung para saan.", en = "A key. Nobody remembers the door."},
	"x4": {night = -1, kind = "lore", title = "Ngipin ng kabayo", text = "Masyadong malaki.", en = "A horse's tooth, and much too large."},
}
const RELICS := ["larawan", "belo", "singsing"]
const PROOFS := ["resibo", "talaan", "bota", "semento", "teyp"]

const ENDINGS := {
	"liwayway": ["BUKANG-LIWAYWAY", "Rosa is named at dawn mass. The captain walks to the police station in one boot. The well is only a well. When the lights come back, they stay."],
	"hustisya": ["HUSTISYA", "Rosa rests, and the man who pushed her says so aloud. But something still waits at the counter each brownout, and it still expects a candle."],
	"pahinga": ["PAHINGA", "The weeping stops for good. The captain brings flowers, and cannot look at you. You know, and he knows you know."],
	"katotohanan": ["ANG KATOTOHANAN", "The recording plays from every radio on the street. They open the well at noon. Lola does not come out of her room until dark."],
	"putol": ["PUTOL NA", "Salt hisses on the water and three handprints fade from the paper. No one will ever explain Rosa. But nothing will ever wear her again."],
	"isa_pa": ["ISA PANG BROWNOUT", "Morning, wet and ordinary. The captain waves. Lola lights one candle and sets it on the counter, for no one. You decide not to ask."],
	"mag_isa": ["WALANG KAPITBAHAY", "The lane is empty, door after door. You kept the store. There is nobody left to sell to."],
	"tatlo": ["TATLONG KANDILA", "You handed over one thing too many. In the morning the store is open, and something is minding it with your hands."],
	"aswang": ["HINDI ASO", "They find one slipper by the gate. The dogs will not go near it."],
	"found": ["ALAM NIYA", "It remembered where you hide. You always went back to the same place."],
	"white": ["KASAMA NA NIYA", "She only wanted company in the dark. Now there are two of you, in the rain, on every camera."],
	"tikbalang": ["LIGAW", "You are still walking home. The next corner will be the right one."],
	"manananggal": ["MULA SA ITAAS", "You heard the wings. You thought there was time to cross the road."],
	"kapre": ["ANG MAY-ARI NG PUNO", "Ash falls on the leaves like snow. He did warn you. He always does."],
	"quota": ["SARADO", "No sales, no fuel, no candles. The dark does not need to break in."],
	"dawn": ["UMAGA NA", "The rain thins out. The street is wet and ordinary, and the store is still yours."],
	"debt": ["LUBOG SA UTANG", "The stall was never yours. The captain is very kind about it when he takes the keys."],
}

const TEXTS := [
	[[2.0, "Lola Lina", "Apo, ikaw muna. Hanggang bakuran lang sana, pero baka may magpa-deliver.", "Mind the store, apo. I would say stay in the yard, but someone may need a delivery."],
		[45.0, "Kuya Dado", "Boss, pundido ang transformer sa dulo, kaliwa. May piyus ka?", "Boss, the transformer is out, far left end of the lane. Got a fuse? Lamps keep us safe out here."],
		[95.0, "Lola Lina", "'Pag dumaan sa malaking puno, mag-tabi-tabi po ka. Pindutin ang X.", "If you pass the big trees, say tabi-tabi po. Press X."]],
	[[3.0, "Ate Joy", "May babaeng naka-puti sa kalsada. Nawawala siya 'pag inilawan ko.", "There is a woman in white on the road. She disappears when I shine a light on her."],
		[60.0, "Lola Lina", "Kung may umiiyak, patayin mo ang ilaw mo. Tingnan mo siya.", "If you hear weeping, put out your light. Look at her."]],
	[[3.0, "Totoy", "Uy, may malaking aso sa likod ng court. Wala namang aso doon.", "There is a big dog behind the court. Nobody there owns a dog."],
		[40.0, "Lola Lina", "Lagyan mo ng tabla ang pinto sa likod. Hawakan at pindutin ang R.", "Bar the back door. Hold a plank and press R near it."],
		[120.0, "Lola Lina", "Huwag kang laging magtago sa iisang lugar. Natututo 'yan.", "Do not always hide in the same place. It learns."]],
	[[3.0, "Boyet", "Pre, tatlong beses na 'kong dumaan sa bahay namin. Iisa lang ang kanto.", "I have walked past my own house three times. There is only one corner."],
		[70.0, "Lola Lina", "Baligtarin mo ang damit mo. Hawakan ang X.", "Turn your shirt inside out. Hold X."]],
	[[3.0, "Aling Tess", "May nakatayo sa sagingan. Hanggang baywang lang.", "Something is standing in the banana grove. Only up to the waist."],
		[80.0, "Kapitan", "Huwag kang maghukay ng luma, ha. Magbantay ka na lang ng tindahan.", "Do not go digging up old things. Just mind the store."]],
	[[3.0, "Lola Lina", "Pauwi na ako. Kahit anong mangyari, mahal kita, apo.", "I am on my way home. Whatever happens, I love you, apo."],
		[90.0, "Lola Llna", "Buksan mo lang ang bintana. Akin ka na dati pa.", "Just open the window. You were promised to me."]],
]

## Tonight's three finds, plus up to two important things missed before.
static func notes_for(run: TownRun) -> Array:
	var out: Array = []
	for id: String in NOTES:
		if int(NOTES[id].night) == run.night and not id in run.notes:
			out.append(id)
	var missed := 0
	for id: String in NOTES:
		var n: Dictionary = NOTES[id]
		if int(n.night) >= 0 and int(n.night) < run.night and not id in run.notes and n.kind != "lore" and missed < 2:
			out.append(id)
			missed += 1
	return out

static func count(run: TownRun, ids: Array) -> int:
	var n := 0
	for id: String in ids:
		if id in run.notes:
			n += 1
	return n

## The three acts. Each needs its evidence, a trip into the dark, and time you do not have.
static func act(run: TownRun, config: Dictionary, place: String, k: Keeper) -> Dictionary:
	if run.mode != "town":
		return {}
	match place:
		"altar":
			if run.flags.get("pahinga", false):
				return {}
			if count(run, RELICS) < 3:
				return {say = "altar_missing"}
			if k.count("kandila") == 0:
				return {say = "altar_candle"}
			return {say = "altar_done", flag = "pahinga", take = "kandila", quiet = 10.0}
		"desk":
			if run.flags.get("katotohanan", false):
				return {}
			if count(run, PROOFS) < 4:
				return {say = "desk_missing"}
			if not config.get("finale", false):
				return {say = "desk_wait"}
			return {say = "desk_done", flag = "katotohanan"}
		"well":
			if run.flags.get("putol", false):
				return {}
			if not "kasunduan" in run.notes:
				return {say = "well_quiet"}
			if not config.get("finale", false):
				return {say = "well_wait"}
			if k.count("asin") == 0:
				return {say = "well_salt"}
			return {say = "well_done", flag = "putol", take = "asin"}
	return {}

const SAY := {
	"altar_missing": ["May kulang pa.", "An altar with an empty frame. Something of hers belongs here: a photo, a veil, a ring."],
	"altar_candle": ["Kailangan ng kandila.", "Everything is here. She needs a candle."],
	"altar_done": ["Pahinga ka na, Rosa.", "Rest now, Rosa. Somewhere outside, the weeping stops."],
	"desk_missing": ["Radyo ng barangay.", "The captain's desk and the barangay radio. Four proofs would be enough for everyone to hear."],
	"desk_wait": ["Hindi pa ngayon.", "Enough to hang him. Wait for the last night, when every radio is on."],
	"desk_done": ["Pakinggan ninyo ito.", "You press the key and read it all out, to every radio in the barangay."],
	"well_quiet": ["Selyadong balon.", "A sealed well. The cement is older than you. It is cold, even in the rain."],
	"well_wait": ["Hindi pa oras.", "Three handprints in the cement. It is listening. Not tonight."],
	"well_salt": ["Kailangan ng asin.", "Salt the well, and it ends. You need salt."],
	"well_done": ["Bayad na.", "The debt is paid. The salt hisses, and something a long way down lets go."],
}

static func ending(run: TownRun) -> String:
	var rest: bool = run.flags.get("pahinga", false)
	var truth: bool = run.flags.get("katotohanan", false)
	var broken: bool = run.flags.get("putol", false)
	if rest and truth and broken: return "liwayway"
	if rest and truth: return "hustisya"
	if rest: return "pahinga"
	if truth: return "katotohanan"
	if broken: return "putol"
	return "mag_isa" if run.lost.size() >= 3 else "isa_pa"

## The page shown when a run is over. Causes the simulation knows are mapped to endings here.
static func ending_id(cause: String) -> String:
	var id: String = {"alone": "mag_isa"}.get(cause, cause)
	return id if ENDINGS.has(id) else "tatlo"

static func is_good(id: String) -> bool:
	return id in ["liwayway", "hustisya", "pahinga", "katotohanan", "putol", "isa_pa", "dawn"]
