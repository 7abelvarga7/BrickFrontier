extends RefCounted

const Elevation:=preload("res://src/world/elevation_map.gd")
const STONE := "b6b5ad"
const STEEL := "384757"
const PAINT := "e7dfc9"
const ROAD := "59616b"

static func build(p:RefCounted) -> void:
	var i:Vector2i = p.index
	_return_way(p)
	if Elevation.pass_road(i): _pass(p)
	if i.y==10 and i.x in [3,4]: _plaza(p)
	if i.y==0 and i.x in [4,12]: _outbound(p)
	if i.y==6:
		_highway(p)
	if i.x==9:
		_waterfront(p)
	if p.lod==2:
		_rail(p)
		return
	_road(p,false,0)
	_road(p,true,0)
	if i.x==14:
		_road(p,true,120)
	if i.y==13:
		_road(p,false,120)
	if i==Vector2i(0,7):
		p.box(Vector3(-20,0.11,0),Vector3(28,0.22,10),ROAD)
	_rail(p)

static func _road(p:RefCounted,vertical:bool,d:float) -> void:
	var axis := Vector3.BACK if vertical else Vector3.RIGHT
	var side := Vector3.RIGHT if vertical else Vector3.BACK
	var a := PI/2 if vertical else 0.0
	var base_index:Vector2i = p.index + (Vector2i.RIGHT if vertical else Vector2i.DOWN) * (1 if d>0 else 0)
	var low:=Elevation.junction(base_index)*1.2
	var high:=Elevation.junction(base_index+(Vector2i.DOWN if vertical else Vector2i.RIGHT))*1.2
	var cuts:=roundi(absf(high-low)/0.4)
	var run:=96.0/maxi(1,cuts)
	for k in cuts+1:
		var y:=lerpf(low,high,float(k)/maxi(1,cuts))
		var l:float = (6 if vertical else 0) if k==0 else 12+(k-0.5)*run
		var r:float = (114 if vertical else 120) if k==cuts else 12+(k+0.5)*run
		var thickness:=0.22 if y<0.1 else 1.65
		p.box(axis*((l+r)/2)+side*d+Vector3.UP*(y+0.22-thickness/2),Vector3(r-l,thickness,12),ROAD,"solid",a)
		l=maxf(l,8)
		r=minf(r,112)
		for edge:int in [-1,1]:
			var pos:=axis*((l+r)/2)+side*(d+edge*7)
			p.box(pos+Vector3.UP*(y-0.43),Vector3(r-l,1.62,2),STONE,"solid",a)
			if p.lod==0:
				p.box(pos-side*edge*1.3+Vector3.UP*(y+0.232),Vector3(r-l,0.015,0.15),PAINT,"trim",a)
	for s:int in [-1,1]:
		if p.lod==1:
			continue
		for j in 8:
			p.box(axis*(60+50*s)+side*(d+j*1.35-4.725)+Vector3.UP*((low if s<0 else high)+0.24),Vector3(3,0.022,0.78),PAINT,"trim",a)
		for t:int in [19,60,101]:
			if vertical and t==60 and p.index.y==6:
				continue
			var base := axis*t+side*(d+s*6.37)+Vector3.UP*snappedf(lerpf(low,high,(t-12.0)/96.0),0.4)
			p.box(base+Vector3.UP*3,Vector3(0.18,6,0.18),STEEL,"trim")
			p.box(base+Vector3.UP*0.85,Vector3(0.42,1,0.42),STEEL,"trim")
			var bulb := base+Vector3.UP*5.8-side*s*1.5
			p.box(bulb+Vector3.UP*0.32+side*s*0.6,Vector3(0.48,0.24,2.1),STEEL,"trim",a)
			p.box(bulb,Vector3(0.45,0.4,1), "ffe3ac","glow",a)
			p.lights.append(bulb)
	if p.lod==0:
		for j in range(14,108,6):
			p.box(axis*j+side*d+Vector3.UP*(0.23+snappedf(lerpf(low,high,(j-12.0)/96.0),0.4)),Vector3(3,0.014,0.19),PAINT,"trim",a)

