extends RefCounted

const ACCENTS := ["cf472b","135c58","e19422","29394d","852e32","287981","3f552e","cc662b"]
const CREAM := "eeddbc"
const IRON := "2b3741"
const GOLD := "eca72e"
const SIDES := [-1,1]
const AD := ["PANTS?","STAY IN LINE","STUD FM","ONE CAR","MEGA COFFEE"]
const CORP := ["SABLE","WAVE","COPPER","PILOT","ARGO","CEDAR","SOUTH","CIRRUS","KITE","NORTH","RED","JET","LION","COBALT","ALPHA","IRON","DEEP","NIGHT","NOVA","BLUE"]
const TRADE := ["MOTORS","FREIGHT","TURBINE","LIFT","LOGISTICS","SIGNAL","LABS","PRESS","PORT","WORKS","SYSTEMS","RAIL","POWER","STEEL","MARINE","FOUNDRY","ROBOTICS","ROCKETS","IMPORTS","TOOLS"]

static func crown(p:RefCounted,a:Vector3,w:int,d:int,id:int,c:String,front:Vector3,s:int) -> void:
	var kind := id%8
	var hue: String=ACCENTS[kind]
	var yaw:=0.0 if s==1 else PI
	var steps:int=[1,3,5,2,1,4,2,3][kind]
	var width:=w*0.9
	var rise:=3+kind%3
	for j in steps:
		var b:=a+Vector3((kind%3-1)*j*1.6,(j+0.5)*rise,0)
		var span:=Vector3(width-j*5,rise,d-3-j*4)
		p.box(b,span,c if j%2==0 else IRON,"trim")
		if p.lod!=2:
			p.box(b+Vector3.UP*(rise*0.5-0.42),Vector3(span.x+0.3,0.65,span.z+0.3),hue,"trim")
			p.box(b+Vector3(0,0,s*(span.z*0.5+0.12)),Vector3(span.x-1,1.3,0.19),IRON,"window")
	var roof:=a+Vector3((kind%3-1)*(steps-1)*1.6,steps*rise,0)
	if kind in [0,4]:
		p.box(roof+Vector3.UP*0.4,Vector3(23,0.8,23),IRON,"trim",PI/4)
		if p.lod<2:
			for side:int in SIDES:
				p.box(roof+Vector3(side*3,0.87,0),Vector3(1.3,0.12,10),CREAM,"trim")
			p.box(roof+Vector3.UP*0.87,Vector3(4.7,0.12,1.3),CREAM,"trim")
	elif kind in [3,6]:
		for side:int in SIDES:
			p.box(roof+Vector3(side*10,1,0),Vector3(5,2,13),"2a6043","trim")
			for j in 3:
				p.box(roof+Vector3(side*10,3,j*4-4),Vector3(3,4,3),"528142","trim")
	else:
		for j in (2 if kind in [1,5] else 1):
			var mast:=roof+Vector3((-1+2*j)*5 if kind in [1,5] else 0,0,0)
			p.box(mast+Vector3.UP*4,Vector3(2.5,8,2.5),IRON,"trim")
			p.box(mast+Vector3.UP*12,Vector3(0.65,10,0.65),CREAM,"trim")
			p.box(mast+Vector3.UP*17,Vector3.ONE,"ff423a","glow")
	for side:int in SIDES:
		p.box(front+Vector3(side*(w*0.5-1.6),a.y*0.5,s*0.5),Vector3(1.45,a.y+2,1.32),hue,"trim")
	if id%3!=1 or a.y>220:
		var ad:=front+Vector3(0,26+(id%3)*6,s*1.1)
		p.box(ad,Vector3(25,14,1.6),IRON,"trim")
		p.sign(ad+Vector3.BACK*s*0.8,"BRIXCORP" if a.y>220 else AD[id%AD.size()],24,yaw)
		if p.lod==0:
			p.box(ad+Vector3(0,7.3,s*1.1),Vector3(25,0.6,3),IRON,"trim")
			for j in 5:
				p.box(ad+Vector3(j*5-10,6.93,s*2.15),Vector3(2,0.22,0.63),"ffedba","glow")
	if id%4==0 or a.y>220:
		var ribbon:=front+Vector3(0,15,s*1.12)
		p.box(ribbon,Vector3(39,4,1.7),IRON,"trim")
		p.sign(ribbon+Vector3.BACK*s*0.85,"DAILY NEWS    +    NIGHT LINE OPEN    +    FARES 2 STUDS",38,yaw)

