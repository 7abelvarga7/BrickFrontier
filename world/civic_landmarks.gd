extends RefCounted

const Kit:=preload("res://foundry/building_kit.gd")
const Trees:=preload("res://foundry/organic_foundry.gd")
const IVORY:="ffedc8"
const BRASS:="db9b34"
const PATINA:="2d786b"
const INK:="20394a"
const RED:="c83035"
const GREEN:="088557"
const WHITE:="e7f2eb"
const SIDES:=[-1,1]

static func build(p:RefCounted)->void:
	var civic:bool=p.index==p.Plan.MAIN_SQUARE
	if civic: _hall(p)
	else: _headquarters(p)
	if p.lod==2:return
	# Both forecourts share a walk from the monorail to the east-west arcade.
	for side:int in SIDES:
		for j in 3:
			var tree:=Vector3(60+side*40,0.04,26+j*13)
			p.nav.reserve("tree",AABB(tree-Vector3(4,0,4),Vector3(8,10,8)))
			p.box(tree+Vector3.UP*0.32,Vector3(5,0.64,5),IVORY)
			p.box(tree+Vector3.UP*0.7,Vector3(4.5,0.14,4.5),"578440","trim")
			Trees.build(p,"cherry" if civic and j==1 else "oak",tree+Vector3.UP*0.77,8.0,173+j*13+side)
		if p.lod==0:
			for z:int in [32,45,68,82,96]:
				var lamp:=Vector3(60+side*41,0.04,z)
				p.box(lamp+Vector3.UP*2.35,Vector3(0.35,4.7,0.35),INK)
				p.box(lamp+Vector3.UP*0.68,Vector3(0.85,1.36,0.85),PATINA)
				p.box(lamp+Vector3.UP*5.25,Vector3(1,1.1,1),"ffda85","glow")
				p.shape("dome",lamp+Vector3.UP*6.15,Vector3(1.6,0.7,1.6),INK,"trim")
				p.lights.append(lamp+Vector3.UP*5.25)
	if civic: _square(p)

# Reuse structural bays, facade HLOD, sign mounts and breakable glazing.
static func _shell(p:RefCounted,id:String,c:Vector3,s:Vector3,colors:Array,roof:String)->String:
	var h:={"id":id,"palette":colors,"center":c,"size":s,"roof":roof,
		"storefront":false,"custom_crown":true,"mullions":2}
	p.meta.heroes.append(h)
	p.nav.reserve("building",AABB(c-Vector3(s.x,0,s.z)*0.5,s))
	Kit.build(p,h,c,s)
	return id+":"+str(c)+"/"

static func _hall(p:RefCounted)->void:
	var c:=Vector3(60,0.04,88)
	var id:=_shell(p,"town_hall",c,Vector3(68,20,28),["b76742",IVORY,PATINA],"mansard")
	p.tag(id+"clock","stone",false,true)
	var tower:=c+Vector3(0,20,-5)
	p.box(tower+Vector3.UP*9,Vector3(14,18,14),"c88b5d")
	for h:int in [6,17]:
		p.box(tower+Vector3.UP*h,Vector3(15,1,15),IVORY,"trim")
	p.shape("dome",tower+Vector3.UP*22,Vector3(16,8,16),PATINA,"trim")
	p.shape("cylinder",tower+Vector3.UP*27,Vector3(3.2,2.4,3.2),IVORY,"trim")
	p.shape("cone",tower+Vector3.UP*31,Vector3(4,6,4),BRASS,"trim")
	if p.lod==2:
		p.tag("")
		return
	for face in 4:
		var rot:=Basis(Vector3.UP,face*PI/2)
		var a:=tower+rot*Vector3(0,11.5,7)
		var disc:=rot*Basis(Vector3.RIGHT,PI/2)
		p.slope(Transform3D(disc*Basis.from_scale(Vector3(9,0.4,9)),a),BRASS,"trim","cylinder")
		p.slope(Transform3D(disc*Basis.from_scale(Vector3(8,0.28,8)),a+rot.z*0.26),IVORY,"glow","cylinder")
		var hub:=a+rot.z*0.48
		for i in 12:
			var spoke:=rot*Basis(Vector3.BACK,i*PI/6)
			p.beam(hub+spoke.y*3.1,hub+spoke.y*3.67,0.21,INK)
			if i in [2,10]: p.beam(hub,hub+spoke.y*(2 if i==2 else 3),0.34,INK)
	# Broad stairs and fluted portico face the fountain.
	var door:=c+Vector3.FORWARD*14
	p.tag(id+"porch","stone",true,true)
	for j in 5:
		p.box(door+Vector3(0,0.15+j*0.3,-4.8+j*0.4),Vector3(32-j*0.7,0.3,9.6-j*0.8),IVORY)
	for side:int in SIDES:
		for j in 3:
			var foot:=door+Vector3(side*(4+j*4.4),1.5,-5.7)
			p.shape("cylinder",foot+Vector3.UP*6.25,Vector3(1.55,12.5,1.55),IVORY)
			for y:float in [0.35,12.15]:
				p.box(foot+Vector3.UP*y,Vector3(2.4,0.7,2.4),"e7c68b","trim")
		for x:int in [18,25,32]:
			var pier:=door+Vector3(side*x,8,-0.77)
			p.box(pier,Vector3(1.2,16,1.36),IVORY)
			if x<32:
				p.shape("arch",pier+Vector3(side*3.5,4,0),Vector3(7,3.7,1.12),IVORY,"trim")
		p.box(door+Vector3(side*1.35,4,-0.76),Vector3(2.68,5,0.66),PATINA)
		p.box(door+Vector3(side*1.35,4.8,-1.12),Vector3(2.2,2.7,0.12),INK,"glass")
		p.box(door+Vector3(side*0.32,3.3,-1.23),Vector3(0.18,1,0.24),BRASS,"trim")
	p.box(door+Vector3(0,15.4,-3.6),Vector3(31,2.8,7.2),IVORY)
	Kit.proud_sign_frame(p,door+Vector3(0,9.8,-7.2),"TOWN HALL",16,BRASS)
	for j in 7:
		p.box(door+Vector3(0,17.2+j*0.8,-3.7),Vector3(32-4.5*j,0.8,7.6),PATINA,"trim")
	p.tag("")

