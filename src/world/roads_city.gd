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
	var cuts:=roundi(absf(high-low)/(3.2 if p.lod==2 else 0.4))
	if high!=low:cuts=maxi(cuts,1)
	var run:=96.0/maxi(1,cuts)
	for k in cuts+1:
		var y:=lerpf(low,high,float(k)/maxi(1,cuts))
		var l:float = (6 if vertical else 0) if k==0 else 12+(k-0.5)*run
		var r:float = (114 if vertical else 120) if k==cuts else 12+(k+0.5)*run
		var thickness:=0.22 if y<0.1 else (y+0.22 if p.lod==2 else 1.65)
		p.box(axis*((l+r)/2)+side*d+Vector3.UP*(y+DECK-thickness/2),Vector3(r-l,thickness,12),ROAD,"road",a)
		l=maxf(l,8)
		r=minf(r,112)
		for edge:int in [-1,1]:
			if r<=l: continue
			var pos:=axis*((l+r)/2)+side*(d+edge*7)
			p.box(pos+Vector3.UP*(y-0.43),Vector3(r-l,1.62,2),STONE,"solid",a)
			if p.lod==0:
				p.box(pos-side*edge*1.3+Vector3.UP*(y+0.232),Vector3(r-l,0.015,0.15),PAINT,"trim",a)
	if p.lod==0 and cuts==0:
		for j in range(14,108,6):
			p.box(axis*j+side*d+Vector3.UP*(0.24+low),Vector3(3,0.014,0.19),PAINT,"trim",a)
	for s:int in [-1,1]:
		if p.lod>0:
			continue
		for j in 8:
			p.box(axis*(60+50*s)+side*(d+j*1.35-4.725)+Vector3.UP*((low if s<0 else high)+0.24),Vector3(3,0.022,0.78),PAINT,"trim",a)
		for t:int in [19,60,101]:
			if not vertical and p.index.y in [7,9] and p.index.x in [2,6,8,11]:
				continue
			if vertical and t==60 and p.index.y==6:
				continue
			var base := axis*t+side*(d+s*6.37)+Vector3.UP*snappedf(lerpf(low,high,(t-12.0)/96.0),0.4)
			p.box(base+Vector3.UP*3,Vector3(0.18,6,0.18),STEEL,"trim")
			p.box(base+Vector3.UP*0.85,Vector3(0.42,1,0.42),STEEL,"trim")
			var bulb := base+Vector3.UP*5.8-side*s*1.5
			p.box(bulb+Vector3.UP*0.32+side*s*0.6,Vector3(0.48,0.24,2.1),STEEL,"trim",a)
			p.box(bulb,Vector3(0.45,0.4,1), "ffe3ac","glow",a)
			p.lights.append(bulb)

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

static func _pass(p:RefCounted) -> void:
	var base:=Elevation.junction(p.index)*1.2
	p.box(Vector3(60,base-0.53,60),Vector3(104,1,104),"486747","trim")
	for run in 3:
		var z:=24+36*run
		var h:=base+run*3.2
		var d:=1 if run!=1 else -1
		for j in 8:
			var x:=60+d*(j*9-31.5)
			var top:=h+(j+1)*0.4+0.22
			p.box(Vector3(x,top*0.5,z),Vector3(9,top,14),ROAD)
			if p.lod==2: continue
			p.box(Vector3(x,top+0.02,z),Vector3(4,0.03,0.22),PAINT,"trim")
			for s:int in [-1,1]:
				p.box(Vector3(x,top+0.42,z+s*6.8),Vector3(9,0.84,0.38),STONE)
				p.box(Vector3(x,top+0.89,z+s*6.8),Vector3(1,0.14,0.44),"ffd471","glow")
		var top:=h+3.42
		var length:=50 if run<2 else 15
		p.box(Vector3(60+44*d,top/2,z-7+length/2.0),Vector3(16,top,length),ROAD)
		if p.lod==0:
			for k in 6:
				var pos:=Vector3(31+11*k,base,z+17)
				if run<2: preload("res://src/world/flora_library.gd").tree(p,pos,k+run)
	p.box(Vector3(16,(base+0.22)/2,19.5),Vector3(16,base+0.22,23),ROAD)
	p.box(Vector3(104,(base+9.82)/2,108),Vector3(16,base+9.82,8),ROAD)
