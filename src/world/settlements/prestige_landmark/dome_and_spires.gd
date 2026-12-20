extends RefCounted
const Site := preload("res://src/world/settlements/site.gd")

static func build(b: Site) -> void:
	# Flat roof with a 24-stud oculus.
	for x: int in range(-16,16,4):
		for z: int in range(88,124,4):
			if Vector2(x+2,z-104).length()>=11:
				b.put(16,x,36,z,7)
	for tier: int in 8:
		var outer := 14.0-tier*1.25
		for x: int in range(-14,14,2):
			for z: int in range(92,120,2):
				var r := Vector2(x+1,z-105)
				if r.length()>=outer or r.length()<outer-2.65:
					continue
				var rib := mini(absi(x+1),absi(z-105))<=1 or absf(absf(r.x)-absf(r.y))<1.0
				b.put(5 if rib else 34,x,37+3*tier,z,3 if rib else (7 if tier%2 else 6))
	for x: int in range(-6,6,2):
		for z: int in range(100,112,2):
			if Vector2(x+1,z-105).length()<6:
				b.put(13,x,61,z,3)
	b.put(8,-2,62,104,19)
	for tx: int in [-26,18]:
		for tz: int in [88,116]:
			for x: int in [tx,tx+4]:
				for z: int in [tz,tz+4]:
					for i: int in 7:
						b.put(8,x,4+i*3,z,21 if i%2 else 17)
					b.put(16,x,25,z,3)
					b.put(16,x,38,z,3)
					b.put(8,x,39,z,7)
			for x: int in [tx,tx+4]:
				for z: int in [tz,tz+7]:
					b.put(1055,x,26,z,21)
			for x: int in [tx,tx+6]:
				b.put(38,x,26,tz+3,9)
				b.put(38,x,32,tz+3,9)
				b.put(57,x,15,tz-1,22)
			b.put(33,tx+3,31,tz+3,3)
			b.put(8,tx+2,42,tz+2,3)
			b.put(29,tx+3,45,tz+3,7)
			b.put(45,tx+3,57,tz+3,3)
			b.put(1088,tx+3,60,tz+3,6)