static func _square(p:RefCounted)->void:
	var a:=Vector3(60,0.04,40)
	p.nav.reserve("fountain",AABB(a-Vector3(10,0,10),Vector3(20,8,20)))
	# Sunburst inlaid limestone and a two-tier fountain with eight arcing jets.
	p.box(a+Vector3.UP*0.012,Vector3(72,0.024,40),"c4a07a","trim")
	for i in 24:
		var yaw:=i*TAU/24
		var axis:=Basis(Vector3.UP,yaw).z
		p.box(a+axis*14+Vector3.UP*0.036,Vector3(2.3,0.022,8),IVORY if i%2 else PATINA,"trim",yaw)
		p.box(a+axis*9.5+Vector3.UP*0.55,Vector3(2.5,1.1,0.8),IVORY,"solid",yaw)
	p.shape("cylinder",a+Vector3.UP*0.37,Vector3(19,0.74,19),"32acce","trim")
	p.shape("cylinder",a+Vector3.UP*2.4,Vector3(2,4.8,2),PATINA)
	for j in 2:
		var span:=8-j*4
		var base:=a+Vector3.UP*(2.5+j*2)
		p.shape("cylinder",base,Vector3(span,0.55,span),BRASS,"trim")
		p.shape("cylinder",base+Vector3.UP*0.33,Vector3(span-0.42,0.18,span-0.42),"71d9ea","trim")
	p.shape("dome",a+Vector3.UP*5.96,Vector3(2.6,2.1,2.6),"a5ebff","glass")
	if p.lod!=0:return
	for i in 8:
		var axis:=Basis(Vector3.UP,i*TAU/8).z
		var prev:=a+axis*1.6+Vector3.UP*4.93
		for j in range(1,9):
			var t:=j/8.0
			var point:=a+axis*(1.6+t*6.6)+Vector3.UP*(4.93+5*t-9.2*t*t)
			p.beam(prev,point,0.24,"98e0ef")
			prev=point
		p.shape("dome",prev+Vector3.UP*0.29,Vector3(1.5,0.6,1.5),"c6f7fc","trim")
	for side:int in SIDES:
		_founder(p,a+Vector3.RIGHT*27*side,side)

static func _founder(p:RefCounted,a:Vector3,side:int)->void:
	# Two bronze builders hoist matching ends of a ceremonial brick.
	for j in 3:
		p.box(a+Vector3.UP*(0.6+j*1.2),Vector3(6-j,1.2,6-j),INK if j!=1 else IVORY)
	for k:int in SIDES:
		p.box(a+Vector3(k*0.66,4.7,0),Vector3(1.24,2.2,1.45),PATINA)
		var hand:=a+Vector3(k*2.05,7.8-k*side*1.9,0)
		p.beam(a+Vector3(k*1.2,7.5,0),hand,0.88,PATINA)
		p.shape("cylinder",hand,Vector3(1.1,1,1.1),BRASS,"trim")
	p.box(a+Vector3.UP*6.95,Vector3(2.65,2.3,1.72),PATINA)
	p.shape("cylinder",a+Vector3.UP*9.1,Vector3(2.22,2,2.22),BRASS,"trim")
	p.shape("dome",a+Vector3.UP*10.54,Vector3(2.9,1,2.9),PATINA,"trim")
	p.box(a+Vector3(-side*2.45,10.72,0),Vector3(2,1.06,2),BRASS,"studded")