static func _waterfront(p:RefCounted) -> void:
	for s:int in [-1,1]:
		for t in range(0,120,6):
			var z:float = p.index.y*120-840+t+3
			var x := clampf(60+sin(z*PI/240)*15+s*(27+18*(1-smoothstep(70,126,absf(z-120)))),10,110)
			if t>=12 and t<108:
				p.box(Vector3(x,0.15,t+3),Vector3(6,0.3,6),"c4b397","solid")
				p.box(Vector3(x+s*6,-0.09,t+3),Vector3(6,0.54,6),ROAD,"solid")
			p.box(Vector3(x-s*2,-4.3,t+3),Vector3(1,8.6,6),STONE,"trim")
		if p.lod>0:
			continue
		var at:=Vector3(39,0.4,s*7.7)
		var prev:=at
		for j in range(1,15):
			var t:=j/14.0
			var nxt:=at+Vector3(42*t,25*t*(1-t),0)
			p.beam(prev,nxt,0.6,STONE)
			if j%2==1:
				p.box(Vector3(nxt.x,nxt.y/2,nxt.z),Vector3(0.18,nxt.y,0.18),STEEL,"trim")
			prev=nxt
		p.box(Vector3(60,-0.36,s*7.7),Vector3(104,0.8,0.6),STONE,"trim")
		for x:int in [39,81]:
			p.box(Vector3(x,-4.32,s*7.25),Vector3(3,8.8,3),STONE)
		if p.index.y in [7,8]:
			p.box(Vector3(60+s*33,0.07,65),Vector3(22,0.3,4),"907560")

static func _highway(p:RefCounted) -> void:
	p.box(Vector3(60,9.3,60),Vector3(120,1.4,26),ROAD)
	for s:int in [-1,1]:
		var ramp:bool = p.index.x in [0,4,10,14]
		if ramp:
			var rising:bool = (s==1)==(p.index.x in [0,10])
			var corner:bool = s==-1 and p.index.x in [0,14]
			if not corner:
				p.box(Vector3(30 if rising else 90,10.6,60+s*12.7),Vector3(60,1.2,0.6),STONE)
			var express:bool=s==1 and p.index.x in [10,14]
			var n:=30 if express else 25
			var step:=100.0/n
			for k in n:
				var y:=minf(10.0,0.4*((k+1) if rising else (n-k)))
				var x:=10+(k+0.5)*step
				p.box(Vector3(x,y/2,60+s*16.5),Vector3(step,y,7),ROAD)
				p.box(Vector3(x,y+0.48,60+s*19.8),Vector3(step,0.96,0.4),STONE)
		else:
			p.box(Vector3(60,10.6,60+s*12.7),Vector3(120,1.2,0.6),STONE)
		for x:int in [24,96]:
			p.box(Vector3(x,0 if p.index.x==9 else 4.3,60+s*8),Vector3(2.6,17.2 if p.index.x==9 else 8.6,2.6),STONE)
		if p.index.x==9:
			p.box(Vector3(60,17,60+s*13),Vector3(120,1,1),"496471","trim")
			if p.lod==2: continue
			for j in range(0,120,10):
				var base:=Vector3(j,10.1 if j%20==0 else 17,60+s*13)
				var end:=Vector3(j+10,17 if j%20==0 else 10.1,60+s*13)
				p.beam(base,end,0.78,"496471")
	if p.lod==2:
		return
	p.box(Vector3(60,10.35,60),Vector3(120,0.7,0.5),STONE)
	for z:int in [52,56,64,68]:
		for x in range(0,120,8):
			p.box(Vector3(x+2,10.02,z),Vector3(4,0.02,0.16),PAINT,"trim")
	if p.index.x in [2,11]:
		p.box(Vector3(113,15.5,60),Vector3(8,0.65,26),"eab441")
		for z in range(48,73,4):
			p.box(Vector3(113,12.6,z),Vector3(3,5.2,0.7),"d8a53b")
			p.box(Vector3(113,12,z),Vector3(3.1,1.5,0.8),"314450","trim")
	elif p.index.x%3==0:
		for s:int in [-1,1]:
			p.box(Vector3(45,14,60+s*12),Vector3(0.4,8,0.4),STEEL)
			p.box(Vector3(45,17,60+s*6),Vector3(0.5,3,10),"276b57","trim")
			for k in range(3):
				p.box(Vector3(45,16.3+k*0.64,60+s*6),Vector3(0.56,0.2,6-k),PAINT,"trim")
		p.box(Vector3(45,18.7,60),Vector3(0.45,0.4,25),STEEL,"trim")
		for side:int in [-1,1]:
			p.sign(Vector3(45+side*0.31,17,60+side*6),"CAPE   7" if side==1 else "CENTRAL   9",7,side*PI/2)

