extends RefCounted
const Site := preload("site.gd")

# Name, material, roof, accent and floor count. Each district reads from its
# own roof shape and street arcade, not just the finish.
const KITS := [
	["Arcade",21,17,3,2],["Exchange",19,6,9,5],["Foundry",16,19,2,2],
	["Library",9,7,3,3],["Theatre",22,19,3,2],["Conservatory",14,6,21,1],
	["Habitat",18,9,5,4],["Chapel",21,7,9,2],["Market",17,2,21,1],
	["Lodge",20,9,22,2],["Skyport",7,19,6,3],["Laboratory",9,6,7,3],
	["Relay",19,7,2,4],["Gallery",18,21,6,2],["Clockhouse",16,3,21,3],
	["Aquarium",7,6,9,2]
]

static func build(b: Site,x: int,z: int,style: int,serial: int) -> void:
	var kit: Array = KITS[style]
	var wall: int = kit[1]
	var roof: int = kit[2]
	var trim: int = kit[3]
	var levels: int = kit[4]+(1 if serial%7==0 else 0)
	b.marker("%s %02d"%[kit[0],serial],x,1,z-8)
	for dx in range(-6,6,4):
		for dz in range(-6,6,4):
			b.put(24,x+dx,0,z+dz,21 if dx==dz else 18)
	for floor_id in levels:
		var y := 1+floor_id*13
		for dx: int in [-6,4]:
			for dz: int in [-6,4]:
				if style in [0,3,7,14]:
					b.put(29,x+dx,y,z+dz,wall)
				else:
					for j in 4:
						b.put(5,x+dx,y+j*3,z+dz,wall if j!=3 else trim)
		for edge: int in [-6,5]:
			for i: int in [-4,0]:
				_bay(b,x+edge,y,z+i,1,style,wall,trim,floor_id==0 and style==0)
			for i: int in [-4,0]:
				_bay(b,x+i,y,z+edge,0,style,wall,trim,floor_id==0 and (edge<0 or style in [0,5,8,15]))
		for dx in range(-6,6,4):
			for dz in range(-6,6,4):
				b.put(16,x+dx,y+12,z+dz,roof if floor_id+1==levels else trim)
		if style in [1,6,10,11,13]:
			for dx: int in [-4,0]:
				b.put(15,x+dx,y+12,z-8,trim,1)
				if floor_id+1<levels:
					b.put(1071,x+dx,y+13,z-8,9)
		if style in [0,3,4,7,14]:
			for dx: int in [-5,4]:
				for j in 4:
					b.put(44,x+dx,y+j*3,z-7,trim)
				b.put(9,x+dx,y+12,z-7,3)
	# Set the public entrance off the footpath and furnish the lobby.
	for dx: int in [-4,0]:
		b.put(24,x+dx,0,z-10,18)
	b.bench(x-2,1,z+2)
	for dx: int in [-5,3]:
		b.put(5,x+dx,1,z-1,wall)
		b.put(13,x+dx,4,z-1,trim)
		b.put([54,35,39,33,41][serial%5],x+dx,5,z-1,roof)
	_crown(b,x,1+levels*13,z,style,wall,roof,trim)

static func _bay(b: Site,x: int,y: int,z: int,side: int,style: int,wall: int,trim: int,arcade: bool) -> void:
	if arcade:
		b.put(1055,x,y,z,wall,side)
	elif style in [1,5,11,15]:
		for i in 4:
			b.put(1099 if i in [1,2] else 4,x,y+i*3,z,6 if i in [1,2] else wall,1-side)
	else:
		b.put(4,x,y,z,wall,1-side)
		b.put(1087,x,y+3,z,9 if style%3 else trim,side)
		b.put(4,x,y+9,z,wall,1-side)