static func _headquarters(p:RefCounted)->void:
	var c:=Vector3(60,0.04,86)
	var id:=_shell(p,"octan_headquarters",c,Vector3(54,130,32),["285871",WHITE,INK],"flat")
	p.tag(id+"crown","steel",false,true)
	var crown:=c+Vector3.UP*130.4
	for j in 3:
		p.box(crown+Vector3.UP*(2+j*4),Vector3(50-j*8,4,30-j*5),[WHITE,RED,GREEN][j])
	p.box(crown+Vector3.UP*15,Vector3(22,6,16),INK)
	for side:int in SIDES:
		var mast:=crown+Vector3(side*7,18,0)
		p.shape("cylinder",mast+Vector3.UP*7,Vector3(0.9,14,0.9),WHITE)
		p.box(mast+Vector3.UP*14,Vector3.ONE,RED,"glow")
	for side:int in SIDES:
		var color:=RED if side<0 else GREEN
		# Suspended red and green pylons frame the crown on both long faces.
		p.tag(id+"spine_%d"%side,"steel",false,true)
		p.box(c+Vector3(26*side,68,0),Vector3(6,136,18),WHITE)
		p.box(c+Vector3(29*side,70,0),Vector3(1,132,10),color,"trim")
		for face:int in SIDES:
			p.box(c+Vector3(24*side,67,16*face),Vector3(4,134,3),WHITE)
			p.box(c+Vector3(24*side,72,17.6*face),Vector3(2,118,0.4),color,"trim")
	p.tag(id+"brand","steel")
	for face:int in SIDES:
		var sign_at:=c+Vector3(0,120,17*face)
		p.box(sign_at,Vector3(44,14,2),INK,"trim")
		for side:int in SIDES:
			p.box(sign_at+Vector3.UP*side*6.5,Vector3(44,0.84,2.1),RED if side<0 else GREEN,"glow")
		_wordmark(p,sign_at,face)
	if p.lod<2:
		p.tag(id+"portal","steel",true,true)
		var lobby:=c+Vector3.FORWARD*16
		for i in range(-4,5):
			var pane:=lobby+Vector3(i*4,4.7,-0.65)
			p.box(pane,Vector3(3.9,9.4,0.56),"408093","glass")
			p.box(pane+Vector3(1.95,0,-0.4),Vector3(0.21,9.4,0.57),INK)
		for side:int in SIDES:
			p.box(lobby+Vector3(side*2,2,-1.2),Vector3(3.9,4,0.3),INK)
			p.box(lobby+Vector3(side*2,2,-1.39),Vector3(3.54,3.54,0.16),"e6ae51","glow")
			p.box(lobby+Vector3(side*15,3.5,-4),Vector3(1.8,7,1.8),WHITE)
		p.box(lobby+Vector3(0,7,-3.3),Vector3(38,1.2,6.6),WHITE)
		Kit.proud_sign_frame(p,lobby+Vector3(0,1.4,-6.6),"OCTAN HEADQUARTERS",19,GREEN)
		for floor_index in range(1,8):
			p.tag(id+"visor_%d"%floor_index,"steel")
			p.box(c+Vector3.UP*floor_index*15,Vector3(55,1.2,34),WHITE,"trim")
	p.tag("")
	# Two lower research wings and a glazed bridge leave the street axis open.
	for side:int in SIDES:
		var wing:=Vector3(60+20*side,0.04,36)
		var accent:=RED if side<0 else GREEN
		var wing_id:=_shell(p,"octan_west" if side<0 else "octan_east",wing,Vector3(24,40 if side<0 else 55,26),["39677a",WHITE,accent],"flat")
		p.tag(wing_id+"ribs","steel")
		for i in 3:
			p.box(wing+Vector3.UP*(4+i*15),Vector3(25,1.4,27),accent,"trim")
		if p.lod==0: Kit.proud_sign_frame(p,wing+Vector3.FORWARD*13,"RESEARCH" if side<0 else "DESIGN",10,accent)
		p.tag("")
	p.tag("octan_bridge/girder","steel",true,true)
	Kit.skybridge(p,Vector3(60,28,36),Vector3(16,6,7),WHITE)
	if p.lod<2:
		for i in range(-3,4):
			p.box(Vector3(60+i*2,28,36),Vector3(0.24,6,7.3),INK,"trim")
	p.tag("")

# Instanced lettering stays readable beyond the local Label3D range.
static func _wordmark(p:RefCounted,at:Vector3,face:int)->void:
	const Alphabet:=preload("res://src/world/signage/boards.gd")
	for i in 5:
		var rows:Array=Alphabet.ABC["OCTAN"[i]]
		for y in 7:
			var start:=-1
			for x in 6:
				if x<5 and int(rows[y])&(16>>x):
					if start<0:start=x
				elif start>=0:
					var offset:=Vector3(((i-2)*6+(start+x-1)*0.5-2)*1.32*face,(3-y)*1.32,1.17*face)
					p.box(at+offset,Vector3((x-start)*1.32,1.32,0.35),WHITE,"glow")
					start=-1
