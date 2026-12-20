extends RefCounted
const Site := preload("res://src/world/settlements/site.gd")

static func _bay(b: Site,x: int,z: int,axis: int,tone: int) -> void:
	var v := Vector2i.RIGHT if axis==0 else Vector2i.DOWN
	for y: int in [4,20]:
		b.put(4,x,y,z,9,1-axis)
		b.put(1087,x,y+3,z,6,axis)
		b.put(4,x,y+9,z,tone,1-axis)
		b.put(4,x,y+12,z,21,1-axis)
		b.put(12,x,y+15,z,3,1-axis)
	# Vertical tracery and alternate jewel panels.
	var n := Vector2i(0,-1 if z<100 else 1) if axis==0 else Vector2i(-1 if x<0 else 1,0)
	for i: int in [0,2]:
		var p := Vector2i(x,z)+n+i*v
		for step: int in range(4,34,3):
			b.put(44,p.x,step,p.y,21 if i==0 else (tone if step%2==0 else 6))
		b.put(9,p.x,34,p.y,3)
		b.put(17,p.x,35,p.y,9)
	var trim := Vector2i(x,z)+n
	b.put(12,trim.x,36,trim.y,3,1-axis)
	b.put(2,trim.x,37,trim.y,9,1-axis)
	b.put(45,trim.x,40,trim.y,tone)

static func build(b: Site) -> void:
	for x: int in range(-16,16,4):
		_bay(b,x,123,0,7)
		if x<-4 or x>=4:
			_bay(b,x,88,0,7)
		else:
			b.put(1055,x,4,88,21)
			b.put(4,x,16,88,3,1)
			b.put(12,x,19,88,7,1)
			b.put(1055,x,20,88,9)
			b.put(4,x,32,88,7,1)
			b.put(12,x,35,88,3,1)
	for side: int in [-1,1]:
		var x := -16 if side<0 else 15
		for z: int in range(90,122,4):
			_bay(b,x,z,1,6 if z%8==2 else 7)
		for c: int in [5,11]:
			var px := c if side>0 else -c-2
			b.put(36,px,4,85,19)
			b.put(29,px,7,85,21)
			b.put(38,px,19,85,9)
			b.put(26,px,25,85,3)
			b.put(13,px,28,85,21)
			b.put(57,px,17,84,7 if side>0 else 22)
		for z: int in [97,105,113]:
			for i: int in 4:
				var rx := 17+i*2 if side>0 else -19-i*2
				var y := 25-i*4
				b.put(25,rx,y,z,17,side)
				b.put(13,rx,y+3,z,3)
			b.put(38,23 if side>0 else -25,4,z,9)
			b.put(36,23 if side>0 else -25,10,z,19)
	for x: int in range(-14,14,4):
		b.put(15,x,29,85,7,1)
		b.put(7,x,30,85,21,1)
		b.put(15,x,33,85,3,1)
		for i: int in [0,2]:
			b.put(1,x+i,30,84,3)
	for j: int in 6:
		for x: int in range(-12+j*2,12-j*2,4):
			b.put(7,x,34+3*j,85,9 if j%2 else 17,1)
	# Luminous clock face over the main entrance.
	b.put(33,-1,37,83,6)