static func _rail(p:RefCounted) -> void:
	var i:Vector2i = p.index
	if i.y in [7,9] and i.x in range(1,13):
		var a := 20 if i.x==1 else 0
		var b := 100 if i.x==12 else 120
		_beam(p,Vector3(a,0,0),Vector3(b,0,0))
		for x:int in [25,95]:
			_pier(p,Vector3(x,0,0),0)
		if p.lod<2 and i.x in [2,6,8,11]:
			for side:int in [-1,1]:
				var z := side*6
				p.box(Vector3(60,7.8,z),Vector3(36,1.2,3.8),STONE)
				p.box(Vector3(60,13,z),Vector3(36,0.5,4.5),"386486")
				p.box(Vector3(60,10.6,z+side*1.8),Vector3(34,4.4,0.14),"b8dbee","glass")
				for x:int in [44,52,68,76]:
					p.box(Vector3(x,10.6,z+side*1.6),Vector3(0.35,4.4,0.35),STEEL)
				p.sign(Vector3(60,12.5,z+side*2.15),"SKYLINE  %02d"%i.x,9,0 if side>0 else PI)
				for k in 20:
					p.box(Vector3(41.5-k,8.0-k*0.4,side*7.5),Vector3(1,0.8,2.4),STONE)
	if i.x in [1,13] and i.y in [7,8]:
		_beam(p,Vector3(0,0,20 if i.y==7 else 0),Vector3(0,0,100 if i.y==8 else 120))
		for z:int in [25,95]:
			_pier(p,Vector3(0,0,z),PI/2)
		var sx := 1 if i.x==1 else -1
		var sz := 1 if i.y==7 else -1
		var center := Vector3(20*sx,0,20 if i.y==7 else 100)
		var prev := center-Vector3(0,0,20*sz)
		for j in range(1,11):
			var t := j*PI/20
			var nxt := center-Vector3(sx*20*sin(t),0,sz*20*cos(t))
			_beam(p,prev,nxt)
			prev = nxt

static func _pier(p:RefCounted,at:Vector3,a:float) -> void:
	var extra:=9 if p.index.x==9 else 0
	p.box(at+Vector3.UP*(3.35-extra*0.5),Vector3(1.3,6.7+extra,0.72),STONE,"solid",a)
	p.box(at+Vector3.UP*6.7,Vector3(1.5,0.8,7.5),STONE,"solid",a)

static func _beam(p:RefCounted,a:Vector3,b:Vector3) -> void:
	var u := (b-a).normalized()
	var yaw := atan2(-u.z,u.x)
	var span := a.distance_to(b)
	for s:int in [-1,1]:
		var center := (a+b)*0.5+u.cross(Vector3.UP)*2.5*s
		p.box(center+Vector3.UP*7.35,Vector3(span+0.65,0.9,1.5),"63707b","solid",yaw)
		p.box(center+Vector3.UP*7.9,Vector3(span+0.56,0.2,1.08),"d7e2ea","trim",yaw)

