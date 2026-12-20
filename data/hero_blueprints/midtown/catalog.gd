extends RefCounted

const Slots := preload("res://foundry/socket_system.gd")
const CREAM := "fff0cc"
const IRON := "22233d"
const GOLD := "ffb82b"

static func entries() -> Array:
	return [
		_shop("espresso","Corner Café & Patio","cafe","CORNER CAFE","mansard",4,["248e79","ffedbc","95402d"]),
		_shop("boulangerie","Artisan Bakery","bakery","DAILY BREAD","gable",3,["ec8950","fff0c4","973634"]),
		_shop("blue_note","Jazz Club","jazz","BLUE NOTE","flat",4,["393963","a8c9da","26374b"]),
		_shop("odeon","Retro Cinema","cinema","ODEON","flat",4,["9e3448","ffcf78","39726d"]),
		_shop("treasury","Classical Bank","bank","PLATE BANK","dome",4,["efdbb4","fff6d8","176462"]),
		_shop("folio","Bookshop","books","BLOCK BOOKS","mansard",4,["266348","ffdda9","9f5338"]),
		_shop("breakers","Corner Garage & Sports Shop","sports","WATER SPORTS","hip",3,["147fb7","fdf5db","806c54"]),
		_shop("high_score","Retro Arcade & Diner","arcade","HIGH SCORE","flat",3,["ae4442","a1d6ce","2c415d"])
	]

static func _shop(id:String,title:String,style:String,sign_text:String,roof:String,floors:int,palette:Array) -> Dictionary:
	var enamel:String={"jazz":"ed3683","cinema":"29efdf","arcade":"43ffef","sports":"ff7f18","cafe":"c53835"}.get(style,palette[2])
	return {"enamel":enamel,"id":id,"title":title,"style":style,"sign":sign_text,"fixed_sign":true,"marquee":style in ["bank","cinema"],
		"roof":roof,"floors":floors,"palette":palette}

