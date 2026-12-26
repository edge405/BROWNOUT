extends "res://world/kit.gd"

const COATS = ["b77b1d", "2c7068", "8c443b", "42566c", "76603b"]

func hand(x: float, y: float, cloth: String, skin: String) -> void:
	oval(Vector3(x,y+0.085,0.27),Vector3(0.133,0.133,0.53),cloth).rotation.x = 0.31
	oval(Vector3(x,y,0.57),Vector3(0.109,0.053,0.128),skin)
	for j in range(4):
		var length_f := [0.066,0.089,0.096,0.078][j] as float
		oval(Vector3(x-0.037+j*0.024,y-0.011,0.612+length_f/2),Vector3(0.022,0.026,length_f),skin)
	oval(Vector3(x-signf(x)*0.052,y,0.59),Vector3(0.032,0.032,0.086),skin).rotation.y = -signf(x)*0.62

func build(variant: int, mimic: bool) -> void:
	var cloth: String = COATS[variant%COATS.size()]
	var skin := "b58264" if variant%2==0 else "996547"
	tube(Vector3(0,0.84,0),0.29,1.02,cloth,0.21)
	oval(Vector3(0,1.32,0),Vector3(0.59,0.36,0.38),cloth)
	oval(Vector3(0,1.606,-0.025),Vector3(0.46,0.565,0.47),cloth)
	oval(Vector3(0,1.585,0.033),Vector3(0.392,0.47,0.357),"16181c")
	oval(Vector3(0,1.56,0.139),Vector3(0.268,0.349,0.249),skin)
	oval(Vector3(0,1.693,0.136),Vector3(0.29,0.143,0.27),"231c1c")
	oval(Vector3(0,1.543,0.251),Vector3(0.035,0.068,0.047),skin)
	box(Vector3(0,1.484,0.251),Vector3(0.069,0.007,0.005),"482526")
	for side in [-1,1]:
		oval(Vector3(side*0.052,1.59,0.251),Vector3(0.039,0.015,0.01),"1b161b")
		oval(Vector3(side*0.052,1.59,0.256),Vector3(0.006,0.006,0.004),"+947b60")
		box(Vector3(side*0.052,1.618,0.243),Vector3(0.055,0.008,0.012),"382621").rotation.z = side*0.05
		oval(Vector3(side*0.26,1.205,0.025),Vector3(0.158,0.376,0.175),cloth).rotation.z = side*0.18
		hand(side*0.285,1.036,cloth,skin)
		box(Vector3(side*0.09,1.30,0.173),Vector3(0.008,0.165,0.008),"dad1b1")
	if mimic:
		hand(0,1.036,"372939","8b798a")
