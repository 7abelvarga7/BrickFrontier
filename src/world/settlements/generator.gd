extends RefCounted
const Site := preload("res://src/world/settlements/site.gd")
const Foundations := preload("res://src/world/settlements/foundations.gd")
const Roads := preload("res://src/world/settlements/roads.gd")
const Stations := preload("res://src/world/settlements/stations.gd")
const Districts := preload("res://data/blueprints/settlements.gd")

static func plan(planet: int, world_seed: int) -> Array[Dictionary]:
	var result: Array[Dictionary] = []
	for i: int in Foundations.CENTERS[planet].size():
		var p: Vector2i = Foundations.CENTERS[planet][i]
		var kit: Array = Districts.DISTRICTS[planet][i]
		var b := Site.new(kit[0],planet,p,Foundations.block(p))
		Roads.town(b,p)
		Stations.loop(b,p,kit[2])
		for x: int in [-14,6]:
			for z: int in [-14,4]:
				_house(b,x,z,kit,hash(Vector3i(world_seed,x+p.x,z+p.y))%3)
		b.marker(kit[0],-2,1,0,"relay")
		result.append(b.doc)
	if planet==0:
		result.append(preload("res://src/world/settlements/prestige_landmark/landmark_orchestrator.gd").build(world_seed))
		var city := Site.new("Meridian City",0,Vector2i.ZERO,Rect2i(-96,144,192,192))
		city.doc = preload("city.gd").build()
		Roads.express(city)
		result.append(city.doc)
	return result

static func _house(b: Site,x: int,z: int,kit: Array,variant: int) -> void:
	var wall: int = kit[1]
	var roof: int = kit[2]
	var detail: int = kit[3]
	for dx: int in [0,4]:
		for dz: int in [0,4]:
			b.put(24,x+dx,0,z+dz,18)
			b.put(16,x+dx,13,z+dz,roof)
	var front := z if z>0 else z+7
	var rear := z+7 if z>0 else z
	b.put(1055,x+2,1,front,detail)
	for i: int in 4:
		var y := 1+i*3
		for dx: int in [0,6]:
			b.put(5,x+dx,y,z,wall)
			b.put(5,x+dx,y,z+6,wall)
		b.put(4,x+2,y,rear,wall,1)
		for dx: int in [0,7]:
			if i==1:
				b.put(1087,x+dx,y,z+2,6,1)
			elif i!=2:
				b.put(4,x+dx,y,z+2,detail if i==3 else wall)
	for dx: int in [0,6]:
		b.put(42,x+dx,14,z+3,detail,1 if dx else 3)
	match kit[4]:
		"gabled","canopy":
			for j: int in range(0,8,2):
				for step: int in 2:
					b.put(25,x+j,14+step*3,z+step*2,roof)
					b.put(25,x+j,14+step*3,z+6-step*2,roof,2)
				b.put(13,x+j,20,z+3,detail)
		"spire":
			for j: int in 3+variant:
				b.put(8,x+2,14+j*3,z+2,wall if j%2 else detail)
			b.put(1111,x+2,23+variant*3,z+2,6)
		"array":
			b.put(8,x+2,14,z+2,detail)
			b.put(24,x+2,17,z+2,7)
			b.put(49,x+3,18,z+3,9)
		_:
			for dx: int in [0,6]:
				b.put(40,x+dx,14,z,detail)
			b.put(54,x+2,14,z+2,wall)
			b.put(47,x+4,14,z+4,19)
			b.put(47,x+4,17,z+4,19)
	b.lamp(x+4,14,z+1+variant)
