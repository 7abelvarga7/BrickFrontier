class_name CivicSpaces
extends RefCounted

const Flora:=preload("res://src/world/flora_library.gd")
const Timber:="593828"
const Brass:="c68729"
const Jade:="155e50"
const Stone:="846955"

static func build(p:RefCounted)->void:
	if p.index in [p.Plan.MAIN_SQUARE,p.Plan.OCTAN_HQ]: return
	match p.meta.use:
		"market": _market(p)
		"bluff": _bluff(p)
		"lot":
			if p.meta.pocket.has_area(): _court(p)
		"fountain":
			for x:int in [21,99]:
				for z:int in [21,99]:
					if x==z: continue
					for side:int in [-1,1]:
						for axis:Vector3 in [Vector3.RIGHT,Vector3.BACK]:
							var at:=Vector3(x,0.19,z)+axis.cross(Vector3.UP)*side*9.8
							for j in range(1 if axis==Vector3.RIGHT else 0,4 if axis==Vector3.RIGHT else 5):
								p.box(at+axis*(j-2)*4.9+Vector3.UP*0.68,Vector3(0.32,1.36,0.32),Stone)
							for y:float in [0.52,1.17]:
								p.box(at+Vector3.UP*y,axis*19.6+Vector3.ONE*0.13,Brass,"trim")
					p.box(Vector3(x,0.12,z),Vector3(20,0.15,20),"386738","trim")
					if p.lod<2:
						for j in 3:
							Flora.tree(p,Vector3(x+6*j-6,0.19,z),j+4)

static func _court(p:RefCounted)->void:
	var variant:int=p.meta.variant
	var cut:int=maxi(14,p.Elevation.flights(p.index)*2+8)
	if cut<106:
		p.box(Vector3((cut+106)*0.5,0.063,60),Vector3(106-cut,0.04,7.8),"614f49","trim")
	for side:int in [-1,1]:
		var z:=60+6*side
		p.box(Vector3(60,0.105,z),Vector3(92,0.12,3.8),"426738","trim")
		if p.lod==2:continue
		for j in 4:
			var a:=Vector3(22+j*24,0.17,z)
			if (variant+j+side)%3==0:
				Flora.tree(p,a,variant+j)
			else:
				p.box(a+Vector3.UP*0.68,Vector3(14,1.36,2.4),Jade,"trim")
				if p.lod==0: Flora.flowers(p,a+Vector3.UP*1.36,variant+j)
		# Alternate reading terraces, pocket cafés and flower walks. Keep the
		# centre clear for the stair approach and the pedestrian through route.
		if p.lod!=0:continue
		for j in 3:
			var start:=Vector3(34+24*j,0.165,z)
			var space:=AABB(start-Vector3(3.9,0,1.85),Vector3(7.8,4.6,3.7))
			if not p.nav.clear(space):continue
			p.nav.reserve("terrace",space)
			match posmod(variant+j+side+p.index.x,3):
				0: _patio(p,start,side,variant+j)
				1: _pergola(p,start,side)
				2: Flora.flowers(p,start,j+variant)

static func _patio(p:RefCounted,a:Vector3,side:int,seed_id:int)->void:
	var shade:String=["b83732","e68a26","207179","2c629a"][posmod(seed_id,4)]
	p.box(a+Vector3.UP*1.59,Vector3(0.16,3.18,0.16),Timber)
	p.box(a+Vector3.UP*1.07,Vector3(2.4,0.18,1.65),"efcf98","trim")
	for hand:int in [-1,1]:
		var chair:=a+Vector3(hand*1.84,0,0)
		p.box(chair+Vector3.UP*0.33,Vector3(0.48,0.66,0.64),Timber,"trim")
		p.box(chair+Vector3.UP*0.73,Vector3(1.07,0.16,1.2),shade,"trim")
		p.box(chair+Vector3(hand*0.48,1.09,0),Vector3(0.17,0.87,1.2),shade,"trim")
		p.box(a+Vector3(hand*0.71,1.37,side*0.22),Vector3(0.33,0.43,0.33),"fff1bd","trim")
	for strip in 7:
		var column:=strip-3
		var point:=a+Vector3(column*0.59,3.25-absf(column)*0.155,0)
		var dye:=shade if strip%2==0 else "ffebc9"
		p.box(point,Vector3(0.59,0.225,3.42),dye,"trim")
		p.box(point+Vector3(0,-0.18,-side*1.63),Vector3(0.56,0.28,0.16),dye,"trim")
	p.box(a+Vector3.UP*3.48,Vector3(0.26,0.29,0.26),Brass,"trim")

