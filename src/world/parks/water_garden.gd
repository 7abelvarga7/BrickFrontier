extends RefCounted

const STONE:="dcc9a4"
const JADE:="216451"
const GOLD:="dea948"
const WOOD:="84482d"
const SPRAY:="acedef"
const SIDES:=[-1,1]

# Both shores use the same local waterline. The two jogging paths remain clear.
static func build(p:RefCounted,a:Vector3,id:int,central:bool)->void:
	p.nav.reserve("lake",AABB(a-Vector3(25,0,5.6),Vector3(50,9,11.2)))
	var formal:=not central and id%4==0
	var crossing:=central or id%3==0
	var width:=4 if p.lod<2 else 8
	for j in range(0,48,width):
		var x:=j+width*0.5-24
		var span:float=2.8+2.35*sin(PI*(x+24)/48)+0.48*cos(id+x*0.43)
		var bend:float=0.54*sin(id*0.7+x*0.28)
		if formal:
			span=4.5 if absf(x)<19 else 3.0
			bend=0.0
		elif not crossing:
			span=3.0+1.6*pow(sin((x+24)*PI/24),2)
			bend=0.94*cos(x*0.23+id)
		var center:=a+Vector3(x,0.245,bend)
		p.tag("lake/%d"%j,"stone",true,true)
		p.box(center,Vector3(width,0.16,span*2),"15788a" if j%12 else "197f8e","trim")
		if p.lod<2:
			for side:int in SIDES:
				var shore:=center+Vector3(0,0,span*side)
				p.box(shore,Vector3(width,0.4,0.61),STONE if central else "918675","trim")
				if p.lod>0 or absf(x-11)<4 or absf(x+5)<5 or x<=-16:continue
				_wetland(p,shore,side,j+id)
		p.tag("")
	var east:=a+Vector3(11,0,0)
	if crossing:
		_bridge(p,east)
	elif formal:
		for j in range(-3,4):
			p.box(east+Vector3(0.55*sin(j*2.0),0.28,1.55*j),Vector3(2.4,0.36,1.28),STONE)
	else:
		_boathouse_pier(p,east)
	var focus:=a+Vector3(-5,0,0)
	if (central and p.index.y==8) or id%3==0:
		_cascade(p,focus)
	elif central or id%3==1:
		orrery(p,focus+Vector3.UP*0.32,id)
	else:
		_jets(p,focus)
	if p.lod!=0:return
	for j in 3:
		var duck:=a+Vector3(-17-j*1.7,0.51 if j>0 else 0.59,(j-1)*1.12)
		var down:=0.72 if j>0 else 1.0
		p.box(duck,Vector3(1.3,0.59,0.8)*down,STONE if j==0 else GOLD,"trim")
		p.box(duck+Vector3(0.46,0.51,0)*down,Vector3.ONE*0.64*down,JADE if j==0 else GOLD,"trim")
		p.box(duck+Vector3(0.94,0.48,0)*down,Vector3(0.52,0.17,0.43)*down,"ef7626","trim")
		for side:int in SIDES:
			p.box(duck+Vector3(-0.88,0.34-duck.y,side*0.49),Vector3(1.12,0.04,0.08),SPRAY,"trim",side*0.36)