static func _crown(b: Site,x: int,y: int,z: int,style: int,wall: int,roof: int,trim: int) -> void:
	match style:
		0,3:
			for dx in range(-6,6,4):
				for dz: int in [-6,5]:
					b.put(1071,x+dx,y,z+dz,wall)
			for i in (3 if style==3 else 1):
				for dx in range(-6+i*2,6-i*2,4):
					b.put(7,x+dx,y+i*3,z-5,trim if i%2 else roof,1)
			b.put(57,x-1,y-6,z-7,7)
		1,12:
			for i in (4 if style==1 else 2):
				for dx: int in [-4,0]:
					for dz: int in [-4,0]:
						b.put(8,x+dx,y+3*i,z+dz,6 if i%2 else trim)
			var base := y+(12 if style==1 else 6)
			for i in 6:
				b.put(47,x,base+i*3,z,trim)
			b.put(1088,x,base+18,z,2)
			if style==12:
				for dx: int in [-4,3]:
					b.put(29,x+dx,y,z+4,wall)
					b.put(35,x+dx,y+12,z+4,2)
		2:
			for dx: int in [-4,0,4]:
				for i in 6:
					b.put(44,x+dx,y+3*i,z+3,wall if i%2 else trim)
				b.put(48,x+dx,y,z-2,19)
				b.put(49,x+dx,y,z-4,9)
		4,8:
			for dx in range(-6,6,2):
				b.put(25,x+dx,10,z-8,trim if dx%4 else roof,2)
			for i in range(-4,4,2):
				b.put(57,x+i,y,z-5,trim if i%4 else wall)
			if style==4:
				for dx: int in [-6,4]:
					b.put(38,x+dx,y,z-6,trim)
					b.put(33,x+dx,y+6,z-6,3)
		5,15:
			for i in 3:
				var radius := 5.2-i*1.35
				for dx in range(-6,6,2):
					for dz in range(-6,6,2):
						if Vector2(dx+1,dz+1).length()<radius:
							b.put(34 if style==15 or i else 5,x+dx,y+3*i,z+dz,roof if i else wall)
			b.put(35,x-1,y+9,z-1,trim)
		6:
			for dx in range(-5,5,2):
				for dz: int in [-5,3]:
					b.put(5,x+dx,y,z+dz,14)
					b.put(39,x+dx,y+3,z+dz,22 if dx%4==1 else 3)
		7,14:
			for dx: int in [-6,2]:
				for i in 4:
					b.put(8,x+dx,y+i*3,z-4,wall if i%2 else trim)
				b.put(1055,x+dx,y+12,z-4,wall)
				b.put(1055,x+dx,y+12,z-1,wall)
				b.put(16,x+dx,y+24,z-4,trim)
				b.put(29,x+dx+1,y+25,z-3,roof)
				b.put(45,x+dx+1,y+37,z-3,3)
				if style==14:
					b.put(33,x+dx+1,y+6,z-6,3)
					b.put(47,x+dx+1,y+7,z-7,19)
			if style==7:
				b.put(35,x-1,y,z+2,6)
		9:
			for step in 3:
				for dx in range(-6,6,2):
					for sign_z: int in [-1,1]:
						b.put(25,x+dx,y+step*3,z-1+sign_z*(5-2*step),roof,2 if sign_z<0 else 0)
						for course in step:
							b.put(5,x+dx,y+course*3,z-1+sign_z*(5-2*step),wall)
		10:
			for dx in range(-4,4,2):
				for dz in range(-4,4,2):
					b.put(21,x+dx,y,z+dz,3 if dx in [-4,2] or dz==-2 else 19)
			for dx: int in [-6,4]:
				for dz: int in [-6,4]:
					b.put(33,x+dx,y,z+dz,trim)
		11:
			for dx in range(-5,5,2):
				for dz in range(-4,4,2):
					b.put(25,x+dx,y,z+dz,7)
		13:
			for i in 4:
				for dx in range(-4+i,4-i,2):
					for dz in range(-4+i,4-i,2):
						b.put(5,x+dx,y+i*3,z+dz,trim if i%2 else roof)
