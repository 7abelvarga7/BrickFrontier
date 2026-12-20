extends RefCounted

const Slots := preload("res://foundry/socket_system.gd")
const Frame := preload("res://data/hero_blueprints/downtown/frame.gd")
const STEEL := "25374c"
const BRASS := "ffb626"
const REVERSE:={"BRIXCORP":"BRICK SPA","STAY IN LINE":"TOE TAX","STUD FM":"SOUP FM",
	"MEGA COFFEE":"STUD BUD","PANTS?":"GLUE CLUB","ONE CAR":"FREE AIR"}
const TICKER := "DAILY NEWS    +    NIGHT LINE OPEN    +    FARES 2 STUDS"

static func entries() -> Array:
	return [
		_tower("meridian","Meridian Gold","deco",32,["e9c993","fff1c8","ffb414"],"BRIXCORP"),
		_tower("tideline","Tideline Spire","faceted",38,["087a86","75f3ea","1372ac"],"STAY IN LINE"),
		_tower("concourse","Concourse Twins","twins",25,["224985","b2deff","ff7535"]),
		_tower("press","Daily News HQ","brutalist",18,["878794","e6dcd0","ef2724"],TICKER),
		_tower("axis","Axis Corporation","octagon",46,["273457","8494ae","45f4ff"]),
		_tower("exchange","Exchange Clocktower","clock",15,["a64028","ffd3a1","18716d"],"STUD FM"),
		_tower("orchard","Orchard Terraces","garden",23,["33796e","fff0d6","92d638"],"MEGA COFFEE"),
		_tower("riveter","Riveter Works","construction",14,["495363","a7c7d7","ffbc12"]),
		_tower("kiln","Kiln Loft Offices","loft",12,["b93627","f7aa6e","3c465d"],"PANTS?"),
		_tower("airmail","Airmail Plaza","slab",27,["397da2","f6eed5","f16431"],"ONE CAR")
	]

static func _tower(id:String,title:String,style:String,floors:int,palette:Array,ad:String="") -> Dictionary:
	var enamel:String=palette[2]
	palette[2]=["314457","396c69","76573d","25374c","535c69"][floors%5]
	return {"id":id,"title":title,"style":style,"floors":floors,"palette":palette,"roof":"flat",
		"custom_crown":style in ["deco","faceted","slab"],"podium":style in ["twins","construction","octagon"],"ad":ad,"accent":enamel,"sign":"PRESS HALL" if style=="brutalist" else title.to_upper()}