static func detail(p:RefCounted,hero:Dictionary,center:Vector3,size:Vector3) -> void:
	if p.lod==2: return
	var front:=center+Vector3.FORWARD*size.z*0.5
	var accent:String=hero.enamel
	var prefix:String=hero.id+":"+str(center)+"/"
	if hero.roof=="flat":
		var roof:=center+Vector3.UP*size.y
		p.tag(prefix+"roof_plant","steel")
		var vent:=roof+Vector3(-5,1.12,8)
		p.box(vent,Vector3(5,2.4,4),IRON,"trim")
		for side:int in [-1,1]:
			var fan:=vent+Vector3(side*1.16,1.28,0)
			p.shape("cylinder",fan,Vector3(2,0.22,2),"8796a2","trim")
			if p.lod==0:
				for k in 5: p.box(fan+Vector3(k*0.29-0.58,0.14,0),Vector3(0.13,0.12,1.32),IRON,"trim")
		for j in 3:
			var pane:=roof+Vector3(4,0.51,j*4-7)
			p.box(pane,Vector3(5.5,1.2,3.8),IRON,"trim")
			p.shape("wedge",pane+Vector3.UP*1.2,Vector3(5,1.4,3.4),"75bbd0","glass")
		if hero.style=="jazz":
			p.box(roof+Vector3(4,3,7),Vector3(0.3,6,0.3),IRON,"trim")
			for j in 3: p.box(roof+Vector3(4,5+j*0.5,7),Vector3(3-j*0.55,0.12,0.12),CREAM,"trim")
	p.tag(prefix+"display","steel")
	match hero.style:
		"cafe":
			if p.lod==0: _patio(p,front,accent)
		"bakery":
			for side:int in [-1,1]:
				var counter:=front+Vector3(side*5,0.65,-0.94)
				p.box(counter,Vector3(4,1.3,1.1),"94471e")
				p.box(counter+Vector3.UP*0.69,Vector3(4.3,0.2,1.4),CREAM,"trim")
				for j in 3:
					var loaf:=counter+Vector3(j*1.25-1.25,1,0)
					p.shape("dome",loaf,Vector3(1.13,0.6,0.8),"f6a32d","trim")
					p.beam(loaf+Vector3(-0.21,0.26,-0.29),loaf+Vector3(0.1,0.26,0.28),0.09,CREAM)
		"jazz":
			var note:=_banner(p,front,-hero.get("flip",1),IRON)
			for i in 2:
				var head:=note+Vector3(i*1.4-0.86,i*0.5-1.45,-0.43)
				p.shape("cylinder",head,Vector3(1,0.78,0.85),accent,"glow")
				p.box(head+Vector3(0.36,1.4,0),Vector3(0.24,2.8,0.22),accent,"glow")
			p.beam(note+Vector3(-0.5,1.35,-0.43),note+Vector3(0.9,1.85,-0.43),0.34,GOLD)
		"cinema":
			var marquee:=front+Vector3(0,7.65,-1.45)
			p.box(marquee,Vector3(16,1.95,2.9),IRON,"trim")
			p.sign(marquee+Vector3.FORWARD*1.5,"MATINEE 2 PM",8,PI)
			for side:int in [-1,1]:
				for i in 17:
					p.box(marquee+Vector3((i-8)*0.92,side*0.78,-1.5),Vector3(0.29,0.26,0.2),GOLD if i%2 else accent,"glow")
				p.box(front+Vector3(side*8.6,8.5,-0.6),Vector3(0.64,8,1.5),accent,"glow")
		"bank":
			for side:int in [-1,1]:
				p.tag(prefix+"column"+str(side),"stone",true,true)
				var foot:=front+Vector3(side*(size.x*0.5-0.64),0,-1.15)
				p.shape("cylinder",foot+Vector3.UP*3.65,Vector3(1.24,7.3,1.24),CREAM)
				for y:float in [0.35,7.0]:
					p.box(foot+Vector3.UP*y,Vector3(1.75,0.7,1.75),hero.palette[0])
			p.tag(prefix+"entablature","stone",false,true)
			p.box(front+Vector3(0,7.72,-1.1),Vector3(size.x+0.6,0.8,2.3),CREAM)
			for i in 17:
				p.box(front+Vector3(i-8,7.2,-2),Vector3(0.46,0.3,0.4),GOLD,"trim")
		"books":
			for side:int in [-1,1]:
				var shelf:=front+Vector3(side*5.4,1.48,-0.92)
				p.box(shelf,Vector3(4.2,2.96,0.56),"603122")
				for j in 3:
					var row:=shelf+Vector3(0,j*0.9-1.32,-0.32)
					p.box(row,Vector3(4.4,0.14,0.7),CREAM,"trim")
					for i in 8:
						var h:=0.5+0.08*((i+j)%4)
						p.box(row+Vector3(i*0.5-1.75,0.07+h*0.5,-0.05),Vector3(0.45,h,0.47),[accent,GOLD,"37ae97","cf3543"][(i+2*j)%4],"trim")
		"sports":
			var door:=front+Vector3(4.9,1.7,-0.8)
			p.box(door,Vector3(5,3.4,0.4),IRON)
			for i in 7:
				p.box(door+Vector3(0,i*0.45-1.35,-0.22),Vector3(4.7,0.36,0.12),"9dcad3","trim")
			for i in 3:
				var board:=front+Vector3(i*1.16-6,1.65,-1)
				p.shape("cylinder",board,Vector3(1,2.4,0.46),CREAM if i%2 else accent,"trim")
				p.shape("dome",board+Vector3.UP*1.47,Vector3(1,0.6,0.46),hero.palette[0],"trim")
				p.box(board+Vector3.FORWARD*0.24,Vector3(0.13,2.4,0.06),IRON,"trim")
		"arcade":
			var blade:=_banner(p,front,-hero.get("flip",1),IRON)
			for i in 4:
				var top:=blade+Vector3(0,2-i*1.25,-0.4)
				for side:int in [-1,1]:
					p.beam(top,top+Vector3(side*1,-0.7,0),0.32,accent if i%2 else "ff3586")
			for side:int in [-1,1]:
				for i in 8:
					for j in 2:
						p.box(front+Vector3(side*(i*0.65+2.7),j*0.65+0.38,-0.8),Vector3(0.65,0.65,0.22),IRON if (i+j)%2 else CREAM,"trim")
	p.tag("","")

static func _banner(p:RefCounted,front:Vector3,side:int,color:String) -> Vector3:
	var at:=front+Vector3(side*7.35,10.8,-2.16)
	var span:=Vector3(3.2,6,0.5)
	p.sockets.append(Slots.socket(Slots.Kind.BANNER_SLOT,Transform3D(Basis(Vector3.UP,PI),at),span))
	p.nav.reserve("banner",AABB(at-span*0.5,span))
	p.box(at,span,color,"trim")
	for y:int in [-3,3]:
		p.box(at+Vector3(0,y,0.92),Vector3(3.5,0.25,2.5),GOLD,"trim")
	return at

static func _patio(p:RefCounted,front:Vector3,accent:String) -> void:
	for side:int in [-1,1]:
		var seat:=front+Vector3(side*5.4,0,-1.95)
		var space:=AABB(seat-Vector3(2,0,1.35),Vector3(4,3.5,2.7))
		if not p.nav.clear(space): continue
		p.nav.reserve("patio",space)
		p.shape("cylinder",seat+Vector3.UP*0.56,Vector3(0.32,1.12,0.32),IRON)
		p.shape("cylinder",seat+Vector3.UP*1.16,Vector3(1.65,0.18,1.65),CREAM)
		for edge:int in [-1,1]:
			var chair:=seat+Vector3.RIGHT*edge*1.4
			p.box(chair+Vector3.UP*0.4,Vector3(0.8,0.8,0.88),accent)
			p.box(chair+Vector3(edge*0.36,1.15,0),Vector3(0.14,0.78,0.88),accent)
		p.shape("cylinder",seat+Vector3.UP*2,Vector3(0.13,2,0.13),IRON,"trim")
		p.shape("cone",seat+Vector3.UP*3.1,Vector3(2.6,0.68,2.6),accent,"trim")
