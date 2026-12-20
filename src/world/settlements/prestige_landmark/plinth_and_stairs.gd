extends RefCounted
const Site := preload("res://src/world/settlements/site.gd")

static func build(b: Site) -> void:
	# Two courses provide a solid retaining wall with a polished cap.
	for x: int in range(-28,28,4):
		for z: int in range(84,132,4):
			b.put(8,x,0,z,19)
			var marble := 21 if ((x+z)&4)==0 else 18
			if absi(x+2)>16 or z<88 or z>=124:
				marble = 17 if z%8==0 else 21
			b.put(24,x,3,z,marble)
	for x: int in range(-8,8,2):
		b.put(13,x,0,81,18)
		b.put(10,x,0,83,18,1)
		b.put(43,x,1,81,21,2)
	for x: int in range(-8,8,4):
		b.put(12,x,0,80,19,1)
	for side: int in [-1,1]:
		var inner := -10 if side<0 else 8
		for z: int in range(80,84):
			b.put(2,inner,0,z,19,1)
			b.put(58,inner,3,z,3)
		b.lamp(inner,6,82)
		for edge: int in range(10,28,2):
			var x := edge if side>0 else -edge-2
			b.put(30,x,4,84,21)
			if edge%6==0:
				b.put(44,x,10,84,3)
		for z: int in range(86,132,2):
			var x := 27 if side>0 else -28
			b.put(30,x,4,z,21,1)
		for at: int in [12,20]:
			var x := at if side>0 else -at-4
			for c: int in [0,2]:
				b.put(36,x+c,0,81,19)
				b.put(39,x+c,3,81,22 if c else 8)
