extends RefCounted

const Site := preload("site.gd")
const Buildings := preload("city_buildings.gd")
const Foliage := preload("res://src/assets/bricks/foliage.gd")
const PARKS := [Vector2i(1,1),Vector2i(6,1),Vector2i(3,3),Vector2i(4,4),Vector2i(1,6),Vector2i(6,6)]

static func build() -> Dictionary:
	var b := Site.new("Meridian City",0,Vector2i.ZERO,Rect2i(-96,144,192,192))
	_rail(b)
	_grid(b)
	var serial := 0
	for row in 8:
		for col in 8:
			var x := col*22-77
			var z := row*22+163
			if Vector2i(col,row) in PARKS:
				_park(b,x,z,(col+row)%4)
				continue
			var style := (5*col+3*row+8*(row>>1))%16
			Buildings.build(b,x,z,style,serial)
			serial += 1
	b.doc.sockets.append({"name":"starlight","at":[0,0,144],"normal":[0,0,-1]})
	b.doc.sockets.append({"name":"east_gate","at":[44,0,144],"normal":[0,0,-1]})
	return b.doc

static func _grid(b: Site) -> void:
	# Two four-stud lanes along the civic axes. Cross streets are narrower.
	for direction in 2:
		for lane in range(-3,4):
			var mid := 22*lane
			var radius := 4 if lane==0 else 2
			b.doc.paths.append([[-88,0,240+mid],[88,0,240+mid]] if direction else [[mid,0,152],[mid,0,328]])
			# Horizontal runs split at two-stud boundaries so an off-grid
			# intersection never drops the entire tile from an adjacent lane.
			for u in range(-88,88,2 if direction else 4):
				var crosswalk := direction==1 and absi(u+1)%22 in [5,17]
				var color := 18 if absi(u)%44==0 else 19
				for v in range(mid-radius,mid+radius,4):
					if crosswalk:
						for strip in 4:
							b.put(18,u,0,240+v+strip,9 if strip%2 else 19,1)
					elif direction:
						b.put(23,u,0,240+v,color)
					else:
						b.put(24,v,0,240+u,color)
	for x in range(-66,67,22):
		for z in range(174,307,22):
			var px := x+(4 if x==0 else 2)
			var pz := z+(4 if z==240 else 2)
			b.lamp(px,0,pz)
			b.put(57,px,6,pz+1,7 if x<0 else 22)
			if z!=240:
				b.put(5,px,0,pz+2,18)
				b.put(39,px,3,pz+2,22 if x%44 else 3)
			if x!=0:
				b.put(5,px+2,0,pz,19)
				b.put(13,px+2,3,pz,3)
				b.put(49,px+2,4,pz,19)
	for dz in range(-88,88,4):
		if abs(dz)%22>4 and abs(dz)%22<18:
			for side: int in [-1,1]:
				var curb := -5 if side<0 else 4
				b.put(20,curb,0,240+dz,3)
				b.put(20,dz,0,240+curb,3,1)

static func _rail(b: Site) -> void:
	var start := Vector3i(-88,33,332)
	var at := start
	var heading := Vector3i.RIGHT
	for side in 4:
		for segment in 45:
			b.doc.tracks.append({"start":at,"heading":heading,"piece":1 if segment==44 else 0})
			at += heading*4
			if segment==44:
				heading = Vector3i(heading.z,0,-heading.x)
				at += heading*4
	assert(start==at)
	for x: int in [-40,66]:
		for z: int in [152,324]:
			for dx: int in [-6,-2,2]:
				b.put(24,x+dx,0,z,18)
				b.put(16,x+dx,13,z,7)
				b.put(12,x+dx,14,z,3,1)
			for dx: int in [-6,4]:
				b.put(29,x+dx,1,z+1,9)
			b.bench(x-2,1,z+1)
			b.marker("Meridian Line",x,1,z)

static func _park(b: Site,x: int,z: int,style: int) -> void:
	b.marker("Pocket garden",x,1,z)
	for side: int in [-1,1]:
		var origin := Vector3i(x+side*5-1,0,z+side*5-1)
		for item: Dictionary in Foliage.tree(style,origin,absi(x+z)):
			var p: Vector3i = item.at
			b.put(item.part_id,p.x,p.y,p.z,item.color_id)
		b.bench(x-2,0,z+side*6)
		for dx in range(-4,4,2):
			b.put(39,x+dx,0,z+side*4,2 if dx%4 else 8)
	for dx: int in [-2,0]:
		for dz: int in [-2,0]:
			b.put(34,x+dx,0,z+dz,6)
	b.put(35,x-1,3,z-1,3)
