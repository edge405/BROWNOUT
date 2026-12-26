extends "res://world/kit.gd"
const WOOD = ["764836","613d32","654035","805339","58372e"]
const PACK = ["ba2b28","ed9e27","2a9182","405487","b74924"]
const NAMES = ["KAPE","GATAS","ASIN","SUKA","PANCIT"]
var rng := RandomNumberGenerator.new()

func goods(x: float, y: float, z: float, k: int) -> void:
	var color: String = PACK[k%5]
	match k%3:
		0:
			tube(Vector3(x,y+0.09,z),0.048,0.18,"215144")
			tube(Vector3(x,y+0.195,z),0.048,0.045,"215144",0.021)
			tube(Vector3(x,y+0.247,z),0.021,0.065,"215144")
			tube(Vector3(x,y+0.283,z),0.024,0.016,"c4b390")
			tube(Vector3(x,y+0.103,z),0.049,0.084,color)
		1:
			tube(Vector3(x,y+0.085,z),0.069,0.17,"9a9b8a")
			tube(Vector3(x,y+0.085,z),0.070,0.15,color)
			tube(Vector3(x,y+0.109,z),0.071,0.035,"ffdda1")
		2:
			box(Vector3(x,y+0.113,z),Vector3(0.153,0.226,0.074),color)
			box(Vector3(x,y+0.13,z+0.038),Vector3(0.147,0.04,0.003),"ffe1a0")

func _ready() -> void:
	rng.seed = 856
	for i in range(27):
		box(Vector3(-3.12+i*0.24,-0.045,2.4),Vector3(0.237,0.09,5.6),WOOD[rng.randi_range(0,4)])
		box(Vector3(-3.12+i*0.24,1.5,5),Vector3(0.237,3,0.1),"314543")
	box(Vector3(0,2.93,2.3),Vector3(6.6,0.16,6.4),"4b342e")
	for i in range(6):
		box(Vector3(0,2.79,i-0.5),Vector3(6.5,0.15,0.11),"302225")
	box(Vector3(0,0.48,0),Vector3(6.6,0.96,0.42),"472d26")
	for j in range(37):
		box(Vector3(j*0.18-3.24,0.505,0.22),Vector3(0.176,0.9,0.055),WOOD[rng.randi_range(0,4)])
	box(Vector3(0,0.966,0.13),Vector3(6.6,0.085,0.89),"925739")
	box(Vector3(0,0.914,0.566),Vector3(6.6,0.032,0.026),"d68c42")
	for side in [-1,1]:
		box(Vector3(side*3.22,1.45,2.3),Vector3(0.13,3,5.4),"334b4a")
		box(Vector3(side*2.30,1.95,-0.21),Vector3(1.93,2,0.12),"144447")
		for j in range(4):
			var y := 1.02+j*0.415
			box(Vector3(side*2.29,y,0),Vector3(1.81,0.047,0.45),"72472d")
			for k in range(9):
				goods(side*(1.53+k*0.183),y+0.025,0.08,rng.randi_range(0,14))
		for edge in [1.33,3.15]:
			box(Vector3(side*edge,1.89,0.03),Vector3(0.098,1.82,0.39),"51392b")
		for j in range(13):
			box(Vector3(side*3.124,1.42,j*0.41),Vector3(0.06,2.82,0.06),"493730")
		for i in range(3):
			box(Vector3(side*2.80,0.4+i*0.61,2.84),Vector3(0.61,0.065,3.44),"654029")
			for j in range(13):
				goods(side*2.63,0.436+i*0.61,1.4+j*0.24,rng.randi_range(0,14))
		for i in range(2):
			var x: float = side*(1.01+i*0.18)
			for j in range(4-i):
				var y := 2.215-j*0.187
				var idx := (i+j+(2 if side>0 else 0))%5
				box(Vector3(x,y,0.14),Vector3(0.164,0.19,0.036),PACK[idx])
				for h in [-1,1]:
					box(Vector3(x,y+0.082*h,0.159),Vector3(0.163,0.007,0.003),"f7cc7b")
				signboard(NAMES[idx],Vector3(x,y,0.162),31,"fff5cd")
	box(Vector3(0,2.534,0),Vector3(2.71,0.437,0.24),"164846")
	for y in [2.34,2.73]:
		box(Vector3(0,y,0.13),Vector3(2.70,0.023,0.02),"dbb372")
	signboard("T I N D A H A N   N I   L I N A",Vector3(0,2.525,0.13),141,"ffe0a1")
	box(Vector3(0,0.69,0.27),Vector3(1.08,0.29,0.03),"efdaa8")
	signboard("BAWAL  ANG  UTANG",Vector3(0,0.69,0.29),86,"812721")
	for i in range(3):
		goods(-1.03+i*0.13,1.01,0.31,0)
	box(Vector3(0.86,1.06,0.32),Vector3(0.39,0.10,0.29),"22383c")
	box(Vector3(0.86,1.125,0.32),Vector3(0.34,0.033,0.24),"bc9674")
	for i in range(4):
		tube(Vector3(0.825+i*0.03,1.147,0.32),0.016,0.008,"cd9a44")
	street()

func street() -> void:
	box(Vector3(0,-0.076,-6),Vector3(32,0.14,12),"1d2b35")
	for i in range(5):
		var x := i*4.1-7.3
		box(Vector3(x,1.36,-8.45),Vector3(3.76,2.76,2.6),"244455")
		box(Vector3(x,2.865,-8.3),Vector3(4.1,0.16,3.55),"2b3442").rotation.x = 0.17
		box(Vector3(x+0.66,1.12,-7.10),Vector3(1.04,2.24,0.13),"1b2932")
		for k in range(3):
			box(Vector3(x-1.45+k*0.34,1.49,-7.11),Vector3(0.295,0.85,0.064),"+aa693d" if i==2 else "112432")
	for x in [-3.1,3.45]:
		tube(Vector3(x,2.75,-5),0.097,5.5,"182430")
		box(Vector3(x,3.52,-5),Vector3(1.2,0.14,0.14),"172530")
		box(Vector3(x,3.415,-5),Vector3(0.49,0.075,0.26),"+86bde4")
		for j in range(3):
			box(Vector3(x,0.6+j*0.3,-5),Vector3(0.21,0.13,0.21),"af7f24")
	for j in range(12):
		box(Vector3(j*1.7-9,0.005,-4.1),Vector3(0.81,0.012,0.10),"718b8f")
