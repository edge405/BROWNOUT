class_name People
extends RefCounted
## Who can come to the window. Add a person here plus a sculpt in art/sculpt.py.

const NEIGHBOURS: Array[String] = ["berto", "nena", "totoy", "joy", "dado", "ising", "boyet", "tess", "kap"]
const LOLA := "lina"

const ALL := {
	"berto": {name = "Mang Berto", tone = "8a5a3c", coat = "c08a1a", hair = "1a1614", arm = "plain", height = 1.0,
		order_line = "Magandang gabi. Pabili nga ng %s.", thanks = "Salamat, ha. Ingat ka diyan.", refused = "Hoy! Ako 'to, si Berto!"},
	"nena": {name = "Aling Nena", tone = "a87450", coat = "2b7f78", hair = "120d0c", arm = "fine", height = 0.955,
		order_line = "Pabili ng %s, 'nak. Ang lakas ng ulan!", thanks = "Salamat, 'nak. Isara mo na agad.", refused = "Diyos ko, 'nak! Basang-basa na 'ko rito!"},
	"totoy": {name = "Totoy", tone = "94633f", coat = "8e2f28", hair = "0d0b0b", arm = "plain", height = 0.93,
		order_line = "Pabili po ng %s. Inutusan po ako.", thanks = "Salamat po!", refused = "Teka po! Nabasa na po ako, o!"},
	"joy": {name = "Ate Joy", tone = "b27d58", coat = "4f79a8", hair = "17100d", arm = "fine", height = 0.965,
		order_line = "Kauuwi ko lang galing duty. May %s pa?", thanks = "Salamat! Buti bukas pa kayo.", refused = "Huy, sandali! Kapitbahay mo 'ko!"},
	"dado": {name = "Kuya Dado", tone = "754a31", coat = "59623a", hair = "141110", arm = "plain", height = 1.03,
		order_line = "Boss, %s nga. Titirik na 'yung traysikel.", thanks = "Ayos. Salamat, boss.", refused = "Boss naman! Ang lamig dito!"},
	"ising": {name = "Lola Ising", tone = "8f6243", coat = "6d3f86", hair = "77726e", arm = "fine", height = 0.915,
		order_line = "Iho, iha, %s nga. Nanginginig na 'ko.", thanks = "Kaawaan ka ng Diyos.", refused = "Susmaryosep! Matanda na 'ko, o!"},
	"boyet": {name = "Boyet", tone = "7f5236", coat = "33363d", hair = "0e0c0c", arm = "plain", height = 1.01,
		order_line = "Pre, %s. Bilis, malamig.", thanks = "Salamat, pre.", refused = "Pre?! Ano ba 'yan!"},
	"tess": {name = "Aling Tess", tone = "ad7a56", coat = "c0567e", hair = "24140f", arm = "fine", height = 0.95,
		order_line = "Uy, bukas pa! Pabili ng %s, ha.", thanks = "Ay, salamat! Magdasal ka.", refused = "Ay, bastos! Kilala mo 'ko!"},
	"kap": {name = "Kapitan", tone = "8c5d40", coat = "c65a1c", hair = "1c1a1a", arm = "plain", height = 1.02,
		order_line = "Nagroronda lang. %s nga, para sa tanod.", thanks = "Salamat. Isara nang maigi.", refused = "Kapitan 'to! Buksan mo!"},
	"lina": {name = "Lola Lina", tone = "966547", coat = "b9a9ad", hair = "8d8a88", arm = "fine", height = 0.9, print = 3.2,
		order_line = "Apo, ako 'to. Iabot mo ang %s.", thanks = "Salamat, apo. Nakauwi rin.", refused = "Apo... ako 'to..."},
}

static func get_person(id: String) -> Dictionary:
	return ALL[id]
