class_name TransitBuilder
extends RefCounted

const Elevation:=preload("res://src/world/elevation_map.gd")
const STONE := "a6a9a2"
const STEEL := "384757"
const PAINT := "fff1cf"
const ROAD := "3d444e"

const MAIN:=24.0
const UPPER:=34.0
const RAIL:=26.0

static func build(p:RefCounted)->void:
	var i:Vector2i=p.index
	_return_way(p)
	if i.y==0 and i.x in [4,12]: _outbound(p)
	if i.y==6:
		_highway(p)
		_express(p)
	_rail(p)

static func _express(p:RefCounted)->void:
	var i:int=p.index.x
	if i<1 or i>13:return
	var climb:=i in [1,13]
	var grade:=(1 if i==1 else -1)/12.0 if climb else 0.0
	for j in 10:
		var x:=j*12.0+6
		var h:=UPPER if not climb else MAIN+5.0+grade*(x-60)
		_strip(p,Vector3(x,h-0.65,60),Vector3(12,1.3,9),ROAD,true,"road",grade)
		if p.lod<2:
			_strip(p,Vector3(x,h+0.022,60),Vector3(4.2,0.03,0.22),"ffbd29",true,"trim",grade)
		if h>25:
			for side:int in [-1,1]:
				_strip(p,Vector3(x,h+0.44,60+side*4.35),Vector3(12,0.88,0.3),"465470",true,"solid",grade)
	if not climb:
		for x:int in [25,95]:
			for side:int in [-1,1]:
				_support(p,Vector3(x,28.1,60+side*12.35),Vector3(2,8.2,0.66),STEEL)
			p.box(Vector3(x,32,60),Vector3(2,1.5,25),STEEL,"trim")

static func _highway(p:RefCounted) -> void:
	_ramp(p,Vector3(60,23.3,60),Vector3(120,1.4,26),0.0,ROAD)
	for s:int in [-1,1]:
		var ramp:bool = p.index.x in [0,4,10,14]
		if ramp:
			var rising:bool = (s==1)==(p.index.x in [0,10])
			var corner:bool = s==-1 and p.index.x in [0,14]
			if not corner:
				p.box(Vector3(30 if rising else 90,24.6,60+s*12.7),Vector3(60,1.2,0.6),STONE)
			var wx:float=60+p.index.x*120+(0 if rising else 120)
			var floor_y:=Elevation.offset(wx,-60+s*16.5)
			var approach:=floor_y+0.22
			var grade:=(MAIN-approach)/86.0*(1 if rising else -1)
			for k in 2:
				var span:=86.0 if k==0 else 18.0
				var x:=51.0 if k==0 else 103.0
				if not rising: x=120-x
				var y:=(MAIN+approach)/2 if k==0 else MAIN
				var tilt:=grade if k==0 else 0.0
				_ramp(p,Vector3(x,y-0.75,60+s*16.5),Vector3(span,1.5,7),tilt,ROAD)
				_ramp(p,Vector3(x,y+0.48,60+s*19.8),Vector3(span,0.96,0.4),tilt,STONE)
			for u:int in [40,80,104]:
				var top:=lerpf(approach,MAIN,minf(1,(u-8.0)/86))-1.5
				_support(p,Vector3(u if rising else 120-u,top/2,60+s*16.5),Vector3(2,top,2),STONE)

		else:
			p.box(Vector3(60,24.6,60+s*12.7),Vector3(120,1.2,0.6),STONE)
		for x:int in [24,96]:
			_support(p,Vector3(x,5.1 if p.index.x==9 else 11.3,60+s*8),Vector3(2.6,35 if p.index.x==9 else 22.6,2.6),STONE)
		if p.index.x==9:
			p.box(Vector3(60,31,60+s*13),Vector3(120,1,1),"496471","trim")
			if p.lod==2: continue
			for j in range(0,120,10):
				var base:=Vector3(j,24.1 if j%20==0 else 31,60+s*13)
				var end:=Vector3(j+10,31 if j%20==0 else 24.1,60+s*13)
				p.beam(base,end,0.78,"496471")
	if p.lod==2:
		return
	if p.index.x in [0,14]:p.box(Vector3(60,24.35,60),Vector3(120,0.7,0.5),STONE)
	for z:int in [52,56,64,68]:
		for x in range(0,120,8):
			p.box(Vector3(x+2,24.02,z),Vector3(4,0.02,0.16),PAINT,"trim")
	if p.index.x in [2,11]:
		for side:int in [-1,1]:
			p.box(Vector3(113,29.5,60+8*side),Vector3(8,0.65,9),"eab441")
		for z:int in [48,52,56,64,68,72]:
			p.box(Vector3(113,26.6,z),Vector3(3,5.2,0.7),"d8a53b")
			p.box(Vector3(113,26,z),Vector3(3.1,1.5,0.8),"314450","trim")
	elif p.index.x%3==0:
		for s:int in [-1,1]:
			p.box(Vector3(45,27.5,60+s*12),Vector3(0.4,7,0.4),STEEL)
			p.box(Vector3(45,29.5,60+s*6),Vector3(0.5,3,10),"276b57","trim")
			for k in range(3):
				p.box(Vector3(45,28.8+k*0.64,60+s*6),Vector3(0.56,0.2,6-k),PAINT,"trim")
		p.box(Vector3(45,31.1,60),Vector3(0.45,0.4,25),STEEL,"trim")
		for side:int in [-1,1]:
			p.sign(Vector3(45+side*0.31,29.5,60+side*6),"CAPE   7" if side==1 else "CENTRAL   9",7,side*PI/2)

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
				p.box(Vector3(88,25.8,z),Vector3(28,1.2,3.8),STONE)
				p.box(Vector3(88,31,z),Vector3(28,0.5,4.5),"386486")
				p.box(Vector3(88,28.6,z+side*1.8),Vector3(26,4.4,0.14),"b8dbee","glass")
				for x:int in [76,82,94,100]:
					p.box(Vector3(x,28.6,z+side*1.6),Vector3(0.35,4.4,0.35),STEEL)
				p.sign(Vector3(88,30.5,z+side*2.15),"SKYLINE  %02d"%i.x,9,0 if side>0 else PI)
				for x:int in [79,95]:
					var floor_y:=Elevation.offset(i.x*120+60+x,i.y*120-840+side*7)
					p.box(Vector3(x,(25.2+floor_y)/2,side*7.5),Vector3(1.2,25.2-floor_y,0.75),STEEL)
				_station_steps(p,i,side)
				var street:=Elevation.offset(i.x*120+148,i.y*120-840+side*7.1)+0.38
				p.box(Vector3(88,26.42,side*4.4),Vector3(27.5,0.03,0.18),"ffbd29","trim")
				for level:float in [street,26.4]:
					p.box(Vector3(88,level+0.022,side*6.6),Vector3(2.9,0.04,1.9),"267aa3","trim")
				p.box(Vector3(88,street+3,side*8.15),Vector3(4,1.1,0.18),"17547e","trim")
				p.sign(Vector3(88,street+3,side*8.02),"M1 LIFT",3.7,PI if side>0 else 0)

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
	p.tag("rail/pier_%s"%at,"rail",true,true)
	var extra:=13 if p.index.x==9 else 0
	p.box(at+Vector3.UP*(12.35-extra*0.5),Vector3(1.3,24.7+extra,0.72),STONE,"solid",a)
	p.nav.reserve("pier",AABB(at-Vector3(0.75,extra,0.75),Vector3(1.5,25.1+extra,1.5)))
	p.box(at+Vector3.UP*24.7,Vector3(1.5,0.8,7.5),STONE,"solid",a)
	p.tag("","")