static func _pergola(p:RefCounted,a:Vector3,side:int)->void:
	for hand:int in [-1,1]:
		p.box(a+Vector3(hand*3,1.78,side),Vector3(0.34,3.56,0.42),Timber)
		p.box(a+Vector3(hand*3,3.46,0),Vector3(0.4,0.32,3.25),Timber,"trim")
		p.box(a+Vector3(hand*1.7,0.34,0),Vector3(0.34,0.68,1.25),Stone,"trim")
	p.box(a+Vector3.UP*0.77,Vector3(4.93,0.2,1.47),"ad6837","trim")
	p.box(a+Vector3(0,1.21,side*0.66),Vector3(4.93,1.02,0.18),Timber,"trim")
	for j in 5:
		p.box(a+Vector3(0,3.72,j*0.69-1.38),Vector3(7.2,0.25,0.33),Timber,"trim")
		p.box(a+Vector3(j*1.28-2.56,3.95+0.12*(j%2),side*0.68),Vector3(1.48,0.55,1.7),Jade if j%2 else "577c34","trim")
		if j%2==0:p.box(a+Vector3(j*1.28-2.56,3.67,-side*0.28),Vector3(0.38,1.12,0.49),"be558d","trim")

static func _market(p:RefCounted)->void:
	for side:int in [-1,1]:
		for row in 2:
			var lane:=Vector3(60+side*(30+row*14),0,60-side*24)
			p.box(lane+Vector3.UP*0.08,Vector3(12,0.065,48),Stone,"trim")
			for j in 4:
				if row==0 and ((side==1 and j>1) or (side==-1 and j<2)): continue
				var a:=lane+Vector3(0,0.12,j*12-18)
				var tint:String=["a63925","d29e28","145d65","345788"][(j+row)%4]
				p.box(a+Vector3.UP*4.5,Vector3(8,0.52,9),tint,"trim")
				p.box(a+Vector3.UP*1.1,Vector3(5,2.2,6),Timber)
				if p.lod==2:continue
				for s:int in [-1,1]:
					p.box(a+Vector3(0,2.15,s*3.6),Vector3(0.35,4.3,0.35),Timber,"trim")
				for k in 4:
					p.box(a+Vector3(0,4.79,k*2-3),Vector3(8,0.08,1),"f5d399","trim")
					p.box(a+Vector3(-2*side,2.45,k*1.4-2),Vector3(1,0.5,1.2),Brass if k%2 else "ba3021","trim")
				p.lights.append(a+Vector3(-3*side,4,0))
				if p.lod==0:
					for k in 6:
						var shelf:=a+Vector3(-side*2.05,2.76,k*0.87-2.18)
						p.box(shelf,Vector3(0.97,0.31,0.84),["bd3223","eb9e28","69a542","824179"][(j+k)%4],"trim")
						p.box(a+Vector3(-side*3.84,4.14,k*1.48-3.7),Vector3(0.26,0.51,1.42),tint if k%2 else "f5d399","trim")
					p.box(a+Vector3(-3*side,3.95,0),Vector3(0.73,0.69,0.73),"ffc56d","glow")
		for j in 4:
			Flora.tree(p,Vector3(60+side*(14+10*j),0.05,60-side*49),j+1)

static func _bluff(p:RefCounted)->void:
	var base:=Vector3(60,0,60)
	for j in 3:
		var width:=24.0-1.6*j
		p.shape("cylinder",base+Vector3.UP*(0.2+0.4*j),Vector3(width,0.4,width),Stone if j==0 else "e1c89d")
	for j in 12:
		var angle:=j*TAU/12
		var point:=base+Vector3.RIGHT.rotated(Vector3.UP,angle)*8.55
		p.shape("cylinder",point+Vector3.UP*4.4,Vector3(1.05,6.4,1.05),"eedbbb")
		for y:float in [1.55,7.25]:
			p.box(point+Vector3.UP*y,Vector3(1.55,0.65,1.55),Brass,"trim",angle)
		if p.lod<2:
			p.shape("arch",point+Vector3.UP*5.25,Vector3(4.4,4.6,0.48),"e8d2a4","trim",angle+PI/2+PI/12)
	p.shape("cylinder",base+Vector3.UP*4.4,Vector3(11,6.4,11),"35566d","glass")
	for j in 3:
		var width:float=[21.0,18.0,16.0][j]
		p.shape("cylinder",base+Vector3.UP*(8.1+j),Vector3(width,1,width),Brass if j==1 else "ddc7a6")
	p.shape("dome",base+Vector3.UP*14.1,Vector3(15,7,15),Jade,"trim")
	p.shape("cylinder",base+Vector3.UP*17.9,Vector3(2.4,1.3,2.4),Brass,"trim")
	p.shape("cone",base+Vector3.UP*19.4,Vector3(2,2,2),"ffcb69","glow")
	if p.lod<2:
		for j in 24:
			var a:=base+Vector3.RIGHT.rotated(Vector3.UP,TAU*j/24)*(30+5*sin(j*2.2))
			a.y=floorf(p.Elevation.sample_height(780+a.x,-600+a.z)/1.2)*1.2-p.rise
			Flora.tree(p,a,j)
