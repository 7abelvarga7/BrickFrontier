extends RefCounted
const Plan:=preload("res://world/bricksburg_plan.gd")
const Organic:=preload("res://foundry/organic_foundry.gd")
const WaterGarden:=preload("res://src/world/parks/water_garden.gd")
const Flora:=preload("res://src/world/flora_library.gd")
const CREAM:="eeddbc"
const BRASS:="c9913d"
const SLATE:="46576a"
const COPPER:="16635a"
const SIDES:=[-1,1]

static func _ground(p:RefCounted,at:Vector3)->Vector3:
	var world:Vector3=p.C.origin(p.index)+at
	at.y+=Plan.sample_height(world.x,world.z)-p.rise
	return at

static func build(p:RefCounted) -> void:
	var id:int=p.index.x*7+p.index.y*13
	var x:=48+(id%3)*12
	var central:=Plan.CENTRAL_PARK.has_point(Plan.CITY.position+p.index*Plan.EDGE)
	var quay:bool=p.index.x in [8,10]
	var hill:bool=p.index.y<3
	var plaza:bool=not central and not quay and not hill and id%3!=0
	var lake:bool=central or (not hill and (quay or id%4<2))
	# Keep the west stair slot open across every LOD.
	for side:int in SIDES:
		var z:=60+side*28
		p.tag("grass/"+str(z),"stone",true,true)
		p.box(Vector3(60,0.12,z),Vector3(92,0.12,36),"d4b68e" if plaza else ("669947" if hill else "78a947"),"trim")
		p.tag("")
		var seat:=_ground(p,Vector3(60+16*side,0.72,60+30*side))
		var space:=AABB(seat-Vector3(3,0.72,1),Vector3(6,3,2))
		if p.lod<2 and p.nav.clear(space):
			p.nav.reserve("bench",space)
			p.box(seat,Vector3(5,0.32,1.7),"965932","trim")
			p.box(seat+Vector3(0,0.77,side*0.78),Vector3(5,1.4,0.28),"965932","trim")
			for leg:int in SIDES:
				p.box(seat+Vector3(leg*2,-0.27,0),Vector3(0.35,0.58,1.4),SLATE,"trim")
		if central or quay:
			for u:int in [35,89]:
				p.box(Vector3(u,0.22,z),Vector3(5,0.12,36),"caa36c","trim")
	var hub:=_ground(p,Vector3(24,0,46 if id%2 else 74))
	if p.index==Vector2i(8,8):
		p.nav.reserve("pavilion",AABB(hub-Vector3(8,0,8),Vector3(16,12,16)))
		_gazebo(p,hub)
	elif plaza:
		_market(p,hub,id)
	else:
		for j in 3:
			var grove:=hub+Vector3(8*j+(5 if j==2 else 0),0,0)
			var grove_band:=AABB(grove-Vector3(3.9,0,3.9),Vector3(7.8,11,7.8))
			if not p.nav.clear(grove_band):continue
			p.nav.reserve("tree",grove_band)
			Organic.build(p,"willow" if quay else "pine" if hill else "oak",grove+Vector3.UP*0.18,8+j,id+j)
	var basin:=_ground(p,Vector3(78,0,42 if hub.z>60 else 78))
	if lake:
		WaterGarden.build(p,basin,id,central)
	else:
		for n in 5:
			var rise:=0.76+(4-n)*0.45 if hill else 0.76
			var bed:=basin+Vector3(n*9-18,0.17+rise*0.5,0)
			if not p.nav.clear(AABB(bed-Vector3(4,rise*0.5,5),Vector3(8,10,10))):continue
			p.nav.reserve("parterre",AABB(bed-Vector3(4,rise*0.5,5),Vector3(8,10,10)))
			p.box(bed,Vector3(7,rise,10),"9b846c" if hill else "744631","solid")
			var top:=bed+Vector3.UP*rise*0.5
			p.box(top,Vector3(7.2,0.22,10.2),CREAM,"trim")
			p.box(top+Vector3.UP*0.13,Vector3(6.6,0.12,9.6),"508036","trim")
			if n==2 and (plaza or hill):
				WaterGarden.orrery(p,top+Vector3.UP*0.19,id)
			elif p.lod<2:
				var crop:String=["apple","cherry","birch","pine","oak"][posmod(id+n,5)]
				Organic.build(p,crop,top+Vector3.UP*0.19,7.6,n+id)
			if p.lod==0:
				for side:int in SIDES:
					Flora.flowers(p,top+Vector3(0,0.19,side*3.65),n+id+side)
	if p.lod==2:return
	for side:int in SIDES:
		var z:=60+side*26
		p.box(Vector3(60,0.25,z),Vector3(92,0.14,6),"caa36c","trim")
		for i in 10:
			var tree:=_ground(p,Vector3(17+i*9,0.17,60+side*(37+(i*5+id)%8)))
			var band:=AABB(tree-Vector3(3.7,0,3.7),Vector3(7.4,9,7.4))
			if not p.nav.clear(band): continue
			p.nav.reserve("tree",band)
			var species:String=["oak","maple","pine","cherry","willow","birch","apple","oak"][posmod(i+id+side,8)]
			Organic.build(p,species,tree,6.6+0.4*posmod(id+i,3),id+i+side)
		if p.lod==1:continue
		for i in 46:
			var u:=15+i*2
			p.box(Vector3(u,0.33,z+side*2.5),Vector3(1.95,0.05,0.8),CREAM if i%2 else SLATE,"trim")
			var curve:=z+side*(5.6+1.6*sin(i*0.19+id))
			p.box(Vector3(u,0.25+(i%2)*0.012,curve),Vector3(2,0.15,2.1),"c08858","trim")
		for j in 6:
			var base:=_ground(p,Vector3(19+16*j,0,z+side*3.7))
			var band:=AABB(base+Vector3(0,0,side)-Vector3(3,0,2),Vector3(6,6,4))
			if absf(base.x-x)<7 or not p.nav.clear(band):continue
			p.nav.reserve("lamp",band)
			Flora.flowers(p,base+Vector3(0,0,side*2),id+j)
			p.box(base+Vector3.UP*2.3,Vector3(0.3,4.6,0.3),SLATE,"solid")
			p.box(base+Vector3.UP*4.9,Vector3(0.95,1.3,0.95),"ffdda4","glow")
			p.box(base+Vector3.UP*5.66,Vector3(1.3,0.28,1.3),COPPER,"trim")
			p.lights.append(base+Vector3.UP*4.9)

