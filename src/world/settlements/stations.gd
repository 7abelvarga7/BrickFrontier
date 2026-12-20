extends RefCounted
const Site := preload("res://src/world/settlements/site.gd")

static func loop(b: Site, center: Vector2i, color: int) -> void:
	var start := Vector3i(center.x-16,33,center.y+20)
	var at := start
	var heading := Vector3i.RIGHT
	for side: int in 4:
		for j: int in 9:
			b.doc.tracks.append({"start":at,"heading":heading,"piece":1 if j==8 else 0})
			at += heading*4
			if j==8:
				heading = Vector3i(heading.z,0,-heading.x)
				at += heading*4
	assert(at==start)
	for x: int in [-6,-2,2]:
		b.put(24,x,0,13,19)
		b.put(16,x,13,13,color)
		for j: int in 4:
			b.put(12,x+j,14,13,9 if j%2 else 3)
	for x: int in [-6,5]:
		for i: int in 4:
			b.put(44,x,1+3*i,14,9)
	b.bench(-2,1,14)
	b.marker("Station",0,1,16)