# The outer carriageway crosses over the north avenue. Corners are open
# junctions, with the divider ending before the turn.
static func _return_way(p:RefCounted) -> void:
	var i:Vector2i=p.index
	if i.y>6: return
	if i.y==0:
		p.box(Vector3(60,9.3,0),Vector3(120,1.4,22),ROAD)
		for s:int in [-1,1]:
			if s<0 and i.x in [4,12]:
				for dx:int in [24,96]:
					p.box(Vector3(dx,10.5,-10.7),Vector3(48,1,0.6),STONE)
				continue
			var span:=96 if i.x in [0,14] else 120
			p.box(Vector3(60+(120-span)*(1 if i.x==0 else -1)*0.5,10.5,10.7*s),Vector3(span,1,0.6),STONE)
			p.box(Vector3(60,0 if i.x==9 else 4.3,7*s),Vector3(2,17.2 if i.x==9 else 8.6,2),STONE)
	if i.x not in [0,14]: return
	var x:=0 if i.x==0 else 120
	var lo:float=11 if i.y==0 else 0
	var hi:float=47 if i.y==6 else 120
	var mid:float=(lo+hi)/2
	p.box(Vector3(x,9.3,mid),Vector3(22,1.4,hi-lo),ROAD)
	for s:int in [-1,1]:
		p.box(Vector3(x+s*10.7,10.5,mid),Vector3(0.6,1,hi-lo),STONE)
		p.box(Vector3(x+s*7,4.3,mid),Vector3(2,8.6,2),STONE)
	if i.y in [0,6]:
		var side:=1 if x==0 else -1
		var z:=0 if i.y==0 else 60
		p.box(Vector3(x-side*5.5,9.3,z),Vector3(11,1.4,22 if i.y==0 else 26),ROAD)

static func _plaza(p:RefCounted) -> void:
	var a:=Vector3(5,0.12,9)
	var b:=Vector3(115,0.12,111)
	var yaw:=-atan2(102,110)
	var axis:=(b-a).normalized()
	var side:=axis.cross(Vector3.UP)
	var center:=(a+b)*0.5
	p.box(center,Vector3(a.distance_to(b),0.2,12),ROAD,"trim",yaw)
	for k in 16:
		var t:=k*TAU/16
		var d:=Vector3(cos(t),0,sin(t))
		p.box(center+d*15.0+Vector3.UP*(0.104+k*0.001),Vector3(10,0.045,8),ROAD,"trim",-t)
		p.box(center+d*9.5+Vector3.UP*0.22,Vector3(1,0.54,4),STONE,"trim",-t)
	p.box(center+Vector3.UP*0.35,Vector3(14,0.55,14),"287882")
	p.box(center+Vector3.UP*2,Vector3(4,4,4),STONE)
	p.box(center+Vector3.UP*5,Vector3(4,2,4),"dda638","trim",PI/4)
	if p.lod!=0: return
	for s:int in [-1,1]:
		for j in range(24,66,7):
			p.box(center+axis*j*s+Vector3.UP*0.12,Vector3(3,0.02,0.24),PAINT,"trim",yaw)
		var portal:=center+axis*42*s
		for k:int in [-1,1]:
			p.box(portal+side*7*k+Vector3.UP*4,Vector3(12,8,2),STONE,"trim",yaw)
			for j in 4:
				p.box(portal+side*(5.6-j*0.9)*k+Vector3.UP*(6+j*0.85),Vector3(12,1,1.3),STONE,"trim",yaw)
		p.box(portal+Vector3.UP*9.3,Vector3(12,1.2,16),STONE,"trim",yaw)

static func _outbound(p:RefCounted) -> void:
	# Two northern exits fan away from the elevated carriageway
	# and disappear into the terraced approach at grade.
	for k in 25:
		var h:float=(25-k)*0.4
		var x:=60+12.0*(1.0-cos(k*PI/24))
		var z:float=-13-4*k
		p.box(Vector3(x,h/2,z),Vector3(14,h,4),ROAD)
		if p.lod!=0: continue
		for side:int in [-1,1]:
			p.box(Vector3(x+6.6*side,h+0.5,z),Vector3(0.65,1,4),STONE)
		if k%2==0:
			p.box(Vector3(x,h+0.018,z),Vector3(0.22,0.02,2),PAINT,"trim")

# Three traverses climbing eight brick courses, with flat hairpin landings.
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
