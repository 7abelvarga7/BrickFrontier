extends RefCounted

const Elevation:=preload("res://src/world/elevation_map.gd")
const STONE := "a6a9a2"
const STEEL := "384757"
const PAINT := "fff1cf"
const ROAD := "3d444e"
const ROADBED:=0.18
const CLEARANCE:=0.04
const DECK:=ROADBED+CLEARANCE

static func build(p:RefCounted) -> void:
	var i:Vector2i = p.index
	if Elevation.pass_road(i): _pass(p)
	if i.y==10 and i.x in [3,4]: _plaza(p)
	_road(p,false,0)
	_road(p,true,0)
	if i.x==14:
		_road(p,true,120)
	if i.y==13:
		_road(p,false,120)
	if i==Vector2i(0,7):
		p.box(Vector3(-20,0.11,0),Vector3(28,0.22,10),ROAD)

static func _road(p:RefCounted,vertical:bool,d:float) -> void:
	var axis := Vector3.BACK if vertical else Vector3.RIGHT
	var side := Vector3.RIGHT if vertical else Vector3.BACK
	var a := PI/2 if vertical else 0.0
	var base_index:Vector2i = p.index + (Vector2i.RIGHT if vertical else Vector2i.DOWN) * (1 if d>0 else 0)
	var low:=Elevation.junction(base_index)*1.2
	var high:=Elevation.junction(base_index+(Vector2i.DOWN if vertical else Vector2i.RIGHT))*1.2
	var bridge:bool=not vertical and p.index.x==9
	var group:="bridge" if bridge else "road"
	var slope:=(high-low)/96
	for k in 3:
		var l:float=[6 if vertical else 0,12,108][k]
		var r:float=[12,108,114 if vertical else 120][k]
		var y:float=[low,(low+high)*0.5,high][k]
		var grade:=slope if k==1 else 0.0
		var point:=axis*((l+r)*0.5)+side*d+Vector3.UP*y
		_slab(p,point+Vector3.UP*(DECK-0.8),axis,r-l,1.6,12,grade,ROAD,"road",group)
		l=maxf(l,8)
		r=minf(r,112)
		for edge:int in [-1,1]:
			var pos:=axis*((l+r)*0.5)+side*(d+edge*7)+Vector3.UP*y
			_slab(p,pos-Vector3.UP*0.43,axis,r-l,1.62,2,grade,STONE,"solid","curb")
			if p.lod==0:
				_slab(p,pos-side*edge*1.3+Vector3.UP*0.232,axis,r-l,0.015,0.15,grade,PAINT,"trim")
	if p.lod==0:
		for j in range(14,108,6):
			_slab(p,axis*j+side*d+Vector3.UP*(0.24+low+slope*(j-12)),axis,3,0.014,0.19,slope,PAINT,"trim")
	p.tag("","")
	for s:int in [-1,1]:
		if p.lod>0:
			continue
		for j in 8:
			p.box(axis*(60+50*s)+side*(d+j*1.35-4.725)+Vector3.UP*((low if s<0 else high)+0.24),Vector3(3,0.022,0.78),PAINT,"trim",a)
		for t:int in [19,60,101]:
			if not vertical and p.index.y in [7,9] and p.index.x in [2,6,8,11]:
				continue
			if vertical and t==60 and (p.index.y==6 or (s>0 and Elevation.flights(p.index)>0)):
				continue
			var base := axis*t+side*(d+s*7.35)+Vector3.UP*(lerpf(low,high,(t-12.0)/96.0)+0.38)
			p.nav.reserve("lamp",AABB(base-Vector3(0.21,0,0.21),Vector3(0.42,6,0.42)))
			p.box(base+Vector3.UP*3,Vector3(0.18,6,0.18),STEEL,"solid")
			p.box(base+Vector3.UP*0.85,Vector3(0.42,1,0.42),STEEL,"trim")
			var bulb := base+Vector3.UP*5.8-side*s*1.5
			p.box(bulb+Vector3.UP*0.32+side*s*0.6,Vector3(0.48,0.24,2.1),STEEL,"trim",a)
			p.box(bulb,Vector3(0.45,0.4,1), "ffe3ac","glow",a)
			p.lights.append(bulb)
			# Restrict street furniture to the lamp bay above pedestrian head height.
			if t==60 or (s<0 and t==101) or (s>0 and t==19):
				_lamp_detail(p,base,axis,a,t,s)

static func _lamp_detail(p:RefCounted,base:Vector3,axis:Vector3,yaw:float,t:int,s:int)->void:
	var silks:=["105984","b13b2e","177356","387e70","b07226","962e45","344e6a","286e94"]
	var tint:String=silks[p.district]
	var brass:="ebb253"
	var point:=base+Vector3.UP*5.22
	if t==60:
		p.box(point,Vector3(3.2,0.12,0.16),brass,"trim",yaw)
		for hand:int in [-1,1]:
			var flag:=point+axis*hand*0.86
			p.box(flag+Vector3.DOWN*1.13,Vector3(1.21,2.2,0.11),tint,"trim",yaw)
			p.box(flag+Vector3.DOWN*1.94,Vector3(1.24,0.13,0.15),brass,"trim",yaw)
			var badge:=flag+Vector3.DOWN*0.81
			p.box(badge,Vector3(0.7,0.7,0.16),"ffe7b0","trim",yaw)
			p.box(badge,Vector3(0.37,0.37,0.2),tint,"trim",yaw)
	else:
		var pot:=point+axis*s*0.91+Vector3.DOWN*2.15
		p.box(point+axis*s*0.54,Vector3(1.21,0.11,0.14),STEEL,"trim",yaw)
		for hand:int in [-1,1]:
			p.beam(point+axis*s*0.91,pot+axis*hand*0.47,0.052,STEEL)
		p.box(pot,Vector3(1.03,0.45,0.75),"924133","trim",yaw)
		p.box(pot+Vector3.UP*0.29,Vector3(1.33,0.32,0.91),"28613a","trim",yaw)
		for j in 3:
			p.box(pot+axis*(j-1)*0.45+Vector3.UP*(0.5+0.12*(j%2)),Vector3(0.68,1.53,0.68),brass if j%2 else "fc6178","stud")

