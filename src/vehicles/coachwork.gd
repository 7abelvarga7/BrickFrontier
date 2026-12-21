extends RefCounted

# Every entry is a workshop item. The bodywork is baked into the same mesh
# as fixed modules only after the builder has finished editing the recipe.
const Parts := preload("res://src/building/parts.gd")
const Ink := preload("res://src/world/palette.gd")
const K := preload("res://src/world/kit.gd")
const Profiles := preload("res://src/assets/bricks/profiles.gd")
const FAMILY := Parts.Catalog.FAMILY_KIND
const TITLES := ["Sprint Cabrio","Parkside Mini","Twin Stripe","Quarry Tipper"]
const PAINT := [Ink.ORANGE,Ink.RED,Ink.BLUE,Ink.AZURE,Ink.GOLD,Ink.WHITE,Ink.BLACK,Ink.GREEN]
const TRIM := [1,7,5,4]

static func block(items:Array,kind:int,size:int,center:Vector3,tint:int,detail:="",yaw:=0.0) -> void:
	var brick:=Parts.make(Vector3i.ZERO,kind,size,Basis(Vector3.UP,yaw),tint)
	brick.turn=Basis(brick.turn.x.round(),brick.turn.y.round(),brick.turn.z.round())
	items.append({"brick":brick,"pos":center,"detail":detail})

static func outfit(items:Array,index:int) -> void:
	for side:int in [-1,1]:
		match index:
			0:
				block(items,FAMILY+Profiles.TREAD,0,Vector3(side*1.65,-0.05,0),Ink.BLACK)
				block(items,FAMILY+Profiles.INTAKE,0,Vector3(side*0.68,0.78,-1.75),Ink.ORANGE,"body")
			1:
				block(items,2,1,Vector3(side*4.18,0.98,-0.3),Ink.RED)
				block(items,11,0,Vector3(side*4.18,1.38,-0.3),Ink.GREEN if side>0 else Ink.RED)
			2:
				block(items,FAMILY+Profiles.TREAD,2,Vector3(side*1.59,0.31,0),Ink.WHITE)
				block(items,11,0,Vector3(side*1.41,0.55,-2.16),Ink.GREEN if side>0 else Ink.RED)
			3:
				block(items,FAMILY+Profiles.HEAT_SINK,0,Vector3(side*1.56,0.96,1.66),Ink.BLACK)
				block(items,2,1,Vector3(side*3.1,-0.32,0.9),Ink.AZURE)
			4:
				block(items,FAMILY+Profiles.TREAD,3,Vector3(side*1.15,-1.67,0),Ink.BLACK)
				block(items,FAMILY+Profiles.INTAKE,0,Vector3(side*1.57,0.84,0.53),Ink.ORANGE,"body")

