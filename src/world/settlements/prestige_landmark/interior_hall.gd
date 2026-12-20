extends RefCounted
const Site := preload("res://src/world/settlements/site.gd")

static func build(b: Site) -> void:
	for side: int in [-1,1]:
		var x := -12 if side<0 else 8
		# Two straight flights, each rising fifteen plates to a one-plate landing.
		for i: int in 5:
			for dx: int in [0,2]:
				b.put(43,x+dx,4+i*3,101+i*3,21,2)
				for course: int in i:
					b.put(5,x+dx,4+course*3,101+i*3,19)
					b.put(2,x+dx,4+course*3,103+i*3,19,1)
		for z: int in range(92,116,4):
			b.put(1055,-14 if side<0 else 13,4,z,21,1)
			b.put(4,-14 if side<0 else 13,16,z,19)
			b.put(12,-14 if side<0 else 13,19,z,3)
		for x0: int in [4,8]:
			var px := x0 if side>0 else -x0-4
			b.put(1055,px,4,118,9)
			b.put(4,px,16,118,19,1)
		for z: int in [92,97]:
			var px := -10 if side<0 else 8
			b.put(36,px,4,z,19)
			b.put(13,px,7,z,3)
			b.put(35 if z==92 else 77,px,8,z,6)
		for z: int in [93,98]:
			b.bench(-6 if side<0 else 2,4,z)
	for x: int in range(-12,12,4):
		b.put(24,x,19,116,21)
		b.put(23,x,19,120,7,1)
		b.put(23,x,20,120,21,1)
		if x>=-8 and x<8:
			for dx: int in [0,2]:
				b.put(30,x+dx,20,116,3)
		b.put(1055,x,20,121,21)
		b.put(4,x,32,121,7,1)
		b.put(12,x,35,121,3,1)
	# Pendant with overlapping concentric colour bands on successive layers.
	for y: int in range(25,58,3):
		b.put(47,0,y,106,3)
	b.put(77,-1,22,105,6)
	for j: int in 5:
		for i: int in 4:
			var p := Vector2i(-3+j,-3)
			for k: int in i:
				p = Vector2i(-p.y-1,p.x)
			b.put(1088,p.x,20,106+p.y,6)
			b.put(45,p.x,17,106+p.y,3)
	for x: int in [-2,0]:
		for z: int in [104,106]:
			b.put(5,x,13,z,2)
			b.put(13,x,16,z,3)
	for x: int in range(-6,6):
		var r := roundi(sqrt(maxf(0,1.0-pow((x+0.5)/6,2)))*3)
		for s: int in [-1,1]:
			b.put(17,x,14+floori(x*0.35),106+s*r,3)
