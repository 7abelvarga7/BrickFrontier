extends RefCounted
const Site := preload("res://src/world/settlements/site.gd")

static func build(b: Site) -> void:
	# Two arcades bend around a Saturn fountain. The outer lanes stay level.
	for z: int in range(48,80,4):
		var spread := 4*roundi(3*maxf(0.0,1.0-pow((z-64)/14.0,2)))
		for sign_side: int in [-1,1]:
			var x := spread*sign_side-2
			b.put(24,x,0,z,21)
			if z>48:
				var previous := 4*roundi(3*maxf(0.0,1.0-pow((z-68)/14.0,2)))
				for dx: int in range(mini(spread,previous),maxi(spread,previous)+1,4):
					b.put(24,dx*sign_side-2,0,z,17)
			b.put(12,x+(-1 if sign_side<0 else 4),0,z,3)
	for x: int in range(-16,16,4):
		b.put(24,x,0,76,21)
		b.put(24,x,0,80,21)
	for x: int in range(-6,6,2):
		for z: int in range(60,72,2):
			var radius := Vector2(x+1,z-65).length()
			if radius<5.0:
				b.put(34,x,0,z,6)
			elif radius<6.2:
				b.put(36,x,0,z,21)
				b.put(21,x,3,z,3)
	for x: int in [-2,0]:
		for z: int in [64,66]:
			b.put(29,x,3,z,7)
			b.put(26,x,15,z,3)
			b.put(35,x,18,z,6)
	b.put(16,-2,21,64,3)
	b.put(77,-1,22,65,6)
	for i: int in 16:
		var theta := TAU*i/16
		var x := roundi(cos(theta)*4)
		var z := 66+roundi(sin(theta)*4)
		b.put(59,x,3,z,3)
		b.put(1104,x,4,z,9)
		var radius := 3.8
		b.put(17,roundi(cos(theta)*radius),22+roundi(cos(theta)),66+roundi(sin(theta)*2),3)
	# Ribbed fountain apron with two curving, translucent channels.
	for side: int in [-1,1]:
		for z: int in range(52,82,2):
			var bend := roundi(2*sin((z-62)*0.27))
			var x := side*(23+bend)-4
			for i: int in range(-2,10,2):
				if i<0 or i>=8:
					b.put(51,x+i,0,z,18)
				else:
					b.put(34,x+i,0,z,6 if (z+i)%4 else 7)
		_bridge(b,side)
		for z: int in range(80,132,4):
			b.put(24,side*33-2,0,z,17)
		for x: int in range(2,34,4):
			b.put(24,x*side-2,0,132,21)
	for z: int in range(130,142,4):
		b.put(24,-2,0,z,17)

static func _bridge(b: Site,side: int) -> void:
	for step: int in range(11,39):
		var x := step*side
		var rise := mini(mini(step-11,38-step),6)
		b.put(20,x,rise,66,21 if step%2 else 17)
		if rise>1:
			for z: int in [66,69]:
				b.put(58,x,rise+1,z,3 if step%3 else 19)
				b.put(17,x,rise+4,z,21)
		if step in [14,16,20,24,28,32,34]:
			for z: int in [66,69]:
				if rise>=6:
					b.put(44,x,3,z,19)
				b.put(44,x,0,z,19)