static func plan(style:int) -> Array:
	var finish:int=TRIM[style]
	var color:int=PAINT[finish]
	var truck:=style==3
	var mini_car:=style==1
	var cabin_z:=-1.0 if truck else 0.0
	var items:Array=[
		{"type":"Frame","pos":Vector3(0,-0.2,0),"deck":true,"style":style,"paint":finish},
		{"type":"Seat","pos":Vector3(0,0.8,cabin_z),"bucket":true},
		{"type":"Lamp","pos":Vector3(0,0.14,-3.1)}]
	for side:int in [-1,1]:
		for end:int in [-1,1]:
			items.append({"type":"Steer" if end<0 else "Drive","pos":Vector3(side*1.52,-0.54,end*2)})
			items.append({"type":"Spring","pos":Vector3(side*0.81,-0.42,end*2)})
			block(items,2,1,Vector3(side*1.5,0.6,end*2),color,"arch")
		block(items,0,1,Vector3(side*1.5,-0.2,0),color,"door")
		block(items,2,1,Vector3(side*1.5,0.6,0),color,"body")
		block(items,2,0,Vector3(side*1.5,1.0,3.5 if truck else 2.5),Ink.RED,"stop")
		if truck:
			block(items,18,2,Vector3(side*1.5,1.4,1.5),color,"body")
		elif mini_car:
			block(items,12,2,Vector3(side*1.5,1.4,0.5),Ink.AZURE,"window")
		else:
			block(items,2,1,Vector3(side*0.5,0.6,-2),color,"stripe" if style==2 else "body")
	if truck:
		block(items,FAMILY+Profiles.TREAD,4,Vector3(0,0.2,1),Ink.BLACK)
		block(items,15,1,Vector3(0,0.2,2.5),Ink.BLACK,"",PI/2)
		block(items,18,1,Vector3(0,1,2.5),color,"body",PI/2)
		block(items,FAMILY+Profiles.INTAKE,1,Vector3(0,0.4,-2.5),Ink.BLACK,"",PI/2)
		block(items,2,7,Vector3(0,2.2,-1),color,"body")
		for side:int in [-1,1]:
			block(items,11,0,Vector3(side,2.8,-1),Ink.GOLD)
	else:
		block(items,1,4,Vector3(0,0.2,-2),Ink.BLACK)
		if mini_car:
			block(items,2,4,Vector3(0,0.6,-2),color,"body")
			block(items,2,7,Vector3(0,2.2,0.5),Ink.WHITE)
			block(items,0,1,Vector3(0,0.6,2.5),color,"body",PI/2)
			block(items,1,1,Vector3(0,0.2,1.5),color,"body",PI/2)
		else:
			block(items,0,4,Vector3(0,0.6,2),color,"body")
			block(items,2,3,Vector3(0,1.4,2.5),Ink.BLACK,"",PI/2)
			items.append({"type":"Boost","pos":Vector3(0,-0.22,3.06)})
	block(items,12,1,Vector3(0,1.4,cabin_z-1.5),Ink.AZURE,"windshield",PI/2)
	if truck or mini_car:
		block(items,12,1,Vector3(0,1.4,cabin_z+1.5),Ink.AZURE,"window",PI/2)
		if truck:
			for side:int in [-1,1]:
				block(items,12,1,Vector3(side*1.5,1.4,-1),Ink.AZURE,"window")
	for item:Dictionary in items:
		item.paint=finish
		item.style=style
	return items

static func draw(k:K,item:Dictionary,glass:K) -> void:
	var p:Vector3=item.pos
	var brick:Dictionary=item.brick.duplicate()
	var detail:String=item.get("detail","")
	if detail in ["door","body","stripe","arch"]:
		brick.color=item.get("dye",PAINT[item.get("paint",0)])
	var paint:Color=Ink.COLORS[brick.color]
	k.pose=Transform3D(brick.turn,p)
	match detail:
		"arch":
			for i in range(-5,6):
				var angle:=i*0.258
				k.box(Vector3.UP.rotated(Vector3.RIGHT,angle)*1.055-Vector3.UP*1.14,Vector3(0.985,0.185,0.28),paint,Vector3(angle,0,0))
			k.box(Vector3(0,0.1,0),Vector3(0.985,0.185,1.47),paint)
		"window","windshield":
			var d:Vector3=brick.dims
			var tilt:=-0.42 if detail=="windshield" else 0.0
			glass.pose=k.pose
			glass.box(Vector3.ZERO,Vector3(0.09,1.18,d.z-0.085),paint.darkened(0.25) if item.has("dye") else Color("5999b6"),Vector3(0,0,tilt))
			for side:int in [-1,1]:
				k.box(Vector3(0,0,side*(d.z/2-0.065)),Vector3(0.125,1.21,0.115),K.INK,Vector3(0,0,tilt))
			glass.pose=Transform3D.IDENTITY
			k.box(Vector3(0.064,0.21,0),Vector3(0.04,0.088,d.z-0.17),Color("b1e6f4"),Vector3(0,0,tilt))
		"stop":
			k.box(Vector3.ZERO,Vector3(0.985,0.375,0.985),K.INK)
			k.box(Vector3.BACK*0.49,Vector3(0.84,0.24,0.055),paint,Vector3.ZERO,true)
		_:
			Parts.set_offset(brick,Parts.offset(brick)+p-Parts.center(brick))
			Parts.draw(k,brick)
			if detail=="stripe":
				k.box(p+Vector3.UP*0.201,Vector3(0.25,0.018,1.99),K.RED)
			elif detail=="door":
				k.box(p+Vector3(signf(p.x)*0.5,0.38,0.56),Vector3(0.09,0.11,0.53),K.SILVER)
				k.box(p+Vector3(signf(p.x)*0.5,-0.44,0),Vector3(0.08,0.13,1.97),K.INK)
	k.pose=Transform3D.IDENTITY