static func detail(p:RefCounted,hero:Dictionary,center:Vector3,size:Vector3) -> void:
	var prefix:String=hero.id+":"+str(center)+"/"
	var front:=center+Vector3.FORWARD*size.z*0.5
	var mount:=Slots.socket(Slots.Kind.ROOF_SLOT,Transform3D(Basis.IDENTITY,Vector3.UP*size.y),Vector3(size.x,32,size.z))
	var roof:=Slots.snap(Transform3D(Basis.IDENTITY,center),mount.local).origin
	var accent:String=hero.accent
	p.tag(prefix+"crown","steel",false,true)
	match hero.style:
		"twins": Frame.twins(p,prefix,center,size,accent)
		"construction": Frame.site(p,prefix,center,size)
		"octagon": Frame.octagon(p,prefix,center,size,accent)
		"deco":
			for tier in 4:
				var span:=Vector3(size.x*(0.85-tier*0.18),4,size.z*(0.9-tier*0.19))
				var step:=roof+Vector3.UP*(2+tier*4)
				p.box(step,span,hero.palette[0])
				if p.lod<2:
					p.box(step+Vector3.UP*1.7,Vector3(span.x+0.6,0.65,span.z+0.6),accent,"trim")
			_needle(p,roof+Vector3.UP*16,accent)
			if p.lod<2:
				for x:int in [-17,-15,15,17]:
					p.box(front+Vector3(x,size.y*0.5+4,-0.5),Vector3(1,size.y-7,1.8),BRASS,"trim")
		"faceted":
			for side:int in [-1,1]:
				p.shape("wedge",roof+Vector3(side*size.x*0.18,10,0),Vector3(size.z*0.9,20,size.x*0.36),hero.palette[0],"solid",-side*PI/2)
				if p.lod<2:
					var edge:=front+Vector3(side*(size.x*0.5-2),8,0)
					p.box(edge+Vector3.UP*(size.y-8)*0.5,Vector3(4,size.y-8,4),"13afbc","glass",PI/4)
					p.beam(edge+Vector3.FORWARD*2.9,roof+Vector3.UP*20,0.65,accent)
			_needle(p,roof+Vector3.UP*19,hero.palette[1])
		"brutalist":
			for y in range(24,int(size.y),15):
				p.box(center+Vector3.UP*y,Vector3(size.x+1.6,3,size.z+2.5),hero.palette[0])
				if p.lod<2:
					p.box(front+Vector3(0,y-1.1,-1.35),Vector3(size.x,0.35,0.28),"ff2924","glow")
			_needle(p,roof+Vector3.LEFT*10,"fe3025")
		"clock": _clock(p,roof+Vector3(-13,0,6-size.z*0.5),hero.palette)
		"garden": _gardens(p,prefix,front,size)
		"loft":
			for side:int in [-1,1]:
				var chimney:=roof+Vector3(side*12,0,4)
				p.shape("cylinder",chimney+Vector3.UP*5,Vector3(3,10,3),hero.palette[0])
				p.shape("cylinder",chimney+Vector3.UP*10,Vector3(3.6,1,3.6),STEEL,"trim")
				if p.lod==0:
					for y in range(9,int(size.y)-3,5):
						var sill:=front+Vector3(side*15,y,-1.1)
						p.shape("arch",sill+Vector3.UP*2,Vector3(5,4,0.9),hero.palette[1],"trim")
						p.box(sill,Vector3(5.2,0.45,1.8),STEEL,"trim")
		"slab": _helipad(p,roof)
	if p.lod<2:
		_entrance(p,prefix,front,accent,hero.flip)
	if hero.style in ["brutalist","loft","garden"]:
		p.tag(prefix+"penthouse","steel",false,true)
		var upper:=roof+Vector3(3 if hero.style=="brutalist" else 0,0,-3)
		for j in 3:
			var tier:=upper+Vector3.UP*(1.9+j*3.8)
			var span:=Vector3(19-j*4,3.8,13-j*3)
			p.box(tier,span,hero.palette[2])
			if p.lod<2:
				p.box(tier+Vector3.UP*0.44,Vector3(span.x+0.28,1.8,span.z+0.28),"759fb2","window")
				p.box(tier+Vector3.UP*1.67,Vector3(span.x+0.64,0.42,span.z+0.64),hero.palette[1],"trim")
	if not hero.ad.is_empty():
		p.tag(prefix+"billboard","steel")
		_board(p,front,hero.ad,size.y,hero.style=="garden")
		p.tag(prefix+"backboard","steel")
		var at:=center+Vector3(0,floorf(size.y*0.49),size.z*0.5+2.5)
		var span:=Vector3(24,13,0.4)
		p.sockets.append(Slots.socket(Slots.Kind.BILLBOARD_SLOT,Transform3D(Basis.IDENTITY,at),span))
		p.nav.reserve("billboard",AABB(at-span*0.5,span))
		p.box(at+Vector3.FORWARD*1.25,span+Vector3(1,1,2.1),STEEL,"trim")
		p.sign(at,REVERSE.get(hero.ad,"FLAT PACK"),22.4,0)
		if hero.ad==TICKER:
			var ribbon:=at+Vector3.UP*18
			p.box(ribbon+Vector3.FORWARD*1.25,Vector3(39,4,2.5),STEEL,"trim")
			p.sign(ribbon,TICKER,36.4,0)
	p.tag("","")

static func _entrance(p:RefCounted,prefix:String,front:Vector3,accent:String,flip:int)->void:
	p.tag(prefix+"portico","steel")
	for side:int in [-1,1]:
		var pier:=front+Vector3(side*5,2.28,-1.7)
		p.box(pier,Vector3(0.82,4.56,2.5),STEEL)
		p.box(pier+Vector3.FORWARD*1.3,Vector3(0.27,4.15,0.14),"ffdb96","glow")
	p.box(front+Vector3(0,4.46,-1.72),Vector3(11.6,0.41,3.26),STEEL,"trim")
	p.box(front+Vector3(0,4.22,-3.1),Vector3(10,0.12,0.21),"ffe0a2","glow")
	var blade:=front+Vector3(flip*14,13,-2.8)
	var size:=Vector3(3.4,10,0.36)
	var band:=AABB(blade-size*0.5,size)
	if not p.nav.clear(band): return
	p.nav.reserve("banner",band)
	p.sockets.append(Slots.socket(Slots.Kind.BANNER_SLOT,Transform3D(Basis(Vector3.UP,PI),blade),size))
	p.tag(prefix+"standard","steel")
	p.box(blade,size,accent,"trim")
	for side:int in [-1,1]:
		p.box(blade+Vector3(0,side*5,1.45),Vector3(3.8,0.23,3.2),STEEL,"trim")
		if p.lod==0:
			var point:=blade+Vector3(0,side*2-0.8,-0.23)
			for edge:int in [-1,1]:
				p.beam(point,point+Vector3(edge*1.35,1.6,0),0.32,"fff3cc")

