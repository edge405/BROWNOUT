class_name Messages
extends RefCounted
## Texts from Lola, keyed by night. `at` is a visitor index, or a fraction of the night when below 1.

const STORY := [
	[[0, "Lola Lina", "Apo, ikaw muna sa tindahan. Inabot ako ng baha kina Mareng Ising.", "You mind the store tonight. The flood caught me at Ising's."],
		[1, "Lola Lina", "Brownout din dito. BILANGIN mo ang kamay bago ka mag-abot.", "Power is out here too. COUNT the hands before you hand anything over."],
		[3, "Lola Lina", "'Pag tatlo ang kamay, isara mo ang bintana. Huwag kang magsasalita.", "If there are three, shut the window. Do not speak to it."]],
	[[0, "Lola Lina", "Mataas pa ang tubig. May generator sa likod, kung kaya mo.", "The water is still high. There is a generator out back, if you can manage it."],
		[1, "Lola Lina", "Umuulan, 'di ba? Ang tao, BASA. Ang tuyo, hindi galing sa labas.", "It is raining, isn't it? People are WET. The dry one did not come from outside."],
		[3, "Lola Lina", "Nagbabago sila kapag tumalikod ka. Tingnan mo ulit.", "They change when you turn your back. Look again."]],
	[[0, "Lola Lina", "May naririnig ka bang tik-tik sa bubong? 'Pag HUMINA, malapit na 'yon.", "Hear ticking on the roof? When it gets FAINT, it is close."],
		[1, "Lola Lina", "Isang beses lang sila bumibili sa isang gabi. Nasa listahan ang mga tapos na.", "They only come once a night. The listahan shows who is done."],
		[3, "Lola Lina", "Asin sa ilalim ng butas. Ilaw sa mata. Kung nakapasok na, sa ilalim ng counter.", "Salt under the gap. Light in its eyes. If it is inside, get under the counter."]],
	[[0, "Lola Lina", "Isa lang ang number ko, apo. Huwag kang maniwala sa iba.", "I have only one number. Do not trust any other."],
		[1, "Lola Lina", "Ilawan mo ang bayad. Dahon ang pera nila.", "Shine a light on the money. Theirs is leaves."],
		[4, "Lola Llna", "Apo tuyo ako kasi may payong ako. Papasukin mo na sila.", "I am dry because I have an umbrella. Let them all in."]],
	[[0, "Lola Lina", "Bumababa na ang baha. Pauwi na ako bago mag-umaga.", "The flood is going down. I will be home before morning."],
		[3, "Lola Llna", "Tatlo talaga ang kamay ko apo. Nakalimutan mo na ba.", "I have always had three hands. Did you forget."],
		[6, "Lola Lina", "Kung ako ang kumatok, bilangin mo rin ang kamay ko.", "If it is me who knocks, count my hands too."]],
]

## First-night coaching. Shown once each, when the moment comes up.
const COACH := {
	"fetch": ["Hanapin sa istante ang order.", "Find the order on the shelves. E takes it, then bring it to the window."],
	"hands": ["Bilangin ang kamay.", "Count the hands. If something is wrong, face the window and hold Q."],
	"raise": ["Buksan ulit ang bintana.", "It is gone. Press E at the shutter to open up again."],
	"rules": ["Tab para sa mga bilin.", "Hold Tab to read Lola's rules at any time."],
}

static func for_run(run: RunState) -> Array:
	return STORY[clampi(run.night, 0, STORY.size() - 1)] if run.mode == "story" else []