static func _boathouse_pier(p:RefCounted,a:Vector3)->void:
	p.tag("jetty/deck","wood",true,true)
	p.box(a+Vector3(0,0.48,-3.2),Vector3(3.8,0.34,6.6),WOOD)
	if p.lod<2:
		for side:int in SIDES:
			for z:int in [-6,0]:
				var post:=a+Vector3(side*1.72,0.64,z)
				p.box(post,Vector3(0.42,1.28,0.42),JADE)
				p.box(post+Vector3.UP*0.68,Vector3(0.48,0.12,0.48),STONE,"trim")
		if p.lod==0:
			for j in 10:
				p.box(a+Vector3(0,0.68,-6.12+j*0.65),Vector3(3.32,0.07,0.61),"c6814b","trim")
	p.tag("jetty/skiff","wood")
	var hull:=a+Vector3(0,0.44,1.94)
	p.box(hull,Vector3(6,0.32,2.1),JADE)
	for side:int in SIDES:
		p.box(hull+Vector3(0,0.39,side),Vector3(6,0.58,0.23),"ce4b32","trim")
		p.box(hull+Vector3(side*2.98,0.39,0),Vector3(0.26,0.58,1.94),STONE,"trim")
		p.box(hull+Vector3(side*1.54,0.48,0),Vector3(0.72,0.16,1.91),WOOD,"trim")
		if p.lod==0:
			p.beam(hull+Vector3(-1,0.73,side*0.16),hull+Vector3(1.7,0.73,side*1.44),0.14,STONE)
	p.tag("")

static func _wetland(p:RefCounted,a:Vector3,side:int,id:int)->void:
	var at:=a+Vector3(0,0.12,-side*1.34)
	if id%3==0:
		for k in 3:
			var stem:=at+Vector3(k*0.48-0.8,0,0.24*cos(k*3.1))
			var h:=1.1+k*0.27
			p.box(stem+Vector3.UP*(h*0.5-0.05),Vector3(0.14,h,0.14),"699533","trim")
			p.box(stem+Vector3.UP*h,Vector3(0.3,0.58,0.3),"854829","trim")
	else:
		p.shape("cylinder",at,Vector3(1.74,0.13,1.74),"6da639","trim")
		for k in 3:
			p.box(at+Vector3.UP*(0.14+k*0.025),Vector3(1.16,0.19,0.38),"eb7198" if id%2 else "fff4da","trim",k*PI/3)
		p.box(at+Vector3.UP*0.31,Vector3.ONE*0.8,GOLD,"stud")

# A continuous stair-step arch uses the city's normal solid collision records.
static func _bridge(p:RefCounted,a:Vector3)->void:
	if p.lod==2:
		p.box(a+Vector3.UP*0.84,Vector3(4.6,0.68,13),WOOD,"trim")
		return
	var last:=Vector3.ZERO
	for j in range(-4,5):
		var mid:=a+Vector3(0,0.17+0.05*(16-j*j),j*1.44)
		p.tag("footbridge/%d"%j,"wood",true,true)
		p.box(mid,Vector3(4.6,0.4,1.44),WOOD,"solid")
		for side:int in SIDES:
			var rail:=mid+Vector3(side*2.15,1.46,0)
			if j>-4:
				var prior:=last+Vector3(side*2.15,1.46,0)
				p.beam(prior,rail,0.19,JADE)
				if p.lod==0:
					# Cast-iron lattice follows each step of the arch.
					var foot:=Vector3.DOWN*1.03
					p.beam(prior+foot,rail+foot,0.12,JADE)
					p.beam(prior,rail+foot,0.085,JADE)
					p.beam(prior+foot,rail,0.085,JADE)
					p.box((prior+rail+foot)*0.5,Vector3(0.18,0.22,0.22),GOLD,"trim")
			if absi(j)==4 and p.lod==0:
				p.box(rail+Vector3.UP*0.65,Vector3(0.44,0.68,0.44),"ffd692","glow")
				p.box(rail+Vector3.UP*1.02,Vector3(0.61,0.12,0.61),JADE,"trim")
				p.box(rail+Vector3.UP*1.15,Vector3(0.23,0.16,0.23),GOLD,"trim")
				if side*j>0:p.lights.append(rail+Vector3.UP*0.65)
			if j%2==0:
				p.box(rail-Vector3.UP*0.66,Vector3(0.27,1.52,0.27),JADE,"solid")
				if p.lod==0:p.box(rail+Vector3.UP*0.21,Vector3(0.4,0.26,0.4),GOLD,"trim")
			if absi(j)==2:
				p.box(mid+Vector3(side*1.8,-0.43,0),Vector3(0.53,0.73,0.53),"635747")
		if p.lod==0:
			p.box(mid+Vector3.UP*0.205,Vector3(4.16,0.05,1.35),"b37346","trim")
		last=mid
	p.tag("")

