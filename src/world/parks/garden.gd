extends RefCounted
const Plan:=preload("res://world/bricksburg_plan.gd")
const Organic:=preload("res://foundry/organic_foundry.gd")
const Flora:=preload("res://src/world/flora_library.gd")
const CREAM:="eeddbc"
const BRASS:="c9913d"
const SLATE:="46576a"
const COPPER:="16635a"
const WATER:="49acbc"
const SIDES:=[-1,1]

static func _ground(p:RefCounted,at:Vector3)->Vector3:
	var world:Vector3=p.C.origin(p.index)+at
	at.y+=Plan.sample_height(world.x,world.z)-p.rise
	return at

static func build(p:RefCounted) -> void:
	var id:int=p.index.x*7+p.index.y*13
	var x:=48+(id%3)*12
	# Keep the west stair slot open across every LOD.
	for side:int in SIDES:
		var z:=60+side*28
		p.box(Vector3(60,0.12,z),Vector3(92,0.12,36),"78a947","trim")
	var hub:=_ground(p,Vector3(24,0,46 if id%2 else 74))
	p.nav.reserve("pavilion",AABB(hub-Vector3(8,0,8),Vector3(16,12,16)))
	_gazebo(p,hub,id)
	var basin:=_ground(p,Vector3(78,0,42 if hub.z>60 else 78))
	match id%4:
		0,1:
			p.box(basin+Vector3.UP*0.21,Vector3(54,0.1,14),"205873","trim")
			for k in 4:
				var r:=12-k*3
				p.box(basin+Vector3.UP*(k*1.35+0.54),Vector3(r,0.5,r),CREAM if k%2==0 else BRASS,"trim")
				p.box(basin+Vector3.UP*(k*1.35+0.86),Vector3(r-1,0.14,r-1),WATER,"trim")
			p.box(basin+Vector3.UP*2.7,Vector3(1,5.4,1),COPPER)
			p.box(basin+Vector3.UP*5.7,Vector3.ONE,BRASS,"glow")
		2,3:
			for n in 6:
				var bed:=basin+Vector3(n*8-20,0.55,0)
				p.box(bed,Vector3(6,0.76,10),"744631","trim")
				if p.lod<2: Organic.build(p,"oak",bed+Vector3.UP*0.38,7.6,n+id)
	if p.lod==2:return
	for side:int in SIDES:
		var z:=60+side*26
		p.box(Vector3(60,0.25,z),Vector3(92,0.14,6),"caa36c","trim")
		for i in 12:
			Organic.build(p,"pine" if i%2 else "maple",_ground(p,Vector3(16+i*8,0.15,60+side*(35+(i*5+id)%10))),7.4,id+i+side)
		if p.lod==1:continue
		for i in 46:
			var u:=15+i*2
			p.box(Vector3(u,0.33,z+side*2.5),Vector3(1.95,0.05,0.8),CREAM if i%2 else SLATE,"trim")
			var curve:=z+side*(8+5*sin(i*0.19+id))
			p.box(Vector3(u,0.25+(i%2)*0.012,curve),Vector3(2,0.15,3.8),"c08858","trim")
		for j in 6:
			var base:=_ground(p,Vector3(19+16*j,0,z+side*3.7))
			var band:=AABB(base-Vector3(1,0,1),Vector3(2,6,2))
			if absf(base.x-x)<7 or not p.nav.clear(band):continue
			p.nav.reserve("lamp",band)
			Flora.flowers(p,base+Vector3(0,0,side*2),id+j)
			p.box(base+Vector3.UP*2.3,Vector3(0.3,4.6,0.3),SLATE,"trim")
			p.box(base+Vector3.UP*4.9,Vector3(0.95,1.3,0.95),"ffdda4","glow")
			p.box(base+Vector3.UP*5.66,Vector3(1.3,0.28,1.3),COPPER,"trim")
			p.lights.append(base+Vector3.UP*4.9)
		var seat:=_ground(p,Vector3(60+16*side,1.1,60+30*side))
		var space:=AABB(seat-Vector3(3,1,1),Vector3(6,3,2))
		if not p.nav.clear(space): continue
		p.nav.reserve("bench",space)
		p.box(seat,Vector3(5,0.32,1.7),"965932","trim")
		p.box(seat+Vector3(0,0.77,-side*0.78),Vector3(5,1.4,0.28),"965932","trim")
		for leg:int in SIDES:
			p.box(seat+Vector3(leg*2,-0.5,0),Vector3(0.35,1,1.4),SLATE,"trim")
	if p.lod!=0 or id%4>=2:return
	p.lights.append(basin+Vector3.UP*5.7)
	for j in 8:
		var u:=Vector3.RIGHT.rotated(Vector3.UP,j*PI/4)
		for k in 3:
			p.box(basin+u*(0.8+1.45*k)+Vector3.UP*(4.1-1.35*k),Vector3(0.34,1.8,0.34),WATER,"glass")
		var duck:=basin+Vector3(-23+j*6,0.62,-4+posmod(j*7+id,8))
		if absf(duck.x-x)<5:continue
		p.box(duck,Vector3(1.3,0.62,0.8),CREAM,"trim")
		p.box(duck+Vector3(0.46,0.56,0),Vector3.ONE*0.64,COPPER,"trim")
		p.box(duck+Vector3(0.94,0.51,0),Vector3(0.52,0.17,0.43),"fea326","trim")
		p.box(duck+Vector3(1.4,-0.29,1.2),Vector3(2.5,0.8,2.5),"739936","stud")
	for j in 12:
		var reed:=basin+Vector3(-23+j*4,1,-7 if j%2 else 7)
		p.box(reed,Vector3(0.23,1.7,0.23),"779441","trim")
		p.box(reed+Vector3.UP,Vector3(0.4,0.69,0.4),"844628","trim")

