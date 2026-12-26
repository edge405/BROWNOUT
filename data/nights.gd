class_name Nights
extends RefCounted
## Difficulty lives here. Every night teaches one new thing, then mixes it with the old ones.

const TELLS := {
	"hands": {rule = "Dalawa lang ang kamay ng tao.", en = "People have two hands. Count them.", lesson = "It had a third hand."},
	"dry": {rule = "Umuulan. Ang tao, basa.", en = "It is raining. People are wet.", lesson = "It was dry. Nobody walks here dry tonight."},
	"again": {rule = "'Pag nabentahan mo na, hindi na babalik.", en = "Nobody you served comes back the same night. Check the listahan.", lesson = "You had already served that face tonight."},
	"leaf": {rule = "Ilawan ang bayad. Baka dahon.", en = "Shine your light on the money. It may be leaves.", lesson = "The money was leaves. Your light shows it."},
}

const STORY: Array[Dictionary] = [
	{title = "Unang Gabi", length = 200.0, quota = 45, par = 7500, tells = {hands = 1.0}, teach = "hands", human = 0.55, patience = 46.0, gap = 4.5, latent = 0.0, hide = 0.0, twin = 0.0, double = 0.0, generator = false, tiktik = 0.0, corner = 10.0, fake = 0},
	{title = "Ikalawang Gabi", length = 215.0, quota = 60, par = 13500, tells = {hands = 1.0, dry = 1.3}, teach = "dry", human = 0.52, patience = 40.0, gap = 4.0, latent = 0.35, hide = 0.25, twin = 0.25, double = 0.0, generator = true, tiktik = 0.0, corner = 10.0, fake = 0},
	{title = "Ikatlong Gabi", length = 230.0, quota = 70, par = 15000, tells = {hands = 1.0, dry = 1.0, again = 1.4}, teach = "again", human = 0.50, patience = 37.0, gap = 3.6, latent = 0.45, hide = 0.30, twin = 0.40, double = 0.15, generator = true, tiktik = 44.0, corner = 9.0, fake = 0},
	{title = "Ikaapat na Gabi", length = 245.0, quota = 80, par = 16500, tells = {hands = 1.0, dry = 1.0, again = 1.0, leaf = 1.5}, teach = "leaf", human = 0.48, patience = 34.0, gap = 3.2, latent = 0.55, hide = 0.35, twin = 0.55, double = 0.35, generator = true, tiktik = 36.0, corner = 8.0, fake = 1},
	{title = "Huling Gabi", length = 260.0, quota = 85, par = 17500, tells = {hands = 1.0, dry = 1.0, again = 1.0, leaf = 1.0}, teach = "", human = 0.46, patience = 31.0, gap = 2.8, latent = 0.65, hide = 0.40, twin = 0.70, double = 0.45, generator = true, tiktik = 30.0, corner = 7.0, fake = 2, lola = true},
]

static func story(index: int) -> Dictionary:
	return STORY[clampi(index, 0, STORY.size() - 1)].duplicate(true)

static func daily() -> Dictionary:
	var c := story(3)
	c.merge({title = "Hamon ng Araw", length = 300.0, quota = 90, par = 14000, teach = "", lola = false}, true)
	return c

## Endless keeps tightening, with floors that stay humanly possible.
static func endless(wave: int) -> Dictionary:
	var c := story(mini(wave + 1, 3))
	var over := maxi(0, wave - 2)
	c.title = "Oras %d" % (wave + 1)
	c.length = 150.0
	c.quota = 35 + mini(wave * 3, 30)
	c.par = 6000 + mini(wave, 8) * 700
	c.teach = ""
	c.lola = false
	c.patience = maxf(15.0, c.patience - over * 2.0)
	c.gap = maxf(1.2, c.gap - over * 0.25)
	c.double = minf(0.7, c.double + over * 0.06)
	c.latent = minf(0.8, c.latent + over * 0.05)
	if wave >= 1:
		c.tiktik = maxf(14.0, (48.0 if wave == 1 else c.tiktik) - over * 2.0)
		c.corner = maxf(4.0, c.corner - over * 0.5)
	return c

static func for_run(mode: String, index: int) -> Dictionary:
	match mode:
		"daily": return daily()
		"endless": return endless(index)
	return story(index)