static func _cascade(p:RefCounted,a:Vector3)->void:
	p.tag("fountain/pillar","stone",true,true)
	p.shape("cylinder",a+Vector3.UP*2.9,Vector3(1.14,5.8,1.14),JADE)
	for k in 4:
		var r:=8-k*1.82
		var rim:=a+Vector3.UP*(k*1.45+0.56)
		p.shape("cylinder",rim,Vector3(r,0.47,r),STONE,"trim")
		p.shape("cylinder",rim+Vector3.UP*0.18,Vector3(r+0.17,0.12,r+0.17),GOLD,"trim")
		p.shape("cylinder",rim+Vector3.UP*0.26,Vector3(r-0.28,0.12,r-0.28),"44b7ca","trim")
		if p.lod!=0 or k==0:continue
		for j in 8:
			var u:=Vector3.RIGHT.rotated(Vector3.UP,j*PI/4)
			var lip:=rim+u*(r*0.5-0.17)+Vector3.UP*0.33
			var crest:=lip+u*0.42+Vector3.UP*0.1
			p.beam(lip,crest,0.2,SPRAY)
			p.beam(crest,lip+u*0.74+Vector3.DOWN*1.46,0.22,"57c8d6")
	p.shape("dome",a+Vector3.UP*5.95,Vector3(1.46,1.1,1.46),GOLD,"trim")
	if p.lod==0:p.lights.append(a+Vector3.UP*6.4)
	p.tag("")

static func _jets(p:RefCounted,a:Vector3)->void:
	for j in range(-2,3):
		var foot:=a+Vector3(j*3,0.33,0)
		var h:=5.8-absf(j)*1.73
		p.shape("cylinder",foot,Vector3(1.65,0.34,1.65),GOLD,"trim")
		p.box(foot+Vector3.UP*h*0.5,Vector3(0.4,h,0.4),"4fbccd","trim")
		if p.lod>0:continue
		for side:int in SIDES:
			var crest:=foot+Vector3(0,h,side*0.8)
			p.beam(foot+Vector3.UP*(h-0.62),crest,0.16,SPRAY)
			p.beam(crest,foot+Vector3(0,0,side*2),0.14,"62ccda")
		p.box(foot+Vector3.UP*h,Vector3.ONE*0.51,"dbfafe","glow")

# Three tilted brass meridians frame a stepped sun and its orbiting planets.
static func orrery(p:RefCounted,a:Vector3,id:int)->void:
	p.tag("orrery/plinth","stone",true,true)
	for j in 3:
		var w:=5.5-j*1.1
		p.box(a+Vector3.UP*(0.36+j*0.72),Vector3(w,0.72,w),STONE if j!=1 else JADE,"solid")
	p.shape("cylinder",a+Vector3.UP*3.7,Vector3(0.72,3.2,0.72),JADE)
	var sun:=a+Vector3.UP*5.6
	p.box(sun,Vector3.ONE*1.9,GOLD,"studded",PI/4)
	p.box(sun,Vector3(2.42,1.17,2.42),"ffd06b","trim")
	if p.lod<2:
		var count:=16 if p.lod==0 else 8
		for ring in (3 if p.lod==0 else 2):
			var axis:=Vector3.RIGHT.rotated(Vector3.UP,id*0.37+ring*PI/3)
			var radial:=Vector3.UP.rotated(axis,ring*0.25-0.2)*(2.66+ring*0.29)
			var prev:=sun+radial
			for j in range(1,count+1):
				var next:=sun+radial.rotated(axis,j*TAU/count)
				p.beam(prev,next,0.16,GOLD if ring!=1 else JADE)
				if j==ring+3:p.box(next,Vector3.ONE*0.66,["db5131","5ca7dd",STONE][ring],"trim",PI/4)
				prev=next
	p.tag("")