static func _gazebo(p:RefCounted,a:Vector3,id:int) -> void:
	var shade:String=[COPPER,"a73c36","355e89"][id%3]
	p.shape("cylinder",a+Vector3.UP*0.25,Vector3(14,0.29,14),CREAM,"trim")
	for j in 8:
		var base:=a+Vector3.RIGHT.rotated(Vector3.UP,j*PI/4)*6.15
		p.shape("cylinder",base+Vector3.UP*3.45,Vector3(0.7,6.9,0.7),CREAM)
		if p.lod==0:
			p.box(base+Vector3.UP*6.28,Vector3(1.4,0.46,1.4),BRASS,"trim")
	p.shape("cylinder",a+Vector3.UP*6.92,Vector3(14.4,0.46,14.4),CREAM,"trim")
	p.shape("cylinder",a+Vector3.UP*7.2,Vector3(14.9,0.14,14.9),BRASS,"trim")
	p.shape("cone",a+Vector3.UP*8.6,Vector3(15,2.7,15),shade,"trim")
	p.shape("cylinder",a+Vector3.UP*10,Vector3(3.2,1.35,3.2),CREAM,"trim")
	p.shape("dome",a+Vector3.UP*11.31,Vector3(4,1.4,4),shade,"trim")
	p.shape("cone",a+Vector3.UP*12.47,Vector3(0.48,1.1,0.48),BRASS,"trim")
	if p.lod!=0:return
	for side:int in SIDES:
		var pole:=a+Vector3(0,0,9*side)
		p.box(pole+Vector3.UP*4,Vector3(0.25,8,0.25),SLATE,"trim")
		p.box(pole+Vector3(1.25,7.8,0),Vector3(2.6,0.18,0.2),BRASS,"trim")
		p.box(pole+Vector3(1.25,5.1,0),Vector3(2.2,5.3,0.14),shade,"trim")
		for j in 3:
			p.box(pole+Vector3(1.25,3.8+j*1.3,0),Vector3(0.84,0.84,0.21),CREAM if j%2 else BRASS,"trim",PI/4)
	p.box(a+Vector3.UP*5.97,Vector3(1.3,1.46,1.3),"ffdda4","glow")
	p.lights.append(a+Vector3.UP*5.97)
	p.box(a+Vector3.UP*1.13,Vector3(0.84,2,0.84),SLATE)
	p.box(a+Vector3.UP*2.1,Vector3(5,0.28,3),"955934","trim")
	for side:int in SIDES:
		p.box(a+Vector3(0,1.11,side*2.3),Vector3(5,0.25,1.2),"955934","trim")
		for leg:int in SIDES:
			p.box(a+Vector3(leg*2,0.73,side*2.3),Vector3(0.36,0.73,0.86),SLATE,"trim")
