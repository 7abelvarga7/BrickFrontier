extends RefCounted

const D := preload("res://src/world/buildings/details.gd")
const STONE := ["bfa988","973f32","e8dabe","7a9487","8b998c","8497a7","9a725a","cab798"]
const STEEL := "364652"
const IVORY := "f3e7d0"
const GLASS := "97c6d3"
const GOLD := "eda834"
const GREEN := "325c46"
const SHOPS := ["MEGA COFFEE","PANTS?","CLUB 09","DAILY BREAD","PLATE BANK","SPIN CYCLE","CITY POST","BLOCK BOOKS"]
const SIDES := [-1,1]

static func build(p: RefCounted) -> void:
	if p.index in [Vector2i(3,10),Vector2i(4,10)]: return
	var seed_id: int = p.index.x*31+p.index.y*53+int(p.meta.variant)*8
	if p.district==5:
		preload("res://src/world/parks/garden.gd").build(p)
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
			var tint:String=p.CityStyle.wall(p.district,id)
			match p.district:
				0:
					floors = 11+id%22
					if p.index==Vector2i(7,7) and row==1 and i==1:
						floors = 49
				3:
					floors = 2+id%2
				4,7,6:
					floors = 2
			_house(p,at,width,depth,floors,tint,id,1 if row else -1)
	if p.lod==0:
		for i in 6:
			var curb := Vector3(14+i*17,0,10)
			preload("res://src/world/flora_library.gd").tree(p,curb,seed_id+i)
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
		p.box(a+Vector3.UP*h*0.5,Vector3(w,h,d),c,"facade")
	else:
		# Interior starts five studs behind the street line.
		p.box(a+Vector3(0,h*0.5,-s*2.5),Vector3(w,h,d-5),c,"solid")
		p.box(front+Vector3(0,h*0.5,-s*2.5),Vector3(w-1,h,0.18),STEEL,"window")
		for side: int in SIDES:
			p.box(front+Vector3(side*(w-1)*0.5,h*0.5,-s*2.5),Vector3(1,h,5),c,"solid")
		p.box(front+Vector3(0,h*0.5,-s*0.46),Vector3(w-2,h,0.14),GLASS,"glass")
		if p.lod==0:
			# Narrow threshold collider keeps pedestrians out of display windows.
			p.box(front+Vector3(0,0.62,-s*0.6),Vector3(w-2,1.24,1),STEEL,"solid")
			for level in f:
				var y := 5.0*level
				p.box(front+Vector3(0,y+4.6,-s*2.5),Vector3(w,0.8,5.25),c if not t else IVORY,"trim")
				if level==0:
					p.box(front+Vector3(0,y+3.85,-s*3),Vector3(w-4,0.32,0.5),"ffce89","glow")
				for edge: int in SIDES:
					var wall := a+Vector3(edge*(w*0.5+0.05),y+2.6,-s*2)
					p.box(wall,Vector3(0.12,3,d-8),"3b5466","window")
				p.box(a+Vector3(0,y+2.6,-s*(d*0.5+0.06)),Vector3(w-4,2.7,0.15),"3b5466","window")
			for col in range(2,w-1,4):
				var u := col-w*0.5
				p.box(front+Vector3(u,h*0.5,0),Vector3(0.51,h,0.65),IVORY if not t else STEEL,"trim")
				p.box(a+Vector3(u,h*0.5,-s*(d*0.5+0.16)),Vector3(0.51,h,0.28),c,"trim")
				p.box(front+Vector3(u,1.5,-s*2.6),Vector3(2.4,3,1.8),STONE[(id+col)%8],"trim")
			for edge: int in SIDES:
				for k in range(5,d-4,4):
					p.box(a+Vector3(edge*(w*0.5+0.15),h*0.5,k-d*0.5),Vector3(0.25,h,0.57),c,"trim")
		else:
			p.box(a+Vector3(0,h*0.5,-s*(d*0.5+0.07)),Vector3(w-1,h,0.13),STEEL,"window")
			for edge:int in SIDES:
				p.box(a+Vector3(edge*(w*0.5+0.07),h*0.5,0),Vector3(0.13,h,d-1),STEEL,"window")
			for level in range(0,f,2 if t else 1):
				p.box(front+Vector3(0,level*5+4.4,0),Vector3(w,1,1),c,"trim")
		p.box(a+Vector3.UP*(h+0.25),Vector3(w+1,0.5,d+1),"485365" if t or industrial else "926848","trim")
		for k in (3 if t else 0):
			var vent := a+Vector3(k*4-4,h+1.5,d*0.5-2)
			p.box(vent,Vector3(3.6,2,4),STEEL,"trim")
			if p.lod==0:
				for blade in 4:
					p.box(vent+Vector3(0,1.1,blade-1.5),Vector3(3,0.2,0.5),"899399","trim")
	if t:
		D.crown(p,a+Vector3.UP*h,w,d,id,c,front,s)
		if a.x<60 and id%3==0:
			p.box(Vector3(60,37,a.z),Vector3(10,4,7),STEEL,"window")
			for y:int in [35,39]:
				p.box(Vector3(60,y,a.z),Vector3(10,0.55,7.5),GOLD,"trim")
	elif industrial:
		D.factory(p,a,w,d,id,front,s)
	elif p.district==3:
		var tile:String=["285675","415845","a36941","23594e","39435a"][id%5]
		for k in (3+id%3):
			var dx:=k*4 if id%2==0 else k
			p.box(a+Vector3.UP*(h+1+k),Vector3(w+1-dx,1,d+1-k*3),tile,"trim")
		if id%5>=2:
			p.box(a+Vector3(8,h+4,0),Vector3(7,8,7),c,"trim")
			p.box(a+Vector3(8,h+8,0),Vector3(8,1,8),tile,"trim")
	else:
		D.rowhouse(p,a,w,d,id,f,front,s)
	if p.lod>0:
		return
	p.lights.append(front+Vector3(0,4,s*1.7))
	if p.district==3:
		for edge: int in SIDES:
			for x: int in [3,9]:
				p.box(front+Vector3(edge*x,4,s*2),Vector3(1.5,8,1.5),IVORY,"solid")
			p.box(front+Vector3(edge*16,1,0),Vector3(2,2,d),GREEN,"trim")
		p.box(front+Vector3(0,8,s*2),Vector3(23,1,5),IVORY,"trim")
		for j in 17:
			p.box(front+Vector3(j-8,9.12,s*4.25),Vector3(0.22,1.3,0.22),STEEL,"trim")
		p.box(front+Vector3(0,9.8,s*4.25),Vector3(17,0.3,0.3),STEEL,"trim")
		var basin := a+Vector3(0,0.4,s*19)
		p.box(basin,Vector3(8,0.8,6),IVORY,"trim")
		p.box(basin+Vector3.UP*0.45,Vector3(7,0.2,5),"4eb3c5","glass")
		p.box(basin+Vector3.UP*1.5,Vector3(1,3,1),IVORY,"trim")
		p.box(basin+Vector3.UP*3,Vector3(4,0.5,3),IVORY,"trim")
	elif industrial or t:
		return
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
			p.box(front+Vector3(-4,4.6,s*0.5),Vector3(9,1.55,1),GREEN,"trim")
			p.sign(front+Vector3(-4,4.6,s),"SPIN CYCLE",8,yaw)
	else:
		for k in 15:
			p.box(front+Vector3(k-7,4.4,s*1.4),Vector3(0.99,0.44,3.1),IVORY if k%2 else D.ACCENTS[(id+3)%8],"trim")
		p.box(front+Vector3(0,6,s*0.7),Vector3(15,2.65,1.4),D.ACCENTS[(id+3)%8],"trim")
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
		for side:int in SIDES:
			p.box(a+Vector3(0,j*5+0.66,11.8*side),Vector3(24,0.6,0.9),"b04f23","trim")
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
	if p.lod==0:
		var cab:=mast+Vector3(4,43,0)
		p.box(cab,Vector3(5,4,4),GOLD,"trim")
		p.box(cab+Vector3(0,0.4,-2),Vector3(4,2,0.25),STEEL,"window")
		p.box(mast+Vector3.UP*47.5,Vector3.ONE,"ff7a10","glow")
		var dig:=a+Vector3(-15,0,-8)
		for edge:int in SIDES:
			p.box(dig+Vector3(edge*1.6,0.8,0),Vector3(1.3,1.6,7),STEEL,"trim")
		p.box(dig+Vector3.UP*2,Vector3(4,1.6,5),GOLD,"trim")
		p.box(dig+Vector3(-1,4,0),Vector3(2.5,2.4,3),STEEL,"window")
		p.box(dig+Vector3(-1,5.25,0),Vector3(3,0.35,3.5),GOLD,"trim")
		for j in 10:
			p.box(dig+Vector3(1.2,3+minf(j,9-j)*0.7,-j*0.8),Vector3(1,1.2,1),GOLD,"trim")
		p.box(dig+Vector3(1.2,1.8,-7.2),Vector3(2.6,1.8,2.1),STEEL,"trim")
