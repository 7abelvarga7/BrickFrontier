extends RefCounted
const Kit := preload("res://src/world/kit.gd")
const DARK := Color("171f2d")
const SKY := Color("739fc1")
const RED := Color("ba202d")
const CREAM := Color("ffe6af")
const METAL := Color("8797a0")

static func motorcycle(k:Kit,g:Kit) -> void:
	for s:int in [-1,1]:
		var z:=s*1.22
		k.drum(Vector3(0,0.62,z),0.62,0.46,DARK,Kit.Z,false,-1,14)
		k.drum(Vector3(0,0.62,z),0.39,0.48,METAL,Kit.Z,false,-1,12)
		k.drum(Vector3(0,0.62,z),0.22,0.54,DARK,Kit.Z,false,-1,8)
		k.box(Vector3(s*0.29,1.08,-1.01),Vector3(0.13,1.31,0.14),METAL,Vector3(0.42,0,0))
		k.box(Vector3(s*0.29,0.66,0.72),Vector3(0.12,0.16,1.26),DARK)
		k.drum(Vector3(s*0.43,0.59,0.62),0.115,1.52,METAL,Kit.X,false,-1,8)
		k.box(Vector3(s*0.44,1.07,1.04),Vector3(0.34,0.56,0.91),Kit.WHITE)
		k.box(Vector3(s*0.44,1.33,1.04),Vector3(0.36,0.13,0.93),DARK)
		k.box(Vector3(s*0.39,1.21,1.52),Vector3(0.25,0.15,0.09),Kit.RED,Vector3.ZERO,true)
		k.box(Vector3(s*0.27,1.36,-1.04),Vector3(0.22,0.13,0.2),Kit.BLUE if s<0 else Kit.RED,Vector3.ZERO,true)
		k.box(Vector3(s*0.38,1.17,0.15),Vector3(0.21,0.45,0.58),DARK)
		k.box(Vector3(s*0.36,1.75,-0.41),Vector3(0.21,0.22,0.75),Color("294670"),Vector3(0.25,0,0))
		k.box(Vector3(s*0.51,1.91,-0.81),Vector3(0.17,0.22,0.1),METAL)
	k.box(Vector3(0,0.89,0),Vector3(0.67,0.59,1.47),DARK)
	for j in 3:
		k.box(Vector3(0,0.67+j*0.14,-0.24),Vector3(0.74,0.075,0.57),METAL)
	k.box(Vector3(0,1.22,-0.49),Vector3(0.68,0.44,0.71),Kit.WHITE,Vector3(0.21,0,0))
	k.box(Vector3(0,1.28,0.52),Vector3(0.62,0.19,1.54),DARK)
	k.box(Vector3(0,1.66,-0.78),Vector3(1.05,0.1,0.15),DARK)
	k.drum(Vector3(0,1.5,-1.03),0.21,0.22,CREAM,Kit.X,true,-1,10)
	g.box(Vector3(0,1.9,-1),Vector3(0.83,0.68,0.09),SKY,Vector3(0.34,0,0))
	k.box(Vector3(0,1.69,0.05),Vector3(0.62,0.74,0.54),Color("294670"),Vector3(-0.25,0,0))
	k.drum(Vector3(0,2.24,-0.13),0.37,0.55,Kit.WHITE,Vector3.ZERO,false,0.32,10)
	k.drum(Vector3(0,2.24,-0.15),0.38,0.23,DARK,Vector3.ZERO,false,-1,10)

