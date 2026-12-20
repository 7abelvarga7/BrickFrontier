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