static func _board(p:RefCounted,front:Vector3,title:String,height:float,garden:bool) -> void:
	var led:=title==TICKER
	var span:=Vector3(38,3,0.4) if led else Vector3(24,13,0.4)
	var anchor:=front+Vector3(0,15 if led else floorf(height*0.68),-3.65 if garden else -2.5)
	var slot:=Slots.socket(Slots.Kind.BILLBOARD_SLOT,Transform3D(Basis(Vector3.UP,PI),anchor),span)
	p.sockets.append(slot)
	p.nav.reserve("billboard",AABB(anchor-span*0.5,span))
	p.box(anchor+Vector3.BACK*1.25,span+Vector3(1,1,2.1),STEEL,"trim")
	p.sign(slot.local.origin,title,span.x-1.6,PI)
	if led:
		var high:=front+Vector3(0,height*0.76,-2.6)
		var board:=Vector3(26,11,0.4)
		p.sockets.append(Slots.socket(Slots.Kind.BILLBOARD_SLOT,Transform3D(Basis(Vector3.UP,PI),high),board))
		p.nav.reserve("billboard",AABB(high-board*0.5,board))
		p.box(high+Vector3.BACK*1.25,board+Vector3(1,1,2.1),STEEL,"trim")
		p.box(high+Vector3.UP*5.7,Vector3(26,0.24,0.54),"ff4a26","glow")
		p.sign(high,TICKER,23,PI)
	if p.lod==0:
		for side:int in [-1,1]:
			p.box(anchor+Vector3(0,side*(span.y*0.5+0.27),0),Vector3(span.x,0.2,0.45),"ff3026" if led else "ffebaf","glow")

static func _needle(p:RefCounted,base:Vector3,color:String) -> void:
	p.shape("cone",base+Vector3.UP*6,Vector3(3,12,3),color)
	p.box(base+Vector3.UP*12,Vector3.ONE,"ff4235","glow")

static func _clock(p:RefCounted,base:Vector3,palette:Array) -> void:
	p.box(base+Vector3.UP*7,Vector3(10,14,10),palette[0])
	p.shape("dome",base+Vector3.UP*17,Vector3(11,6,11),palette[2])
	if p.lod==2: return
	for yaw:float in [PI,-PI/2]:
		var basis:=Basis(Vector3.UP,yaw)
		var dial:=base+Vector3.UP*8+basis.z*5.2
		p.box(dial,Vector3(8,8,0.55),STEEL,"trim",yaw)
		for i in 12:
			var a:=i*TAU/12
			p.box(dial+basis*Vector3(3.2*cos(a),3.2*sin(a),0.35),Vector3(0.55,0.55,0.25),BRASS,"glow")
		var pin:=dial+basis.z*0.5
		p.beam(pin,pin+basis*Vector3(2.4,1.4,0),0.34,"ffefd8")
		p.beam(pin,pin+basis*Vector3(-1.6,1,0),0.45,"ffefd8")

static func _gardens(p:RefCounted,prefix:String,front:Vector3,size:Vector3) -> void:
	for y in range(35,int(size.y)+1,15):
		p.tag(prefix+"terrace"+str(y),"concrete",false,true)
		var deck:=front+Vector3(6 if y%2 else -6,y,-1.15)
		p.box(deck,Vector3(27,1,3.6),"fff2ce")
		p.box(deck+Vector3.UP,Vector3(26,1.2,2),"428e39","trim")
		if p.lod<2:
			for i in 5:
				var tree:=deck+Vector3(i*5-10,1,0)
				p.shape("cylinder",tree+Vector3.UP,Vector3(0.6,2,0.6),"60362a","trim")
				p.shape("dome",tree+Vector3.UP*3,Vector3(3,3,3),"88d333" if i%2 else "228851","trim")

static func _helipad(p:RefCounted,roof:Vector3) -> void:
	var pad:=roof+Vector3(-6,1,0)
	p.shape("cylinder",pad,Vector3(18,2,18),BRASS)
	if p.lod==2: return
	p.shape("cylinder",pad+Vector3.UP,Vector3(16,0.25,16),STEEL,"trim")
	p.box(pad+Vector3.UP*1.2,Vector3(5,0.12,1),"fffde2","trim")
	for side:int in [-1,1]:
		p.box(pad+Vector3(side*3,1.2,0),Vector3(1.2,0.12,10),"fffde2","trim")
		var dish:=roof+Vector3(12,3,side*4)
		p.shape("cylinder",dish-Vector3.UP,Vector3(1,4,1),STEEL)
		p.shape("cone",dish,Vector3(6,1.4,6),"d3e2ea","trim")
		p.beam(dish,dish+Vector3(0,2,-1),0.3,STEEL)
