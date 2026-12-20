extends RefCounted

const STONE := ["bfa988","973f32","e8dabe","7a9487","8b998c","8497a7","9a725a","cab798"]
const STEEL := "364652"
const IVORY := "f3e7d0"
const GLASS := "97c6d3"
const GOLD := "eda834"
const GREEN := "325c46"
const SHOPS := ["MEGA COFFEE","PANTS?","CLUB 09","DAILY BREAD","PLATE BANK","SPIN CYCLE","CITY POST","BLOCK BOOKS"]
const SIDES := [-1,1]

static func build(p: RefCounted) -> void:
	var seed_id: int = p.index.x*31+p.index.y*53
	if p.district==5:
		_park(p)
		return
	for row in 2:
		var highway: bool = p.index.y==6
		var z := (25 if row==0 else 95) if highway else 32+56*row
		var n := 2 if p.district in [0,3,4,6,7] else 4
		for i in n:
			var id := seed_id+row*13+i*3
			var x := 12.0+(i+0.5)*96.0/n
			var at := Vector3(x,0,z)
			var width := (45 if n==2 else 23)-id%3
			var depth := 22 if highway else 35-id%4
			if p.district==4 and i==0 and row==0 and seed_id%3==0:
				_site(p,at)
				continue
			if p.district==3:
				width = 29
				depth = 21
			var floors := 3+id%3
			var tint: String = STONE[id%8]
			match p.district:
				0:
					floors = 11+id%22
					tint = ["577b8b","49667c","94a9b5","668083"][id%4]
					if p.index==Vector2i(7,7) and row==1 and i==1:
						floors = 49
				3:
					tint = IVORY
					floors = 2+id%2
				4,7,6:
					floors = 2
					tint = ["909da3","ab644e","758692"][id%3]
			_house(p,at,width,depth,floors,tint,id,1 if row else -1)
	if p.lod==0:
		for i in 6:
			var curb := Vector3(14+i*17,0,10)
			_tree(p,curb,i)
			_bench(p,curb+Vector3.RIGHT*5)
			p.box(curb+Vector3(10,0.65,0),Vector3(1,1.3,1),GREEN,"trim")
			p.box(curb+Vector3(10,1.35,0),Vector3(1.2,0.2,1.2),STEEL,"trim")
			p.box(curb+Vector3(13,0.6,0),Vector3(0.6,1.2,0.6),"ad3629","trim")
			p.box(curb+Vector3(13,0.85,0),Vector3(1.2,0.4,0.4),"af4532","trim")
		if p.district==2:
			p.box(Vector3(53,2,110),Vector3(10,4,0.2),GLASS,"glass")
			p.box(Vector3(53,4,110),Vector3(11,0.5,4),STEEL,"trim")
			_bench(p,Vector3(53,0,111))
			p.sign(Vector3(53,3.8,112.1),"BUS  /  08",6,0)

