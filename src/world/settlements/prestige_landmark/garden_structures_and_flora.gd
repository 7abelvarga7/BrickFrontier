extends RefCounted
const Site := preload("res://src/world/settlements/site.gd")
const Trees := preload("res://src/assets/bricks/foliage.gd")

static func build(b: Site,world_seed: int) -> void:
	for side: int in [-1,1]:
		for i: int in 7:
			var x := side*41-1
			var z := 54+i*13
			for item: Dictionary in Trees.tree(i%4,Vector3i(x,0,z),world_seed+i):
				var at: Vector3i = item.at
				b.put(item.part_id,at.x,at.y,at.z,item.color_id)
		for z: int in [54,78,94,110,126]:
			b.lamp(35*side,0,z)
			b.bench(32*side-2,0,z-2)
		for bed: int in 3:
			var anchor := side*15-4
			for x: int in range(0,8,2):
				var z := 51+bed*11
				b.put(36,anchor+x,0,z,21)
				b.put(13,anchor+x,0,z+2,16)
				b.put(39,anchor+x,1,z+2,[8,22,2,3][x>>1])
				b.put(5,anchor+x,0,z+4,14)
				b.put(52,anchor+x,3,z+4,5)
				b.put(50,anchor+x,0,z+6,12)
		_pergola(b,side)
		_statue(b,side*10,78)
		_grotto(b,side*14)
	_rotunda(b)

static func _pergola(b: Site,side: int) -> void:
	for z: int in range(86,118,4):
		var x := side*33
		for px: int in [x-3,x+2]:
			b.put(1056,px,0,z,17)
			b.put(12,px,12,z,19)
			b.put(53,px-1,13,z,12)
		b.put(12,x-2,12,z,20,1)
		b.put(52,x-1,13,z,14)
		b.put(39,x-1,14,z,22 if z%8==2 else 21)

static func _statue(b: Site,x: int,z: int) -> void:
	b.put(36,x,0,z,19)
	b.put(41,x,3,z,3)
	b.put(40,x,6,z,3)
	b.put(13,x,9,z,3)
	b.put(44,x,10,z,3)
	b.put(45,x,13,z,6)
	b.put(47,x-1,6,z,3)
	b.put(48,x+2,6,z,3)
	b.put(59,x+2,9,z,6)

static func _grotto(b: Site,x: int) -> void:
	for j: int in range(-6,6,2):
		for i: int in range(4-absi(j>>1)):
			b.put(51,x+j,i*3,140,19 if i%2 else 18)
		for z: int in [136,138]:
			b.put(34,x+j,0,z,6)
		if j in [-2,0]:
			for i: int in range(1,4):
				b.put(34,x+j,i*3,138,6)
			b.put(35,x+j,12,138,9)
		else:
			b.put(35,x+j,3,136,6)

static func _rotunda(b: Site) -> void:
	for x: int in range(-6,6,4):
		for z: int in range(132,144,4):
			b.put(24,x,0,z,21)
			b.put(16,x,13,z,3)
	for side: int in [-1,1]:
		for d: int in [-5,-1,3]:
			b.put(29,d,1,137+side*5,9)
			b.put(29,side*5-1,1,d+138,9)
	for layer: int in 3:
		for x: int in range(-6+2*layer,6-2*layer,2):
			for z: int in range(-6+2*layer,6-2*layer,2):
				b.put(25,x,14+layer*3,z+138,7 if layer%2 else 6,2 if z<0 else 0)
	b.put(33,-1,23,137,3)