static func _gazebo(p:RefCounted,a:Vector3) -> void:
	var shade:=COPPER
	p.shape("cylinder",a+Vector3.UP*0.25,Vector3(14,0.29,14),CREAM,"trim")
	for j in 8:
		var base:=a+Vector3.RIGHT.rotated(Vector3.UP,j*PI/4)*6.15
		p.shape("cylinder",base+Vector3.UP*3.45,Vector3(0.7,6.9,0.7),CREAM)
		if p.lod==0:
			p.box(base+Vector3.UP*6.28,Vector3(1.4,0.46,1.4),BRASS,"trim")
			var angle:=(j+0.5)*PI/4
			var arch:=a+Vector3.RIGHT.rotated(Vector3.UP,angle)*5.68
			p.shape("arch",arch+Vector3.UP*5.4,Vector3(4.72,2.4,0.56),CREAM,"trim",angle+PI/2)
			p.shape("cylinder",base+Vector3.UP*0.72,Vector3(1.18,0.78,1.18),BRASS,"trim")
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

static func _market(p:RefCounted,hub:Vector3,id:int)->void:
	for j in 3:
		var a:=hub+Vector3(j*10,0.18,0)
		var band:=AABB(a-Vector3(4,0,2.6),Vector3(8,5,5.2))
		if not p.nav.clear(band):continue
		p.nav.reserve("stall",band)
		var stripe:String=["b83736",COPPER,"2a5587"][(id+j)%3]
		p.box(a+Vector3.UP*0.65,Vector3(6,1.3,3),"985c37")
		for side:int in SIDES:
			p.box(a+Vector3(side*3,1.8,0),Vector3(0.25,3.6,0.25),SLATE,"trim")
		for k in 7:
			p.box(a+Vector3(k-3,3.7,0),Vector3(1,0.4,5),stripe if k%2 else CREAM,"trim")
			if p.lod==0: p.box(a+Vector3((k-3)*0.77,1.6,0),Vector3(0.73,0.6,2.6),["ffaf2b","92b843","cb393a"][(k+j)%3],"studded")