static func _house(p: RefCounted,a: Vector3,w: int,d: int,f: int,c: String,id: int,s: int) -> void:
	var h := 5.0*f
	var t: bool = p.district==0
	var industrial: bool = p.district in [4,7,6]
	var front := a+Vector3.BACK*(s*d*0.5)
	var yaw := 0.0 if s==1 else PI
	if p.lod==2:
		p.box(a+Vector3.UP*h*0.5,Vector3(w,h,d),c,"facade" if not industrial else "trim")
	else:
		# Interior starts five studs behind the street line.
		p.box(a+Vector3(0,h*0.5,-s*2.5),Vector3(w,h,d-5),c,"solid")
		p.box(front+Vector3(0,h*0.5,-s*2.5),Vector3(w-1,h,0.18),STEEL,"trim")
		for side: int in SIDES:
			p.box(front+Vector3(side*(w-1)*0.5,h*0.5,-s*2.5),Vector3(1,h,5),c,"solid")
		p.box(front+Vector3(0,h*0.5,-s*0.46),Vector3(w-2,h,0.14),GLASS,"glass")
		if p.lod==0:
			# Narrow threshold collider keeps pedestrians out of display windows.
			p.box(front+Vector3(0,0.62,-s*0.6),Vector3(w-2,1.24,1),STEEL,"solid")
			for level in f:
				var y := 5.0*level
				p.box(front+Vector3(0,y+4.6,-s*2.5),Vector3(w,0.8,5.25),c if not t else IVORY,"trim")
				if (level+id)%4!=1:
					p.box(front+Vector3(0,y+3.85,-s*3),Vector3(w-4,0.32,0.5),"ffce89","glow")
				for edge: int in SIDES:
					var wall := a+Vector3(edge*(w*0.5+0.05),y+2.6,-s*2)
					p.box(wall,Vector3(0.12,3,d-8),"3b5466","trim")
				p.box(a+Vector3(0,y+2.6,-s*(d*0.5+0.06)),Vector3(w-4,2.7,0.15),"3b5466","trim")
			for col in range(2,w-1,4):
				var u := col-w*0.5
				p.box(front+Vector3(u,h*0.5,0),Vector3(0.51,h,0.65),IVORY if not t else STEEL,"trim")
				p.box(a+Vector3(u,h*0.5,-s*(d*0.5+0.16)),Vector3(0.51,h,0.28),c,"trim")
				p.box(front+Vector3(u,1.5,-s*2.6),Vector3(2.4,3,1.8),STONE[(id+col)%8],"trim")
			for edge: int in SIDES:
				for k in range(5,d-4,4):
					p.box(a+Vector3(edge*(w*0.5+0.15),h*0.5,k-d*0.5),Vector3(0.25,h,0.57),c,"trim")
		else:
			for level in range(0,f,2 if t else 1):
				p.box(front+Vector3(0,level*5+4.4,0),Vector3(w,1,1),c,"trim")
		p.box(a+Vector3.UP*(h+0.25),Vector3(w+1,0.5,d+1),IVORY,"trim")
		for k in 3:
			var vent := a+Vector3(k*4-4,h+1.5,1)
			p.box(vent,Vector3(3.6,2,4),STEEL,"trim")
			if p.lod==0:
				for blade in 4:
					p.box(vent+Vector3(0,1.1,blade-1.5),Vector3(3,0.2,0.5),"899399","trim")
	if t:
		p.box(a+Vector3.UP*(h+4),Vector3(w-6,8,d-6),STEEL,"trim")
		p.box(a+Vector3.UP*(h+10),Vector3(w-14,4,d-14),c,"trim")
		p.box(a+Vector3.UP*(h+19),Vector3(0.8,15,0.8),IVORY,"trim")
		if p.lod<2:
			p.box(a+Vector3.UP*(h+27),Vector3.ONE,"ff423a","glow")
			p.box(front+Vector3(0,16,s),Vector3(w,4,1),"171e27","trim")
			p.box(front+Vector3(0,28,s),Vector3(27,15,1),["b04737","e7ac32","367a75"][id%3],"trim")
			if p.lod==0:
				p.sign(front+Vector3(0,16,s*1.6),"DAILY NEWS    +    NIGHT LINE OPEN    +    FARES 2 STUDS",w-1,yaw)
				p.sign(front+Vector3(0,28,s*1.6),"BRIXCORP" if f==49 else ["PANTS?","STAY IN LINE","STUD FM"][id%3],24,yaw)
				for edge: int in SIDES:
					p.box(front+Vector3(edge*17,27,s),Vector3(3,16,0.55),GOLD,"trim")
	if p.lod>0:
		return
	p.lights.append(front+Vector3(0,4,s*1.7))
	if p.district==3:
		for edge: int in SIDES:
			for x: int in [3,9]:
				p.box(front+Vector3(edge*x,4,s*2),Vector3(1.5,8,1.5),IVORY,"solid")
			p.box(front+Vector3(edge*16,1,0),Vector3(2,2,d),GREEN,"trim")
		p.box(front+Vector3(0,8,s*2),Vector3(23,1,5),IVORY,"trim")
		for k in 5:
			p.box(a+Vector3.UP*(h+1+k),Vector3(w+1-k*4,1,d+1-k*3),"597a72","trim")
		var basin := a+Vector3(0,0.4,s*19)
		p.box(basin,Vector3(8,0.8,6),IVORY,"trim")
		p.box(basin+Vector3.UP*0.45,Vector3(7,0.2,5),"4eb3c5","glass")
		p.box(basin+Vector3.UP*1.5,Vector3(1,3,1),IVORY,"trim")
		p.box(basin+Vector3.UP*3,Vector3(4,0.5,3),IVORY,"trim")
	elif industrial:
		for x in range(-15,16,10):
			p.box(front+Vector3(x,3,s*0.4),Vector3(8,6,1),STEEL,"trim")
			for k in 6:
				p.box(front+Vector3(x,k+0.5,s),Vector3(7,0.93,0.2),"768392","trim")
		for x: int in [-7,7]:
			for k in 4:
				p.box(a+Vector3(x,h+5,0),Vector3(6,10,3),"abb3b4","trim",k*PI/4)
		p.sign(front+Vector3(0,8,s),"CAPE FREIGHT" if p.district==7 else "DEPOT %02d"%(id%100),20,yaw)
	elif p.district==2:
		for k in f:
			p.box(front+Vector3(5,k*5+1,s*1.8),Vector3(7,0.35,3.8),STEEL,"trim")
			for edge: int in SIDES:
				p.box(front+Vector3(5+edge,k*5+2.5,s*3.8),Vector3(0.2,5,0.2),STEEL,"trim")
			for rung in 6:
				p.box(front+Vector3(5,k*5+rung*0.8,s*3.8),Vector3(2,0.15,0.2),STEEL,"trim")
		for k in 4:
			p.box(a+Vector3(-5,h+3,-2),Vector3(5,6,2.2),"78533e","trim",k*PI/4)
		for k in 3:
			p.box(front+Vector3(-4,k*0.2+0.1,s*(3-k)),Vector3(5,0.2,1),IVORY,"solid")
		if id%3==0:
			p.sign(front+Vector3(-4,4,s),"SPIN CYCLE",8,yaw)
	else:
		for k in 15:
			p.box(front+Vector3(k-7,4.4,s*1.4),Vector3(0.99,0.44,3.1),IVORY if k%2 else GREEN,"trim")
		p.box(front+Vector3(0,6,s),Vector3(15,2.5,0.7),GREEN,"trim")
		p.sign(front+Vector3(0,6,s*1.4),SHOPS[id%8],14,yaw)
		if id%4==0:
			for edge: int in SIDES:
				var table := front+Vector3(edge*5,0,s*4)
				p.box(table+Vector3.UP*2,Vector3(0.2,4,0.2),STEEL,"trim")
				p.box(table+Vector3.UP*1.2,Vector3(3,0.25,2),IVORY,"trim")
				for k in 3:
					p.box(table+Vector3.UP*(3.7+k*0.35),Vector3(5-k,0.4,5-k),GOLD if k%2 else IVORY,"trim")

