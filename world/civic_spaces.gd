class_name CivicSpaces
extends RefCounted

const Flora:=preload("res://src/world/flora_library.gd")
const Timber:="593828"
const Brass:="c68729"
const Jade:="155e50"
const Stone:="846955"

static func build(p:RefCounted)->void:
	match p.meta.use:
		"market": _market(p)
		"bluff": _bluff(p)
		"lot":
			if p.meta.pocket.has_area(): _court(p)
		"fountain":
			for x:int in [21,99]:
				for z:int in [21,99]:
					if x==z: continue
					p.box(Vector3(x,0.12,z),Vector3(20,0.15,20),"386738","trim")
					if p.lod<2:
						for j in 3:
							Flora.tree(p,Vector3(x+6*j-6,0.19,z),j+4)

static func _court(p:RefCounted)->void:
	var variant:int=p.meta.variant
	var cut:int=p.Elevation.flights(p.index)*2+8
	if cut<111:
		p.box(Vector3((cut+112)*0.5,0.063,60),Vector3(112-cut,0.04,7.8),"614f49","trim")
	for side:int in [-1,1]:
		var z:=60+6*side
		p.box(Vector3(60,0.105,z),Vector3(96,0.12,3.8),"426738","trim")
		if p.lod==2:continue
		for j in 4:
			var a:=Vector3(22+j*24,0.17,z)
			if (variant+j+side)%3==0:
				Flora.tree(p,a,variant+j)
			else:
				p.box(a+Vector3.UP*0.68,Vector3(14,1.36,2.4),Jade,"trim")
				if p.lod==0: Flora.flowers(p,a+Vector3.UP*1.36,variant+j)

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
		for j in 4:
			Flora.tree(p,Vector3(60+side*(14+10*j),0.05,60-side*49),j+1)

static func _bluff(p:RefCounted)->void:
	# Two plates form the summit above the 51-course stone foundation.
	for step in 2:
		p.box(Vector3(60,0.2+step*0.4,60),Vector3(88-2*step,0.4,88-2*step),Stone)
	for ring in 3:
		for j in 16:
			var ang:=TAU*j/16
			var a:=Vector3(60,1.3+ring,55)+Vector3.RIGHT.rotated(Vector3.UP,ang)*(22-ring*2)
			p.box(a,Vector3(2.4,1,8.2),Brass if ring==2 else Jade,"trim",ang)
			if ring==2 and j%2==0:
				p.box(a+Vector3.UP*5,Vector3(2,10,2),"e8c691")
	for level in 9:
		var r:=21.0*sqrt(1.0-pow(level/9.0,2))
		for s in 6:
			p.box(Vector3(60,14.4+level*2,55),Vector3(r*2,2,0.53*r),Jade if level%3 else Brass,"trim",s*PI/6)
	p.box(Vector3(60,31.9,55),Vector3(3,3,3),"ffac31","glow")
	for j in 9:
		var a:=Vector3(60+(j-4)*2,0,112.8)
		var drop:float=p.rise-p.Elevation.offset(780+a.x,-480.0)-0.25
		p.box(a+Vector3(0,0.42,-8),Vector3(1.98,0.35,16.9),"277ea0","trim")
		p.box(a+Vector3(0,-drop/2+0.2,0),Vector3(1.96,drop+0.5,1.1),"479aaa" if j%2 else "397c99","trim")
		p.box(a+Vector3(0,-drop+0.2,0),Vector3(2,2.5,1.7),"abdfdf","glass")
	if p.lod<2:
		for s:int in [-1,1]:
			for j in 8: Flora.tree(p,Vector3(23+s*1.5+74*(1 if s==1 else 0),0.8,24+10*j),j)