static func _quay(p:RefCounted)->void:
	var origin:Vector2i=Plan.CITY.position+p.index*Plan.EDGE
	for side:int in SIDES:
		for j in range(8,112,4):
			var z:float=origin.y+j
			var x0:=clampf(Plan.channel_center(z)+side*(Plan.channel_radius(z)+1)-origin.x,17,103)-side*2.7
			var x1:=clampf(Plan.channel_center(z+4)+side*(Plan.channel_radius(z+4)+1)-origin.x,17,103)-side*2.7
			if minf(x0,x1)<10 or maxf(x0,x1)>110: continue
			var angle:=atan2(x1-x0,4)
			var span:=Vector2(x1-x0,4).length()
			var bank:=Vector3((x0+x1)*0.5,0,j+2)
			p.box(bank+Vector3.DOWN*1.48,Vector3(1.4,3.3,span+0.35),SLATE,"solid",angle)
			p.box(bank+Vector3(side*0.02,0.39,0),Vector3(0.68,0.08,span+0.12),CREAM,"trim",angle)
			if p.lod!=0:continue
			var pier:bool=j==48 and (side<0)==(p.index.y%2==0)
			if not pier:
				p.box(bank+Vector3.UP*0.98,Vector3(0.23,1.3,0.23),COPPER,"trim")
				p.box(bank+Vector3.UP*1.54,Vector3(0.18,0.16,span+0.1),BRASS,"trim",angle)
			if pier:
				p.box(bank+Vector3(-side*5,0.18,0),Vector3(11,0.4,4),"955934","solid")
				for k:int in SIDES:
					p.box(bank+Vector3(-side*9,-5.7,k*1.7),Vector3(0.62,13.2,0.62),SLATE)
				_landing(p,bank,side)
			elif j==64 and p.index.y not in [6,7,8]:
				_rescue(p,bank,side)
			elif j in [28,76]:
				var seat:=bank+Vector3(side*1.35,1.02,0)
				p.box(seat,Vector3(1.3,0.32,4),"965932","trim")
				p.box(seat+Vector3(side*0.59,0.63,0),Vector3(0.18,1.28,4),"965932","trim")
				for k:int in SIDES: p.box(seat+Vector3(0,-0.4,k*1.6),Vector3(1,0.5,0.24),SLATE,"trim")

			elif j in [16,40,56,88,104]:
				var column:=bank+Vector3(side*0.64,0.38,0)
				p.box(column+Vector3.UP*1.96,Vector3(0.21,3.92,0.21),SLATE)
				p.box(column+Vector3.UP*3.96,Vector3(0.84,0.14,0.84),BRASS,"trim")
				p.box(column+Vector3.UP*4.44,Vector3(0.69,0.87,0.69),"ffe7b0","glow")
				p.box(column+Vector3.UP*4.95,Vector3(0.96,0.22,0.96),COPPER,"trim")
				if j%16==8:p.lights.append(column+Vector3.UP*4.44)
			elif j%12==0:
				# Hanging flower baskets leave the whole walkway unobstructed.
				var bed:=bank+Vector3(-side*0.39,1.26,0)
				p.box(bed,Vector3(0.78,0.39,2.52),"844735","trim",angle)
				p.box(bed+Vector3.UP*0.27,Vector3(0.86,0.3,2.64),"38723b","trim",angle)
				for k in 4:
					var petal:=bed+Vector3.BACK.rotated(Vector3.UP,angle)*(k*0.59-0.88)
					p.box(petal+Vector3.UP*(0.46+k%2*0.07),Vector3(0.87,1.6,0.87),"fcc633" if k%2 else "ed6382","stud")

# Moored launches stay on the bank side of the animated barge route.
static func _landing(p:RefCounted,bank:Vector3,side:int)->void:
	var dye:String=["a53625","df9e16","23568c",COPPER][p.index.y%4]
	var a:=bank+Vector3(-side*12.7,Plan.WATER,0)
	p.box(a+Vector3.UP*0.1,Vector3(3.12,0.75,6.52),dye,"trim")
	p.box(a+Vector3.UP*0.51,Vector3(3.36,0.22,6.8),CREAM,"trim")
	p.box(a+Vector3.UP*0.64,Vector3(2.84,0.1,6.3),"865632","trim")
	for hand:int in SIDES:
		p.box(a+Vector3(hand*1.52,0.86,0),Vector3(0.22,0.53,6.55),dye,"trim")
		p.box(a+Vector3(0,0.88,hand*3.19),Vector3(2.94,0.55,0.26),dye,"trim")
		p.box(a+Vector3(0,0.94,hand*2.12),Vector3(2.8,0.47,0.68),CREAM,"trim")
		var post:=bank+Vector3(-side*9,0.94,hand*1.7)
		p.box(post,Vector3(0.77,0.2,0.77),BRASS,"trim")
		p.beam(post,a+Vector3(side*1.53,1.04,hand*2.83),0.08,CREAM)
		for edge:int in SIDES:
			p.box(a+Vector3(hand*1.32,1.69,edge*1.24),Vector3(0.12,2.08,0.12),SLATE,"trim")
	for k in 7:
		p.box(a+Vector3(k*0.49-1.47,2.78,0),Vector3(0.49,0.2,3.44),dye if k%2==0 else CREAM,"trim")
	for k in 9:
		p.box(bank+Vector3(-side*(k+1),0.398,0),Vector3(0.08,0.046,3.9),"66412d","trim")

# Painted life ring and an iron access ladder on the water side of the rail.
static func _rescue(p:RefCounted,bank:Vector3,side:int)->void:
	var ring:=bank+Vector3(side*0.34,1.21,0)
	var last:=ring+Vector3.UP*0.67
	for j in 12:
		var next:=ring+Vector3.UP.rotated(Vector3.RIGHT,(j+1)*PI/6)*0.67
		p.beam(last,next,0.22,CREAM if j%3==0 else "ea5425")
		last=next
	for edge:int in SIDES:
		var hand:=bank+Vector3(-side*0.93,0,edge*0.68)
		p.box(hand+Vector3.DOWN*0.61,Vector3(0.19,3.8,0.19),SLATE,"trim")
		p.box(hand+Vector3(side*0.48,1.2,0),Vector3(1.09,0.19,0.19),SLATE,"trim")
	for j in 5:
		p.box(bank+Vector3(-side*0.93,0.28-j*0.51,0),Vector3(0.16,0.14,1.37),BRASS,"trim")