static func _plaza(p:RefCounted) -> void:
	var a:=Vector3(5,0.12,9)
	var b:=Vector3(115,0.12,111)
	var yaw:=-atan2(102,110)
	var axis:=(b-a).normalized()
	var center:=(a+b)*0.5
	p.box(center+Vector3.UP*0.04,Vector3(a.distance_to(b),0.2,12),ROAD,"trim",yaw)
	if p.index.x==4: return
	for k in 16:
		var t:=k*TAU/16
		var d:=Vector3(cos(t),0,sin(t))
		p.box(center+d*15.0+Vector3.UP*(-0.085+0.018*(k%2)),Vector3(10,0.51,8),ROAD,"trim",-t)
		p.box(center+d*9.5+Vector3.UP*0.22,Vector3(1,0.54,4),STONE,"trim",-t)
	# Concentric octagonal basins with a gilded crown and stepped jets.
	for level in 3:
		var y:=0.32+level*2.35
		var radius:=8.4-level*2.5
		p.box(center+Vector3.UP*(y+0.24),Vector3(radius*1.41,0.6,radius*1.41),"84623d")
		for k in 8:
			var a0:=k*PI/4
			var out:=Vector3(cos(a0),0,sin(a0))
			var lip:=center+out*(radius*0.88)+Vector3.UP*(y+0.56)
			p.box(lip,Vector3(0.82,1.08,radius*0.745),"b88841","trim",-a0)
			p.box(lip-out*0.9,Vector3(1.25,0.61,radius*0.61),"278398","trim",-a0)
			if p.lod==0 and level<2:
				for n in 5:
					p.box(lip-out*(1.9+n*0.29)+Vector3.UP*(0.65+n*0.57),Vector3(0.42,0.74,0.42),"4dadc2","trim")
		p.box(center+Vector3.UP*(y+0.73),Vector3(radius*1.33,0.22,radius*1.33),"186f92","trim")
		p.box(center+Vector3.UP*(y+1.6),Vector3(3,1.7,3),"825937")
	p.box(center+Vector3.UP*9,Vector3(3,3,3),"e49e36","trim",PI/4)
	p.box(center+Vector3.UP*11,Vector3(1,1,1),"ffb243","glow")
	for s:int in [-1,1]:
		for j in range(24,66,7):
			p.box(center+axis*j*s+Vector3.UP*0.16,Vector3(3,0.02,0.24),PAINT,"trim",yaw)

static func _slab(p:RefCounted,center:Vector3,axis:Vector3,length:float,height:float,width:float,grade:float,color:String,kind:String,band:String="")->void:
	var basis:=Basis(axis*length,Vector3.UP*height,axis.cross(Vector3.UP)*width)
	basis.x.y=grade*length
	var t:=Transform3D(basis,center)
	var material:="bridge" if band=="bridge" else "road"
	p.tag("%s/%s_%s"%[material,band,center],material,material!="bridge",true)
	p.slope(t,color,kind)
	if band=="curb" and width==2:
		var outer:=axis.cross(Vector3.UP).abs()
		var lateral:=fposmod(center.dot(outer),120)
		t.origin+=outer*(-0.9 if lateral<60 else 0.9)
		t.basis.z*=0.1
	if not band.is_empty():
		p.nav.reserve(band,t*AABB(-Vector3.ONE*0.5,Vector3.ONE))

static func _pass(p:RefCounted) -> void:
	var base:=Elevation.junction(p.index)*1.2
	var rise:=(Elevation.junction(p.index+Vector2i.ONE)*1.2-base)/3
	p.tag("switchback/deck","road",true,true)
	for run in 3:
		var z:=24+36*run
		var h:=base+(run+0.5)*rise+DECK
		var d:=1 if run!=1 else -1
		var grade:=d*rise/72
		_slab(p,Vector3(60,h-0.8,z),Vector3.RIGHT,72,1.6,14,grade,ROAD,"road","road")
		for side:int in [-1,1]:
			_slab(p,Vector3(60,h+0.42,z+side*6.8),Vector3.RIGHT,72,0.84,0.38,grade,STONE,"solid","curb")
		if p.lod<2:
			for j in 8:
				var x:=28.5+j*9
				_slab(p,Vector3(x,h+grade*(x-60)+0.02,z),Vector3.RIGHT,4,0.03,0.22,grade,PAINT,"trim")
		var span:=50 if run<2 else 23
		_slab(p,Vector3(60+44*d,h+rise*0.5-0.8,z-7+span*0.5),Vector3.BACK,span,1.6,16,0,ROAD,"road","road")
		if p.lod==0 and run<2:
			for k in 6:
				var pos:=Vector3(31+11*k,0,z+17)
				pos.y=floorf(Elevation.sample_height(60+p.index.x*120+pos.x,-840+p.index.y*120+pos.z)/1.2)*1.2
				preload("res://src/world/flora_library.gd").tree(p,pos,k+run)
	_slab(p,Vector3(16,base+DECK-0.8,19.5),Vector3.BACK,23,1.6,16,0,ROAD,"road","road")
	p.tag("","")
