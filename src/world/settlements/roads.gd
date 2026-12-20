extends RefCounted
const Site := preload("res://src/world/settlements/site.gd")

static func town(b: Site, center: Vector2i) -> void:
	var home := -center.sign()
	for i: int in range(-14,12,4):
		b.put(24,i,0,-2,19)
		b.put(24,-2,0,i,19)
	# Leave each four-stud railway crossing at its original deck height.
	for i: int in range(28,85,4):
		var p := home*i
		b.put(24,p.x-2,0,p.y-2,18)
		if i%12==4:
			b.lamp(p.x+home.y*3,0,p.y+home.x*3)
	b.doc.paths.append([[0,0,0],[home.x*88,0,home.y*88]])
	b.doc.sockets.append({"name":"avenue","at":[home.x*16,0,home.y*16],"normal":[home.x,0,home.y]})

static func promenade(b: Site) -> void:
	b.doc.paths.append([[0,0,20],[-8,0,20],[-8,0,40],[0,0,48]])
	b.doc.sockets.append({"name":"north_gate","at":[0,0,48],"normal":[0,0,-1]})
	for x: int in range(-12,-4,4):
		b.put(20,x,0,20,21,1)
	for z: int in range(28,40,4):
		b.put(24,-10,0,z,21)
		b.put(12,-11,0,z,3)
		b.put(12,-6,0,z,3)
	for x: int in range(-10,2,4):
		b.put(24,x,0,40,21)
	b.put(24,-2,0,44,21)
	for z: int in [29,37,44]:
		for x: int in [-12,-5] if z<44 else [-4,3]:
			b.lamp(x,0,z)

# East gate to Meridian. The last eight studs are a flush rail crossing.
static func express(b: Site) -> void:
	for x in range(28,56,4):
		for z: int in [-4,0]:
			b.put(24,x,0,z,19)
	for z in range(4,140,4):
		for x: int in [48,52]:
			b.put(24,x,0,z,19)
		b.put(12,56,0,z,21)
		if z<48: b.put(12,47,0,z,3)
		if z%16==4:
			b.lamp(57,0,z)
	for x in range(48,56,4):
		b.put(24,x,0,140,19)
	b.put(20,44,0,142,19,1)
	b.put(20,44,0,143,19,1)
	b.doc.paths.append([[28,0,0],[52,0,0],[52,0,142],[44,0,142],[44,0,152]])