static func rowhouse(p:RefCounted,a:Vector3,w:int,d:int,id:int,f:int,front:Vector3,s:int) -> void:
	var old:bool=p.district==2
	var style:=id%(6 if old else 8)
	var accent:String=ACCENTS[style]
	var roof:=a+Vector3.UP*(5*f+0.5)
	var tile:String=["603a37","374659","923c2a","494a47","345d58","693932"][id%6]
	var ridge:=old or style in [0,2,5]
	if ridge:
		for k in 5:
			p.box(roof+Vector3.UP*(k+0.5),Vector3(w+0.6,1,d+1-k*6),tile,"trim")
		if p.lod==0:
			for edge:int in SIDES:
				var dormer:=roof+Vector3(edge*5,1.5,s*(d*0.5-1))
				p.box(dormer,Vector3(4,3,4),CREAM,"trim")
				p.box(dormer+Vector3.BACK*s*2.1,Vector3(2.6,2,0.25),IRON,"window")
				p.box(dormer+Vector3.UP*1.75,Vector3(4.5,0.5,4.7),tile,"trim")
	else:
		for edge:int in SIDES:
			p.box(roof+Vector3(edge*(w*0.5-0.35),0.9,0),Vector3(0.7,1.8,d),accent,"trim")
	p.box(roof+Vector3(8,3,-s*4),Vector3(2,6,2),"944334","trim")
	p.box(roof+Vector3(8,6,-s*4),Vector3(2.5,0.56,2.5),CREAM,"trim")
	if p.lod>0: return
	for j in range(1,f):
		var y:=j*5.0
		for x:int in [-7,-2,3,8]:
			if old and x>0: continue
			var sill:=front+Vector3(x,y+0.35,s*0.52)
			p.box(sill,Vector3(4,0.5,1.54),CREAM,"trim")
			for edge:int in SIDES:
				p.box(sill+Vector3(edge*1.7,1.95,0),Vector3(0.52,3.3,0.42),accent,"trim")
			if (j+x+id)%3==0:
				p.box(sill+Vector3(0,0.48,s*0.38),Vector3(3,0.48,0.74),"3f692e","trim")
				for k in 3:
					p.box(sill+Vector3(k-1,0.86,s*0.46),Vector3(0.6,0.43,0.6),GOLD if k==1 else "cf3448","trim")
		if style%3!=0:
			var deck:=front+Vector3(-4.5,y,s*1.6)
			p.box(deck,Vector3(9,0.36,3.3),CREAM,"trim")
			p.box(deck+Vector3(0,1.45,s*1.5),Vector3(9,0.23,0.25),IRON,"trim")
			for k in 9:
				p.box(deck+Vector3(k-4,0.74,s*1.5),Vector3(0.15,1.5,0.16),IRON,"trim")
	for j in range(1,w-1,2):
		p.box(front+Vector3(j-w*0.5,f*5-0.28,s*0.55),Vector3(0.85,0.75,0.92),CREAM,"trim")
	var door:=front+Vector3(-4 if old else 0,1.99,0)
	p.box(door,Vector3(3,4,0.7),accent,"trim")
	p.box(door+Vector3(0,0.35,s*0.38),Vector3(2.2,2.4,0.12),IRON,"window")
	p.box(door+Vector3(1,0,s*0.56),Vector3(0.22,0.66,0.34),GOLD,"trim")
	if old:
		for k in 6:
			p.box(door+Vector3(-6+k,-1.23,s*3),Vector3(0.32,1.5,0.36),CREAM,"trim")
		p.box(door+Vector3(-3.5,-1.13,s*3),Vector3(6,0.27,0.42),CREAM,"trim")
		p.box(door+Vector3(-1,-0.23,s*3),Vector3(1.2,0.7,0.65),"be4128","trim")
		var bin:=a+Vector3(6,0.94,-s*(d*0.5+1.6))
		p.box(bin,Vector3(4,1.88,2),"265946","trim")
		p.box(bin+Vector3.UP,Vector3(4.2,0.26,2.3),IRON,"trim")
		if style==1:
			for x:int in [-6,6]:
				p.box(roof+Vector3(x,3,-10),Vector3(0.24,6,0.22),IRON,"trim")
			p.box(roof+Vector3(0,5.6,-10),Vector3(12,0.1,0.1),IRON,"trim")
			for j in 4:
				p.box(roof+Vector3(j*3-4.5,4.2,-10),Vector3(2.1,2.8,0.2),ACCENTS[j],"trim")

static func factory(p:RefCounted,a:Vector3,w:int,d:int,id:int,front:Vector3,s:int) -> void:
	var kind:=id%6
	var roof:=a+Vector3.UP*10.5
	var yaw:=0.0 if s==1 else PI
	if kind%2==0:
		for j in 5:
			var peak:=roof+Vector3(j*8-16,0,0)
			p.box(peak+Vector3.UP*1.35,Vector3(1.1,2.7,d-1),IRON,"window")
			if p.lod==0:
				for k in 4:
					p.box(peak+Vector3(1+k*1.6,2.4-0.6*k,0),Vector3(1.65,0.6,d-1),"546374","trim")
	else:
		for x in range(-16,17,8):
			p.box(roof+Vector3(x,1,1),Vector3(6,2,d-3),"516478","trim")
	if kind in [2,3,5]:
		for x:int in [-12,11]:
			var tank:=roof+Vector3(x,0,0)
			for k in 4:
				p.box(tank+Vector3.UP*6,Vector3(6,12,3),"a5947a","trim",k*PI/4)
			for k in 2:
				p.box(tank+Vector3.UP*(6+k*4),Vector3(6.6,0.8,6.6),ACCENTS[id%8],"trim")
	if p.lod>0:return
	var serial:int=(p.index.x*14+p.index.y)*4+int(a.x>60)+2*int(s==1)
	var board:=front+Vector3(0,8,s*0.64)
	p.box(board,Vector3(19,3.1,1.28),IRON,"trim")
	p.sign(board+Vector3.BACK*s*0.64,CORP[serial%20]+" "+TRADE[floori(serial/20.0)%20],18,yaw)
	for x in range(-15,16,10):
		p.box(front+Vector3(x,3,s*0.4),Vector3(8,6,1),IRON,"trim")
		for k in 6:
			p.box(front+Vector3(x,k+0.5,s),Vector3(7,0.93,0.2),"768392","trim")
	for k in 3:
		p.box(a+Vector3(-12+k,5,-s*(d*0.5+0.52)),Vector3(0.78,10.0,0.78),GOLD if k==2 else IRON,"trim")
	for k in (kind%3)+1:
		var crate:=a+Vector3(4,k*2.4+1.2,-s*(d*0.5+1.84))
		p.box(crate,Vector3(10,2.4,3.5),ACCENTS[(k+id)%8],"solid")
		for rib in range(-4,5):
			p.box(crate+Vector3(rib,0,-s*1.78),Vector3(0.18,2.3,0.24),IRON,"trim")
