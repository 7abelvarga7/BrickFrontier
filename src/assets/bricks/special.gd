extends RefCounted

const Kit := preload("res://src/world/kit.gd")

# Local dimensions are in physical units. Keep decorative detail inside the
# snapped envelope apart from mating studs, which seat in the underside above.
static func draw(k: Kit, id: int, d: Vector3, c: Color, lod: int) -> void:
	var shadow := c.darkened(0.38)
	var steel := Color("a6b0bd")
	var radius := minf(d.x,d.z)*0.478
	var s := d-Vector3.ONE*0.018
	match id:
		42:
			k.box(Vector3(-0.5,0,0),Vector3(0.98,s.y,s.z),c)
			k.box(Vector3(0.5,0,-0.5),Vector3(0.98,s.y,0.98),c)
			if not lod:
				for p: Vector2 in [Vector2(-0.5,-0.5),Vector2(-0.5,0.5),Vector2(0.5,-0.5)]:
					k.drum(Vector3(p.x,0.69,p.y),0.29,0.2,c)
		43:
			for i in 3:
				k.box(Vector3(0,-0.4+i*0.2,1-i),Vector3(s.x,0.388+i*0.4,0.988),c)
				k.box(Vector3(0,-0.28+i*0.4,1.482-i),Vector3(s.x,0.093,0.031),shadow)
		44,45:
			k.drum(Vector3.ZERO,radius,s.y,c,Vector3.ZERO,false,0.14 if id==45 else radius,12)
			if not lod and id==44:
				k.drum(Vector3.UP*0.69,0.294,0.21,c)
		46:
			for side: int in [-1,1]:
				k.drum(Vector3(side*0.83,0,0),0.147,s.y,c)
			for i in 6:
				k.drum(Vector3(0,(i-2.5)*0.62,0),0.104,1.55,c,Kit.Z)
		47,48:
			k.drum(Vector3.ZERO,0.322,s.y,c)
			for side: int in [-1,1]:
				k.drum(Vector3.UP*side*(s.y/2-0.09),0.434,0.168,shadow)
			if id==48:
				k.drum(Vector3.RIGHT*0.455,0.328,0.94,c,Kit.Z)
				k.drum(Vector3.RIGHT*0.899,0.435,0.183,shadow,Kit.Z)
				k.drum(Vector3.BACK*0.455,0.328,0.94,c,Kit.X)
		49:
			k.box(Vector3.DOWN*0.092,Vector3(s.x,0.2,s.z),shadow)
			for i in 6:
				k.box(Vector3(0,0.06,(i-2.5)*0.318),Vector3(1.9,0.12,0.2),c,Vector3(0.47,0,0))
		50:
			k.drum(Vector3.DOWN*0.29,0.377,0.2,shadow)
			for i in range(-1,2):
				k.drum(Vector3(i*0.215,0.025,0),0.127,0.658,c,-Kit.Z*i*0.2,false,0.04,6)
		51:
			k.drum(Vector3.DOWN*0.3,0.945,0.58,shadow,Vector3.ZERO,false,0.81,7)
			k.drum(Vector3.UP*0.27,0.847,0.62,c,Vector3.ZERO,false,0.5,7)
			if not lod:
				k.drum(Vector3.UP*0.687,0.29,0.215,c)
		52,53:
			k.box(Vector3.DOWN*0.09,Vector3(s.x,0.201,0.25),Color("497034"))
			for i in range(-1,2):
				if id==52:
					k.drum(Vector3(i*0.487,0,0),0.471,0.259,c,Vector3.ZERO,false,-1,8)
				else:
					k.drum(Vector3(i,0,0),0.46,0.272,c,Vector3.ZERO,false,-1,7)
					k.drum(Vector3(i,0.145,0),0.157,0.08,Kit.GOLD)
		54,56,82:
			k.box(Vector3.ZERO,s*Vector3(0.94,0.84,0.94),c)
			for side: int in [-1,1]:
				k.box(Vector3.UP*side*s.y*0.45,s*Vector3(1,0.097,1),shadow)
				k.box(Vector3.RIGHT*side*s.x*0.315,s*Vector3(0.065,0.91,0.979),steel)
			if id==82:
				k.box(Vector3.BACK*s.z*0.483,s*Vector3(0.24,0.31,0.03),Kit.GOLD)
		55:
			for side: int in [-1,1]:
				k.box(Vector3.RIGHT*side*0.68,Vector3(0.153,0.38,s.z),steel)
			for i in 4:
				k.box(Vector3(0,-0.087,i-1.5),Vector3(s.x,0.18,0.44),c)
		57:
			k.drum(Vector3.UP*1.04,0.14,1.98,steel,Kit.Z)
			k.box(Vector3.DOWN*0.065,Vector3(1.75,2.1,0.142),c)
			for i in 3:
				k.box(Vector3((i-1)*0.302,0,0),Vector3(0.23,1.32-absf(i-1)*0.51,0.158),Kit.GOLD)
		58:
			k.drum(Vector3.ZERO,0.281,0.95,c,Vector3.ZERO,false,0.173)
			for side: int in [-1,1]:
				k.box(Vector3.UP*side*0.483,Vector3(0.9,0.213,0.9),c)
		59:
			k.drum(Vector3.ZERO,0.45,0.371,c,Vector3.ZERO,false,0.25)
			k.drum(Vector3.UP*0.167,0.179,0.055,Kit.CYAN,Vector3.ZERO,true)
		60:
			k.box(Vector3.ZERO,s*Vector3(1,0.93,1),c)
			k.box(Vector3.DOWN*s.y*0.39,s*Vector3(0.95,0.21,0.97),shadow)
			for side: int in [-1,1]:
				k.box(Vector3.RIGHT*s.x*side*0.364,s*Vector3(0.141,0.96,0.94),steel)
		61,80:
			k.box(Vector3.DOWN*s.y*0.36,s*Vector3(0.97,0.243,0.98),c)
			k.box(Vector3.BACK*s.z*0.359,s*Vector3(0.924,0.99,0.236),c)
			for side: int in [-1,1]:
				k.box(Vector3.RIGHT*s.x*side*0.414,s*Vector3(0.162,0.26,0.89),shadow)
			if id==80:
				k.box(Vector3.UP*s.y*0.086,s*Vector3(0.79,0.696,0.89),Color("76c6ea"))
				k.box(Vector3.UP*s.y*0.418,s*Vector3(0.919,0.159,0.95),c)
		62,63,71,81:
			var r := minf(s.y,s.z)*0.464
			k.drum(Vector3.ZERO,r,s.x*0.84,Kit.INK,Kit.Z)
			k.drum(Vector3.ZERO,r*0.68,s.x*0.94,steel,Kit.Z)
			k.drum(Vector3.ZERO,r*(0.39 if id==63 else 0.47),s.x,c,Kit.Z)
			if not lod:
				for i in 14:
					var a := i*TAU/14
					k.box(Vector3.UP.rotated(Vector3.RIGHT,a)*r,Vector3(s.x*0.8,r*0.092,r*0.21),Color("344156"),Vector3(a,0,0))
		64,78:
			k.drum(Vector3.ZERO,radius*0.45,s.y,steel)
			if id==78:
				k.box(Vector3.DOWN*s.y*0.39,s*Vector3(1,0.21,1),c)
			else:
				for i in 5:
					k.drum(Vector3.UP*(i-2)*s.y*0.2,radius,s.y*0.121,c)
		65:
			k.box(Vector3.ZERO,s*Vector3(1,1,0.7),shadow)
			for side: int in [-1,1]:
				k.drum(Vector3(side*s.x*0.257,0,0),minf(s.y,s.x/2)*0.44,s.z,Kit.CYAN,Kit.X,true)
		66,70,75:
			var vertical := id==75
			var axis := Vector3.DOWN if vertical else Vector3.BACK
			var rot := Vector3.ZERO if vertical else Kit.X
			var length := s.y if vertical else s.z
			var r := minf(s.x,s.z if vertical else s.y)*0.476
			k.drum(Vector3.ZERO,r*0.9,length*0.91,c,rot)
			for i in 3:
				k.drum(axis*length*(0.134+i*0.124),r,length*0.072,steel,rot)
			k.drum(axis*length*0.451,r*0.76,length*0.09,Kit.CYAN,rot,true)
		67,68,73:
			k.box(Vector3.ZERO,s*Vector3(0.99,0.95,0.8),c)
			k.box(Vector3.FORWARD*s.z*0.418,s*Vector3(0.85,0.87,0.15),shadow)
			if id==67:
				k.box(Vector3.RIGHT*s.x*0.414,s*Vector3(0.098,1,0.94),Kit.GOLD)
		69,74,79:
			var vertical := id==79
			var diameter := minf(s.x,s.z if vertical else s.y)
			var length := s.y if vertical else s.z
			var rot := Vector3.ZERO if vertical else Kit.X
			k.drum(Vector3.ZERO,diameter*0.104,length,steel,rot)
			for i in 2:
				var turn := Vector3(0,PI/2*i,0) if vertical else Kit.Z*i
				k.box(Vector3.ZERO,Vector3(diameter*0.986,length*0.185,diameter*0.078) if vertical else Vector3(diameter*0.986,diameter*0.078,length*0.185),c,turn)
		72,84:
			k.box(Vector3.ZERO,s*Vector3(0.947,0.8,0.884),c)
			k.box(Vector3.UP*s.y*0.359,s*Vector3(1,0.22,0.979),steel)
			if id==84:
				k.drum(Vector3.ZERO,minf(s.x,s.y)*0.48,s.z,c,Kit.X)
		76,77:
			k.drum(Vector3.ZERO,radius*0.671,s.y*0.93,Kit.CYAN,Vector3.ZERO,true)
			for i in range(-1,2):
				k.drum(Vector3.UP*i*s.y*0.393,radius,s.y*0.182,c if i or id==76 else Kit.GOLD)
		83:
			k.box(Vector3.BACK*s.z*0.21,s*Vector3(0.32,0.67,0.57),steel)
			k.drum(Vector3.FORWARD*s.z*0.23,minf(s.x,s.z*0.5)*0.473,s.y,c)