static func _beam(p:RefCounted,a:Vector3,b:Vector3) -> void:
	var u := (b-a).normalized()
	var yaw := atan2(-u.z,u.x)
	var span := a.distance_to(b)
	for s:int in [-1,1]:
		var center := (a+b)*0.5+u.cross(Vector3.UP)*2.5*s
		p.tag("rail/beam_%s"%center,"rail",false,true)
		p.nav.reserve("rail",Transform3D(Basis(Vector3.UP,yaw),center+Vector3.UP*26.9)*AABB(Vector3(-span/2,-2,-1.5),Vector3(span,5,3)))
		p.box(center+Vector3.UP*25.35,Vector3(span+(0.65 if span<4 else 0.0),0.9,1.5),"63707b","solid",yaw)
		p.box(center+Vector3.UP*25.9,Vector3(span+(0.56 if span<4 else 0.0),0.2,1.08),"d7e2ea","trim",yaw)
	p.tag("","")

# The outer carriageway crosses over the north avenue. Corners are open
# junctions, with the divider ending before the turn.
static func _return_way(p:RefCounted) -> void:
	var i:Vector2i=p.index
	if i.y>6: return
	if i.y==0:
		if i.x in [1,2,3,5,6,7,8,9,10,11]:
			for k in 12:
				_strip(p,Vector3(k*10+5,23.3,0),Vector3(10,1.4,22),ROAD,false)
				for edge:int in [-1,1]:
					_strip(p,Vector3(k*10+5,24.5,edge*10.7),Vector3(10,1,0.6),STONE,false)
			for k:int in [25,95]:
				var dz:=Elevation.north_bend(60+i.x*120+int(k))
				for side:int in [-1,1]:
					_support(p,Vector3(k,5.1,dz+side*7),Vector3(2,35,2),STONE)
			return
		_ramp(p,Vector3(60,23.3,0),Vector3(120,1.4,22),0.0,ROAD)
		for s:int in [-1,1]:
			if s<0 and i.x in [4,12]:
				for dx:int in [24,96]:
					p.box(Vector3(dx,24.5,-10.7),Vector3(48,1,0.6),STONE)
				continue
			var span:=96 if i.x in [0,14] else 120
			p.box(Vector3(60+(120-span)*(1 if i.x==0 else -1)*0.5,24.5,10.7*s),Vector3(span,1,0.6),STONE)
			_support(p,Vector3(60,5.1 if i.x==9 else 11.3,7*s),Vector3(2,35 if i.x==9 else 22.6,2),STONE)
	if i.x not in [0,14]: return
	var x:=0 if i.x==0 else 120
	var lo:float=11 if i.y==0 else 0
	var hi:float=47 if i.y==6 else 120
	var mid:float=(lo+hi)/2
	_ramp(p,Vector3(x,23.3,mid),Vector3(22,1.4,hi-lo),0.0,ROAD)
	for s:int in [-1,1]:
		p.box(Vector3(x+s*10.7,24.5,mid),Vector3(0.6,1,hi-lo),STONE)
		_support(p,Vector3(x+s*7,11.3,mid),Vector3(2,22.6,2),STONE)
	if i.y in [0,6]:
		var side:=1 if x==0 else -1
		var z:=0 if i.y==0 else 60
		_ramp(p,Vector3(x-side*5.5,23.3,z),Vector3(11,1.4,22 if i.y==0 else 26),0.0,ROAD)

