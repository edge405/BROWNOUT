class_name People
extends RefCounted
## Who can come to the window. A person needs a row here and a figure from art/blender/people.py.
## Colours: tone is skin, coat is the main garment, under is trousers or shorts, extra is a towel or shawl.

const NEIGHBOURS: Array[String] = ["berto", "nena", "totoy", "joy", "dado", "ising", "boyet", "tess", "kap"]
const LOLA := "lina"

const ALL := {
	"berto": {name = "Mang Berto", tone = "8a5a3c", coat = "c08a1a", hair = "1a1614", grey = 0.8, age = 0.75, rubber = 1.0, under = "2f3646", feet = "2d5fa8", height = 1.0, mood = "sad",
		order_line = "Magandang gabi. Pabili nga ng %s.", thanks = "Salamat, ha. Ingat ka diyan.", refused = "Hoy! Ako 'to, si Berto!"},
	"nena": {name = "Aling Nena", tone = "a87450", coat = "3f8f86", hair = "120d0c", female = true, age = 0.35, print = 2.6, extra = "d8d4c8", feet = "b0405e", height = 0.955, mood = "raise",
		order_line = "Pabili ng %s, 'nak. Ang lakas ng ulan!", thanks = "Salamat, 'nak. Isara mo na agad.", refused = "Diyos ko, 'nak! Basang-basa na 'ko rito!"},
	"totoy": {name = "Totoy", tone = "94633f", coat = "a8322a", hair = "0d0b0b", under = "a8322a", feet = "1f1f22", height = 0.93, mood = "raise",
		order_line = "Pabili po ng %s. Inutusan po ako.", thanks = "Salamat po!", refused = "Teka po! Nabasa na po ako, o!"},
	"joy": {name = "Ate Joy", tone = "b27d58", coat = "5f8fb8", hair = "17100d", female = true, under = "5f8fb8", feet = "d8d8d8", height = 0.965, mood = "sad",
		order_line = "Kauuwi ko lang galing duty. May %s pa?", thanks = "Salamat! Buti bukas pa kayo.", refused = "Huy, sandali! Kapitbahay mo 'ko!"},
	"dado": {name = "Kuya Dado", tone = "754a31", coat = "6b6f52", hair = "141110", age = 0.3, under = "2b3444", extra = "dedacd", cap = "8a2a22", feet = "3a2a20", height = 1.03, mood = "angry",
		order_line = "Boss, %s nga. Titirik na 'yung traysikel.", thanks = "Ayos. Salamat, boss.", refused = "Boss naman! Ang lamig dito!"},
	"ising": {name = "Lola Ising", tone = "8f6243", coat = "8a6a96", hair = "3a3634", grey = 1.0, female = true, age = 1.15, print = 3.4, extra = "4a3a4e", feet = "5a3a2a", height = 0.915, mood = "sad",
		order_line = "Iho, iha, %s nga. Nanginginig na 'ko.", thanks = "Kaawaan ka ng Diyos.", refused = "Susmaryosep! Matanda na 'ko, o!"},
	"boyet": {name = "Boyet", tone = "7f5236", coat = "3b3f49", hair = "0e0c0c", under = "3a4356", feet = "1f1f22", height = 1.01, mood = "angry",
		order_line = "Pre, %s. Bilis, malamig.", thanks = "Salamat, pre.", refused = "Pre?! Ano ba 'yan!"},
	"tess": {name = "Aling Tess", tone = "ad7a56", coat = "c0567e", hair = "24140f", female = true, age = 0.25, print = 2.2, feet = "c84a7a", height = 0.95, mood = "raise",
		order_line = "Uy, bukas pa! Pabili ng %s, ha.", thanks = "Ay, salamat! Magdasal ka.", refused = "Ay, bastos! Kilala mo 'ko!"},
	"kap": {name = "Kapitan", tone = "8c5d40", coat = "c65a1c", hair = "1c1a1a", grey = 0.3, age = 0.5, under = "2b3040", shirt = "c9c4b8", cap = "1f3260", feet = "3a2a20", height = 1.02, mood = "angry",
		order_line = "Nagroronda lang. %s nga, para sa tanod.", thanks = "Salamat. Isara nang maigi.", refused = "Kapitan 'to! Buksan mo!"},
	"lina": {name = "Lola Lina", tone = "966547", coat = "c9c2c0", hair = "3a3634", grey = 1.0, female = true, age = 1.0, print = 3.2, feet = "8a7a70", height = 0.9, mood = "smile",
		order_line = "Apo, ako 'to. Iabot mo ang %s.", thanks = "Salamat, apo. Nakauwi rin.", refused = "Apo... ako 'to..."},
}

static func get_person(id: String) -> Dictionary:
	return ALL[id]