static func coach(k:Kit,g:Kit,id:int) -> void:
	var train:=id==10
	var levels:=2 if id==8 else 1
	var tint:=RED if id==8 else (Color("147fb5") if train else Color("137976"))
	var d:=4.98 if train else 4.48
	var roof:=1.23+levels*1.69
	var accent:=Kit.WHITE if train else CREAM
	k.box(Vector3(0,0.72,0),Vector3(2.42,1.04,2*d),Kit.WHITE if train else tint)
	for s:int in [-1,1]:
		if not train:
			for z:float in [-3.02,2.17,3.3]:
				k.drum(Vector3(s*1.21,0.54,z),0.54,0.34,DARK,Kit.Z,false,-1,12)
				k.drum(Vector3(s*1.39,0.54,z),0.31,0.05,METAL,Kit.Z,false,-1,8)
		else:
			k.box(Vector3(s*1.04,0.12,0),Vector3(0.26,0.24,2*d-0.8),DARK)
		k.box(Vector3(s*1.22,1.13,0),Vector3(0.05,0.14,2*d),accent)
		k.box(Vector3(0,0.54,s*d),Vector3(2.46,0.21,0.17),DARK)
		k.box(Vector3(s*0.86,0.87,-d),Vector3(0.44,0.24,0.13),CREAM,Vector3.ZERO,true)
		k.box(Vector3(s*0.87,0.88,d),Vector3(0.23,0.42,0.12),Kit.RED,Vector3.ZERO,true)
		k.box(Vector3(s*1.36,2.16,-d+0.18),Vector3(0.35,0.4,0.15),DARK)
		for j in levels:
			var y:=1.23+j*1.69
			k.box(Vector3(0,y+0.21,s*d),Vector3(2.41,0.43,0.13),tint)
			if train and s>0:
				for half:int in [-1,1]:
					var mid:=half*(d+0.69)*0.5
					k.box(Vector3(s*1.17,y+0.23,mid),Vector3(0.1,0.48,d-0.69),tint)
					g.box(Vector3(s*1.13,y+0.9,mid),Vector3(0.06,0.9,d-0.74),SKY)
			else:
				k.box(Vector3(s*1.17,y+0.23,0),Vector3(0.1,0.48,2*d),tint)
				g.box(Vector3(s*1.13,y+0.9,0),Vector3(0.06,0.9,2*d-0.1),SKY)
			k.box(Vector3(s*1.17,y+1.49,0),Vector3(0.1,0.38,2*d),tint)
			g.box(Vector3(0,y+0.88,s*d),Vector3(2.22,0.97,0.06),SKY)
			for i in 8:
				var z:=lerpf(-d,d,i/7.0)
				k.box(Vector3(s*1.16,y+0.88,z),Vector3(0.14,0.9,0.16),DARK)
				if i<7 and (id!=8 or i<5 or s<0) and not (train and s>0 and i==3):
					var seat:=Vector3(s*0.69,y+0.21,z+0.64)
					k.box(seat,Vector3(0.66,0.29,0.61),DARK)
					k.box(seat+Vector3(0,0.34,0.25),Vector3(0.66,0.76,0.15),Color("33496a"))
			k.box(Vector3(0,y+1.61,s*d),Vector3(2.4,0.19,0.14),accent)
	for j in levels:
		var y:=1.23+j*1.69
		k.box(Vector3(0,y+1.56,0),Vector3(2.26,0.26,2*d),tint)
		k.box(Vector3(0,y+1.39,0),Vector3(0.23,0.06,d*1.5),CREAM,Vector3.ZERO,true)
	if levels==2:
		for i in 8:
			k.box(Vector3(0.63,1.28+i*0.2,d-2.41+i*0.27),Vector3(0.8,0.2,0.3),METAL)
	k.box(Vector3(0,roof+0.05,0),Vector3(2.43,0.17,2*d),accent)
	k.box(Vector3(0,roof+0.23,1.47),Vector3(1.56,0.21,2.41),METAL)
	k.box(Vector3(0,2.66,-d-0.03),Vector3(2.34,0.38,0.12),DARK)
	# LED route glyphs A1, B2, M1.
	const Boards:=preload("res://src/world/signage/boards.gd")
	var route:="M1" if train else ("B2" if levels==2 else "A1")
	for n in 2:
		var glyph:Array=Boards.ABC[route[n]]
		for y in 7:
			for x in 5:
				if glyph[y] & (16>>x):
					k.box(Vector3((5-n*6-x)*0.074,2.66+(3-y)*0.047,-d-0.103),Vector3(0.06,0.038,0.04),Kit.GOLD,Vector3.ZERO,true)

static func barge(k:Kit,g:Kit) -> void:
	k.box(Vector3.ZERO,Vector3(3.2,0.65,11),Color("194462"))
	k.box(Vector3(0,0.37,0),Vector3(3.29,0.12,11.12),RED)
	k.box(Vector3(0,0.52,4),Vector3(2.6,0.26,2),Kit.WHITE)
	g.box(Vector3(0,0.98,4),Vector3(2.48,0.66,1.96),SKY)
	k.box(Vector3(0,1.34,4),Vector3(2.61,0.14,2.1),Kit.WHITE)
	for s:int in [-1,1]:
		k.box(Vector3(s*1.14,0.94,4),Vector3(0.16,0.79,0.21),DARK)
		k.box(Vector3(s*1.12,1.46,4),Vector3(0.2,0.1,0.2),Kit.RED if s<0 else Kit.CYAN,Vector3.ZERO,true)
		for j in 3:
			k.box(Vector3(s*0.68,0.91,j*2.4-3.78),Vector3(1.3,1,2.31),[Kit.ORANGE,Kit.GOLD,Kit.BLUE][(j+s+3)%3])