static func _bench(p: RefCounted,a: Vector3) -> void:
	for edge: int in SIDES:
		p.box(a+Vector3(edge,0.42,0),Vector3(0.35,0.84,1),STEEL,"trim")
	for k in 3:
		p.box(a+Vector3(0,0.9,k*0.41-0.4),Vector3(3.2,0.16,0.38),"926040","trim")
	p.box(a+Vector3(0,1.3,0.55),Vector3(3.2,0.9,0.2),"966741","trim")

static func _tree(p: RefCounted,a: Vector3,id: int) -> void:
	p.box(a+Vector3.UP*2,Vector3(1,4,1),"77543d","solid")
	for j in 4:
		var r := 3-absf(j-1.0)*0.75
		var b := a+Vector3.UP*(4.6+j*1.2+id%2*0.2)
		var leaf: String = ["27583e","35704c","568245","779348"][j]
		p.box(b,Vector3(2*r,1.19,r),leaf,"trim")
		if p.lod==0:
			for side: int in SIDES:
				p.box(b+Vector3(side,0.67,r*0.72),Vector3.ONE,leaf,"stud")
				p.box(b+Vector3(side,0.67,-r*0.72),Vector3.ONE,leaf,"stud")
				p.box(b+Vector3.BACK*(side*r*0.75),Vector3(r,1.19,r*0.5),leaf,"trim")