static func _station_steps(p:RefCounted,i:Vector2i,side:int)->void:
	var floor_y:=Elevation.offset(i.x*120+60+74,i.y*120-840+side*7)+0.38
	var drop:=26.4-floor_y
	var steps:=maxi(1,ceili(drop/0.8))
	var run:=15.0/steps
	p.tag("station_%d/stairs"%side,"rail",true,true)
	p.nav.reserve("stairs",AABB(Vector3(56,floor_y,side*6.2-1.8),Vector3(18,drop,3.6)))
	for flight in 2:
		var z:=side*(5.3+1.8*flight)
		for k in steps:
			var x:=74-(k+0.5)*run if flight==0 else 59+(k+0.5)*run
			var top:=26.4-drop*0.5*(flight+float(k+1)/steps)
			p.box(Vector3(x,top-0.42,z),Vector3(run,0.84,1.8),STONE)
	var mid:=26.4-drop/2
	p.box(Vector3(57.5,mid-0.42,side*6.2),Vector3(3,0.84,3.6),STONE)
	var underside:=mid-0.84
	for z:float in [5.3,7.1]:
		var base:=Elevation.offset(i.x*120+117.5,i.y*120-840+side*z)
		p.box(Vector3(57.5,(underside+base)*0.5,side*z),Vector3(1,underside-base,0.8),STEEL,"solid")
		p.box(Vector3(57.5,base+0.33,side*z),Vector3(1.5,0.66,1.25),STONE,"solid")
	p.tag("","")

static func _outbound(p:RefCounted)->void:
	for k in 20:
		var x0:=72-12*cos(k*PI/20)
		var x1:=72-12*cos((k+1)*PI/20)
		var h:=MAIN*(1-(k+0.5)/20.0)
		var point:=Vector3((x0+x1)/2,h,-11-4.92*(k+0.5))
		var basis:=Basis(Vector3.RIGHT*14,Vector3.UP*1.5,Vector3(x0-x1,1.2,4.92))
		_emit(p,Transform3D(basis,point-Vector3.UP*0.75),ROAD,"road")
		for side:int in [-1,1]:
			basis.x=Vector3.RIGHT*0.65
			basis.y=Vector3.UP
			_emit(p,Transform3D(basis,point+Vector3(side*6.6,0.5,0)),STONE,"solid")
		if k%4==1 and h>2:
			_support(p,point-Vector3.UP*(h+1.5)/2,Vector3(2,h-1.5,3),STONE)

static func _ramp(p:RefCounted,at:Vector3,size:Vector3,grade:float,color:String)->void:
	var basis:=Basis.from_scale(size)
	basis.x.y=grade*size.x
	_emit(p,Transform3D(basis,at),color,"road" if color==ROAD else "solid")

static func _strip(p:RefCounted,at:Vector3,size:Vector3,color:String,upper:bool,kind:String="road",grade:float=0.0)->void:
	var x:float=60+p.index.x*120+at.x
	var l:=x-size.x/2
	var r:=x+size.x/2
	var a:=Elevation.skyway_bend(l) if upper else Elevation.north_bend(l)
	var b:=Elevation.skyway_bend(r) if upper else Elevation.north_bend(r)
	at.z+=(a+b)*0.5
	var basis:=Basis.from_scale(size)
	basis.x.z=b-a
	basis.x.y=grade*size.x
	_emit(p,Transform3D(basis,at),color,kind)

static func _emit(p:RefCounted,t:Transform3D,color:String,kind:String)->void:
	p.tag("viaduct/%s"%t.origin,"bridge",false,true)
	if kind!="trim": p.nav.reserve("bridge",t*AABB(-Vector3.ONE*0.5,Vector3.ONE))
	p.slope(t,color,kind)
	p.tag("","")

static func _support(p:RefCounted,at:Vector3,size:Vector3,color:String)->void:
	p.tag("viaduct/pier_%s"%at,"bridge",true,true)
	p.nav.reserve("pier",AABB(at-size/2,size))
	p.box(at,size,color)
	p.tag("","")