static func _park(p: RefCounted) -> void:
	p.box(Vector3(60,0.06,60),Vector3(102,0.1,102),"729654","trim")
	p.box(Vector3(60,0.15,60),Vector3(68,0.15,36),"4597ac","trim")
	if p.lod==2:
		return
	for side: int in SIDES:
		for i in 12:
			_tree(p,Vector3(14+i*8,0,60+side*(35+i%3*3)),i)
		p.box(Vector3(60,0.14,60+side*25),Vector3(91,0.12,6),"cca872","trim")
		p.box(Vector3(60+side*42,0.13,60),Vector3(6,0.12,80),"cca872","trim")
		if p.lod==0:
			for j in 12:
				_bench(p,Vector3(27+j*6,0,60+side*21))
				for k in 5:
					var root := Vector3(27+j*6+k,0,60+side*19)
					p.box(root+Vector3.UP*0.65,Vector3(0.22,1.3,0.22),GREEN,"trim")
					p.box(root+Vector3.UP*1.4,Vector3(0.56,0.32,0.56),GOLD if j%2 else IVORY,"trim")
	for k in 21:
		var height := 0.26+sin(k*PI/20)*2
		p.box(Vector3(60,height*0.5,40+k*2),Vector3(6,height,2),"a37950","solid")
		for side: int in SIDES:
			p.box(Vector3(60+side*3,height+0.7,40+k*2),Vector3(0.3,1.4,0.3),IVORY,"trim")
			p.box(Vector3(60+side*3,height+1.4,40+k*2),Vector3(0.45,0.25,2),IVORY,"trim")
	var hub := Vector3(18,0,60)
	for k in 8:
		p.box(hub+Vector3(cos(k*PI/4)*6,3,sin(k*PI/4)*6),Vector3(0.6,6,0.6),IVORY,"solid")
	for k in 5:
		p.box(hub+Vector3.UP*(6+k*0.66),Vector3(15-2*k,0.7,15-2*k),GREEN,"trim")
	p.lights.append(hub+Vector3.UP*5)
	if p.lod==0:
		for k in 9:
			var duck := Vector3(35+k*5,0.5,50+posmod(k*7,19))
			p.box(duck,Vector3(1.2,0.6,0.7),IVORY,"trim")
			p.box(duck+Vector3(0.45,0.6,0),Vector3.ONE*0.6,GREEN,"trim")
			p.box(duck+Vector3(0.9,0.6,0),Vector3(0.5,0.15,0.4),GOLD,"trim")

static func _site(p: RefCounted,a: Vector3) -> void:
	var mast := a+Vector3.RIGHT*17
	p.box(mast+Vector3.UP*46,Vector3(53,2,3),GOLD,"trim")
	p.box(mast+Vector3(15,48,0),Vector3(8,3,4),STEEL,"trim")
	p.box(mast+Vector3(-19,38,0),Vector3(0.25,15,0.25),STEEL,"trim")
	p.box(mast+Vector3(-19,30,0),Vector3(10,1,1),"bc5030","trim")
	for edge: int in SIDES:
		for side: int in SIDES:
			p.box(mast+Vector3(edge*1.6,23,side*1.6),Vector3(0.45,46,0.45),GOLD,"solid")
			p.box(a+Vector3(edge*11,16,side*11),Vector3(1,32,1),"b5633b","solid")
	if p.lod==2:
		return
	for j in 6:
		p.box(a+Vector3.UP*(j*5+0.2),Vector3(24,0.4,24),"828486","solid")
	for j in 15:
		p.box(mast+Vector3.UP*(j*3+1),Vector3(3.7,0.36,3.7),GOLD,"trim")
		if p.lod==0:
			for edge: int in SIDES:
				for k in 6:
					p.box(mast+Vector3((k-2.5)*0.54*(1-2*(j%2)),1+j*3+k*0.5,edge*1.6),Vector3(0.63,0.57,0.4),GOLD,"trim")
	for k in 24:
		p.box(a+Vector3(k-12,0.7,-14),Vector3(1,1.4,0.6),GOLD if k%2 else STEEL,"trim")
	for edge: int in SIDES:
		var flood := a+Vector3(edge*11,7,-12)
		p.box(flood,Vector3(2,1,1),IVORY,"glow")
		p.lights.append(flood)
