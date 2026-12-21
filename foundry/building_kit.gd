class_name BuildingKit
extends RefCounted

const Panels:=preload("res://foundry/shop_modules.gd")
const Sockets:=preload("res://foundry/socket_system.gd")
const HLOD:=preload("res://foundry/hlod_baker.gd")
const STEEL:="243649"
const CREAM:="ffedc8"
const SIDES:=[-1,1]
static var meshes:Dictionary={}

# Called only by the renderer. Godot's front face is clockwise.
static func mesh(primitive:String)->Mesh:
	if primitive=="slope": primitive="wedge"
	if meshes.has(primitive): return meshes[primitive]
	var tool:=SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	match primitive:
		"arch":
			for j in 12:
				var a:=Vector3(cos(j*PI/12),sin(j*PI/12),0)
				var b:=Vector3(cos((j+1)*PI/12),sin((j+1)*PI/12),0)
				var center:=Vector3.DOWN*0.5
				var ao:=center+a*Vector3(0.5,1,1)
				var bo:=center+b*Vector3(0.5,1,1)
				var ai:=center+a*Vector3(0.35,0.70,1)
				var bi:=center+b*Vector3(0.35,0.70,1)
				var z:=Vector3.BACK*0.5
				for signum:int in SIDES:
					var v:=z*signum
					_quad(tool,ao+v,bo+v,bi+v,ai+v,v)
				_quad(tool,ao+z,ao-z,bo-z,bo+z,a+b)
				_quad(tool,ai+z,ai-z,bi-z,bi+z,-a-b)
				if j==0: _quad(tool,ao+z,ao-z,ai-z,ai+z,Vector3.DOWN)
				if j==11: _quad(tool,bo+z,bo-z,bi-z,bi+z,Vector3.DOWN)
		"cylinder","cone","dome":
			var rings:=5 if primitive=="dome" else 1
			for i in 12:
				var a:=Vector3(cos(i*TAU/12),0,sin(i*TAU/12))*0.5
				var b:=a.rotated(Vector3.UP,-TAU/12)
				var base:=Vector3.DOWN*0.5
				_triangle(tool,base,base+a,base+b,Vector3.DOWN)
				if primitive=="cylinder": _triangle(tool,-base,a-base,b-base,Vector3.UP)
				for k in rings:
					var t:=float(k)/rings
					var u:=float(k+1)/rings
					var r:=cos(t*PI/2) if rings>1 else 1.0
					var s:=cos(u*PI/2) if rings>1 else (1.0 if primitive=="cylinder" else 0.0)
					var low:=base+Vector3.UP*sin(t*PI/2)
					var high:=base+Vector3.UP*sin(u*PI/2)
					_quad(tool,low+a*r,low+b*r,high+b*s,high+a*s,a+b)
		_:
			var a:=Vector3(-0.5,-0.5,-0.5)
			var b:=a+Vector3.RIGHT
			var c:=b+Vector3.BACK
			var d:=a+Vector3.BACK
			var e:=a if primitive=="wedge" else a+Vector3.UP
			var f:=b if primitive=="wedge" else b+Vector3.UP
			var g:=c+Vector3.UP
			var h:=d+Vector3.UP
			_quad(tool,a,b,c,d,Vector3.DOWN)
			_quad(tool,e,f,g,h,Vector3.UP)
			_quad(tool,a,b,f,e,Vector3.FORWARD)
			_quad(tool,d,c,g,h,Vector3.BACK)
			_quad(tool,a,d,h,e,Vector3.LEFT)
			_quad(tool,b,c,g,f,Vector3.RIGHT)
	tool.index()
	meshes[primitive]=tool.commit()
	return meshes[primitive]

static func _quad(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,d:Vector3,out:Vector3)->void:
	_triangle(tool,a,b,c,out)
	_triangle(tool,a,c,d,out)

static func _triangle(tool:SurfaceTool,a:Vector3,b:Vector3,c:Vector3,out:Vector3)->void:
	var normal:=(c-a).cross(b-a)
	if normal.length_squared()<1e-12: return
	var reverse:=normal.dot(out)<0
	tool.set_normal((-normal if reverse else normal).normalized())
	tool.add_vertex(a)
	tool.add_vertex(c if reverse else b)
	tool.add_vertex(b if reverse else c)

static func _split(box:AABB,axis:int,count:int)->Array[AABB]:
	var result:Array[AABB]=[]
	var stride:=box.size[axis]/maxi(1,count)
	box.size[axis]=stride
	for i in count:
		result.append(box)
		box.position[axis]+=stride
	return result

static func split_x(box:AABB,count:int)->Array[AABB]:
	return _split(box,0,count)
static func split_y(box:AABB,count:int)->Array[AABB]:
	return _split(box,1,count)
static func split_z(box:AABB,count:int)->Array[AABB]:
	return _split(box,2,count)

static func _slot(p:RefCounted,kind:Sockets.Kind,at:Vector3,size:Vector3,band:String="")->void:
	p.sockets.append(Sockets.socket(kind,Transform3D(Basis(Vector3.UP,PI),at),size))
	if not band.is_empty(): p.nav.reserve(band,AABB(at-size*0.5,size))

static func proud_sign_frame(p:RefCounted,front:Vector3,caption:String,width:float,accent:String)->void:
	var at:=front+Vector3(0,5.6,-0.35)
	var span:=Vector3(width,1.76,0.70)
	_slot(p,Sockets.Kind.SIGN_SLOT,at,span,"sign")
	p.box(at,span,STEEL,"trim")
	for side:int in SIDES:
		p.box(at+Vector3(0,side*0.78,-0.25),Vector3(width+0.02,0.12,0.24),accent,"glow")
	var fit:=minf(width-0.8,0.80*caption.length())
	p.sign(at+Vector3.FORWARD*(span.z*0.5+0.14),caption,fit,PI)

static func recess_window_bay(p:RefCounted,at:Vector3,width:float,height:float,h:Dictionary,lit:bool,shutters:bool)->void:
	var frame:String=h.palette[1]
	var span:=Vector3(width,height,0.08)
	p.box(at+Vector3.FORWARD*0.04,span,"ffc573" if lit else "245274","glow" if lit else "trim")
	p.box(at+Vector3.FORWARD*0.20,span,"82d6ea","glass")
	for side:int in SIDES:
		p.box(at+Vector3(side*width*0.5,0,-0.17),Vector3(0.16,height,0.38),frame,"trim")
		p.box(at+Vector3(0,side*height*0.5,-0.22),Vector3(width+0.40,0.19,0.50),frame,"trim")
		if shutters: p.box(at+Vector3(side*(width*0.5+0.35),0,-0.12),Vector3(0.44,height,0.28),h.palette[2],"trim")
	var n:int=h.get("mullions",1)
	for i in n:
		p.box(at+Vector3(width*((i+1.0)/(n+1)-0.5),0,-0.27),Vector3(0.09,height,0.1),STEEL,"trim")

static func _shop(p:RefCounted,front:Vector3,w:float,h:Dictionary)->void:
	var width:=minf(w-2,16)
	var accent:String=h.get("enamel",h.get("accent",h.palette[2]))
	var caption:String=h.get("sign",h.title)
	proud_sign_frame(p,front,caption,width,accent)
	# A baker's counter, bookshelf, patio or shutter already owns these bays.
	var trade:String=h.get("style","")
	var seed_id:int=h.get("window_seed",0)
	if w>=18 and not h.has("ad") and trade not in ["books","bakery","cafe","sports","arcade"]:
		for side:int in SIDES:
			if side<0 and h.id=="corner_laundry":continue
			var style:int=Panels.TRADES.get(trade,seed_id) if side<0 else posmod(seed_id+5,Panels.DISPLAYS.size())
			Panels.display(p,front+Vector3(side*5.45,0,-0.98),style,side,h.palette)
	# Give the old arch a recessed pair of doors with glass, rails and kick plates.
	var entry:=front+Vector3(0,1.58,-0.49)
	p.box(entry,Vector3(2.84,2.4,0.28),STEEL,"trim")
	for side:int in SIDES:
		var leaf:=entry+Vector3(0.65*side,0,-0.18)
		p.box(leaf,Vector3(1.17,2.12,0.09),"36637a","trim")
		p.box(leaf+Vector3(0,-0.83,-0.06),Vector3(1.16,0.31,0.09),accent,"trim")
		p.box(leaf+Vector3(-0.43*side,0.08,-0.11),Vector3(0.11,0.81,0.14),"f8bb3d","trim")
	var at:=front+Vector3(0,4.05,-1.15)
	_slot(p,Sockets.Kind.AWNING_SLOT,at,Vector3(width,0.86,2.3),"awning")
	if h.has("ad"):
		# Tower catalog provides a projecting portico around the main doorway.
		p.box(at+Vector3.UP*0.19,Vector3(width,0.31,2.3),STEEL,"trim")
		p.box(at+Vector3.FORWARD*1.08,Vector3(width,0.12,0.2),accent,"glow")
	else:
		var panels:int=[7,9,11,13,15][posmod(seed_id,5)]
		for j in panels:
			var stripe:=at+Vector3(((j+0.5)/panels-0.5)*width,0,0)
			var color:=accent if j%2==0 else CREAM
			p.shape("wedge",stripe,Vector3(width/panels,0.86,2.3),color,"trim")
			p.box(stripe+Vector3(0,-0.30,-1.075),Vector3(width/panels,0.26,0.15),color,"trim")
	_slot(p,Sockets.Kind.LIGHT_MOUNT,at,Vector3(0.4,0.2,0.4))
	p.lights.append(at+Vector3.FORWARD*0.6)
	for i in 3:
		p.box(front+Vector3(0,0.09+i*0.18,i*0.55-1.42),Vector3(3.8,0.18,0.56),h.palette[1])
	p.shape("arch",front+Vector3(0,3.05,-0.31),Vector3(3.8,0.95,0.6),accent,"trim")

static func _balcony(p:RefCounted,at:Vector3,h:Dictionary)->void:
	_slot(p,Sockets.Kind.BALCONY_SLOT,at+Vector3(0,0.70,-1),Vector3(5,1.4,2),"balcony")
	p.box(at+Vector3(0,0.15,-1),Vector3(5,0.3,2),h.palette[1])
	for i in 9:
		p.box(at+Vector3((i-4)*0.6,0.82,-1.9),Vector3(0.09,1.1,0.09),STEEL,"trim")
	p.box(at+Vector3(0,1.32,-1.9),Vector3(5,0.16,0.2),h.palette[2],"trim")

static func skybridge(p:RefCounted,at:Vector3,size:Vector3,accent:String)->void:
	p.box(at,size,STEEL,"window")
	for side:int in SIDES:
		p.box(at+Vector3.UP*side*size.y*0.5,Vector3(size.x,0.4,size.z+0.3),accent)

static func build(p:RefCounted,h:Dictionary,center:Vector3,size:Vector3)->void:
	if h.get("open_site",false): return
	var podium:bool=h.get("podium",false)
	if podium: size.y=minf(size.y,7.2)
	var id:String=h.id+":"+str(center)+"/"
	var top:=center+Vector3.UP*size.y
	var front:=center+Vector3.FORWARD*size.z*0.5
	var tint:String=h.palette[0]
	var edge:String=h.palette[1]
	p.tag(id+"shell","brick",true,true)
	if not HLOD.shell(p,center,size,tint):
		_bays(p,h,center,size,id)
		if h.get("storefront",true):
			p.tag(id+"shop","steel")
			_shop(p,front,size.x,h)
		else:
			p.lights.append(front+Vector3(0,3,-1))
		if h.has("corner"):
			p.tag(id+"cornice","stone")
			_street_wall(p,h,center,size)
			var side:int=h.corner
			if side!=0 and h.get("storefront",true) and p.lod==0:
				p.tag(id+"corner_shop","steel")
				_corner_shop(p,h,center,size,side)
		if not h.get("marquee",false) and size.y>10 and h.get("attachment",0)==1:
			p.tag(id+"balcony","steel")
			_balcony(p,front+Vector3(size.x*0.24*h.get("flip",1),7.65,0),h)
		if size.y>12 and h.get("attachment",0)==2:
			p.tag(id+"escape","steel")
			var rail:=center+Vector3(size.x*0.28,0,size.z*0.5)
			_slot(p,Sockets.Kind.FIRE_ESCAPE_SLOT,rail+Vector3(0,size.y/2,1),Vector3(3,size.y,2))
			for j in range(5,int(size.y),5):
				p.box(rail+Vector3(0,j,1),Vector3(3,0.2,2),STEEL,"trim")
				p.beam(rail+Vector3(-1,j-5,1.8),rail+Vector3(1,j,1.8),0.16,STEEL)
				for k in 8:
					p.box(rail+Vector3(1-k*0.25,j-k*0.625,1.5),Vector3(0.35,0.1,0.9),edge,"trim")
		if h.get("wing",false):
			p.tag(id+"wing","brick",true,true)
			p.box(center+Vector3(size.x*0.28*h.get("flip",1),4,size.z*0.5+1),Vector3(size.x*0.36,8,2),tint)
	elif p.lod==1 and h.get("storefront",true):
		# Keep the projecting street profile when individual tiles drop away.
		p.tag(id+"shop","steel")
		var enamel:String=h.get("enamel",h.get("accent",h.palette[2]))
		var span:=minf(size.x-2,16)
		p.box(front+Vector3(0,4.05,-1.08),Vector3(span,0.62,2.44),enamel,"trim")
		p.box(front+Vector3(0,5.6,-0.28),Vector3(span,1.76,0.88),STEEL,"trim")
	if not podium:
		p.tag(id+"roof","steel",false,true)
		_roof(p,h,top,size)
	p.tag("")

# Continuous piers keep upper-storey detail independent of the number of floors.
static func _street_wall(p:RefCounted,h:Dictionary,c:Vector3,s:Vector3)->void:
	var stone:String=h.palette[1]
	var tile:String=h.palette[2]
	var front:=c+Vector3.FORWARD*s.z*0.5
	var top:=c+Vector3.UP*s.y
	var cornice:=top+Vector3.DOWN*0.46
	p.box(cornice,Vector3(s.x+0.93,0.36,s.z+0.92),stone,"trim")
	p.box(cornice+Vector3.DOWN*0.31,Vector3(s.x+0.68,0.24,s.z+0.65),tile,"trim")
	if s.y<10.0:return
	var highrise:bool=h.has("ad")
	var bays:=ceili(s.x/8.0)
	var glass:String=["436b83","386277","587987"][int(h.get("mullions",1))-1]
	var rise:=s.y-7.5
	for side:int in SIDES:
		p.tag(h.id+":"+str(c)+"/pilaster_%d"%side,"stone")
		# Ribs on exposed flanks break up the full-width window strips.
		for j in range(-2,3):
			var rib:=c+Vector3(side*(s.x*0.5+0.24),6.6+rise*0.5,s.z*j*0.168)
			p.box(rib,Vector3(0.34,rise,0.46),stone if j%2==0 else tile,"trim")
		if highrise and h.style not in ["faceted","deco"]:
			var blade:=front+Vector3(side*(s.x*0.5-1.42),6.6+rise*0.5,-0.42)
			p.box(blade,Vector3(1.14,rise,1.08),stone,"trim")
			p.box(blade+Vector3.FORWARD*0.59,Vector3(0.39,rise,0.18),tile,"trim")
	if p.lod>0:return
	if not highrise and h.get("corner",0)!=0 and s.z>=20:
		var side:int=h.corner
		var yaw:=side*PI/2
		var pattern:String=["shutter","deco","window","crest"][posmod(h.get("window_seed",0),4)]
		for j:int in SIDES:
			var panel:=c+Vector3(side*(s.x*0.5+0.22),7.04,j*s.z*0.252)
			p.tag(h.id+":"+str(c)+"/side_inlay_%d"%j,"stone")
			Panels.stamp(p,panel,Panels.patterns[pattern],Vector3(0.39,0.43,0.30),h.palette,yaw,j)
	p.tag(h.id+":"+str(c)+"/transoms","glass")
	# Transoms in the former blank band above the shops. Leave space for marquees.
	if not h.get("marquee",false):
		for j in bays:
			var at:=front+Vector3(((j+0.5)/bays-0.5)*s.x,8.05,-0.19)
			var width:=s.x/bays-1.57
			p.box(at,Vector3(width,1.97,0.23),glass,"trim")
			p.box(at+Vector3.UP*1.07,Vector3(width+0.6,0.23,0.86),stone,"trim")
			p.box(at+Vector3.FORWARD*0.18,Vector3(0.19,1.97,0.2),stone,"trim")
	p.tag(h.id+":"+str(c)+"/pilasters","stone")
	if highrise:
		for j in range(1,bays):
			var shaft:=front+Vector3((float(j)/bays-0.5)*s.x,6.6+rise*0.5,-0.44)
			p.box(shaft,Vector3(0.38,rise,0.39),tile,"trim")
		return
	if h.get("attachment",0)==1:return
	for j in range(1,bays):
		var pier:=front+Vector3((float(j)/bays-0.5)*s.x,6.6+rise*0.5,-0.32)
		p.box(pier,Vector3(0.58,rise,0.56),stone,"trim")
		for height:float in [6.8,s.y-1.28]:
			p.box(Vector3(pier.x,c.y+height,pier.z),Vector3(1.18,0.43,0.88),tile,"trim")

static func _corner_shop(p:RefCounted,h:Dictionary,c:Vector3,s:Vector3,side:int)->void:
	var face:=c+Vector3.RIGHT*side*s.x*0.5
	var paint:String=h.get("enamel",h.get("accent",h.palette[2]))
	var enamel:String=h.palette[1]
	var yaw:=side*PI/2
	var basis:=Basis(Vector3.UP,yaw)
	var wall:=Transform3D(basis,face)
	var sign_at:=wall*Vector3(0,5.48,0.52)
	var sign_size:=Vector3(13.4,1.62,0.64)
	var space:=AABB(face+Vector3(side*0.94,0,0)-Vector3(0.94,0,11.8),Vector3(1.88,6.4,23.6))
	if not p.nav.clear(space): return
	p.nav.reserve("corner_shop",space)
	p.sockets.append(Sockets.socket(Sockets.Kind.SIGN_SLOT,Transform3D(basis,sign_at),sign_size))
	p.box(sign_at,sign_size,STEEL,"trim",yaw)
	var text:String=h.get("sign",h.title)
	p.sign(sign_at+basis.z*0.42,text,minf(12.1,0.78*text.length()),yaw)
	for k:int in SIDES:
		p.box(sign_at+Vector3.UP*k*0.72,Vector3(13.65,0.12,0.72),paint,"glow",yaw)
	p.tag(h.id+":"+str(c)+"/corner_shop/glass","glass")
	for j in range(-2,3):
		var bay:=wall*Vector3(j*4.58,1.97,0.31)
		p.box(bay,Vector3(4.44,3.54,0.22),STEEL,"trim",yaw)
		p.box(bay+basis.z*0.17,Vector3(4.1,3.12,0.18),"ffcd81" if j==0 else "76b5c3","glass",yaw)
		p.box(bay+basis.z*0.32,Vector3(0.16,3.26,0.29),enamel,"trim",yaw)
		p.box(bay+Vector3.UP*1.01+basis.z*0.33,Vector3(4.22,0.13,0.24),enamel,"trim",yaw)
		if j!=0:
			p.box(bay+Vector3.DOWN*1.54+basis.z*0.22,Vector3(4.4,0.7,0.7),enamel,"trim",yaw)
		var hood:=wall*Vector3(j*4.58,4.14,0.93)
		p.box(hood,Vector3(4.56,0.42,1.84),paint if j%2 else enamel,"trim",yaw)
		p.box(hood+basis.z*0.87+Vector3.DOWN*0.24,Vector3(4.56,0.22,0.14),STEEL,"trim",yaw)

static func _bays(p:RefCounted,h:Dictionary,center:Vector3,size:Vector3,id:String)->void:
	var body:=AABB(center-Vector3(size.x,0,size.z)*0.5,size)
	var nx:=ceili(size.x/8)
	var nz:=ceili(size.z/8)
	var floors:=split_y(body,maxi(1,roundi(size.y/5)))
	var edge:String=h.palette[1]
	var tint:String=h.palette[0]
	var seed_id:int=h.get("window_seed",0)
	# Reuse one footprint on every floor. Skip hollow cells before allocating tags.
	var footprint:=split_x(floors[0],nx)
	var perimeter:Array[Array]=[]
	for i in nx:
		var column:Array[AABB]=split_z(footprint[i],nz)
		for j in nz:
			var inside:=i>0 and i<nx-1 and j>0 and j<nz-1
			if inside and (i!=(nx>>1) or j!=(nz>>1)): continue
			perimeter.append([column[j],"column_%d_%d"%[i,j],j,inside,i])
	for level in floors.size():
		var floor_box:=floors[level]
		var y:=floor_box.get_center().y
		var thick:=floor_box.size.y
		var key:=id+"floor_%d/"%level
		for cell:Array in perimeter:
			var bay:AABB=cell[0]
			bay.position.y=floor_box.position.y
			var name_id:String=key+cell[1]
			var j:int=cell[2]
			var i:int=cell[4]
			p.tag(name_id,"brick",level==0,true)
			if cell[3]:
				p.box(bay.get_center(),Vector3(2,thick,2),STEEL)
				continue
			p.box(bay.get_center(),bay.size,tint)
			if j==0:
				var at:=Vector3(bay.get_center().x,y,body.position.z)
				p.box(at+Vector3(-bay.size.x/2+0.25,0,-0.13),Vector3(0.5,thick,0.45),edge,"trim")
				p.tag(name_id+"/glass","glass")
				if level<=2:
					if level==1:
						if not h.has("corner") and not h.get("custom_crown",false):
							var band:="louvre" if h.get("storefront",true) else "window"
							Panels.stamp(p,at+Vector3(0,-0.72,-0.14),Panels.patterns[band],Vector3((bay.size.x-1.6)/8,0.49,0.39),h.palette)
						continue
					if level==0: at.y=center.y+1.79
					var lit:=(seed_id+i+int(level>0)*nx)%2==0
					recess_window_bay(p,at,bay.size.x-1.75,2.95,h,lit,level>0)
					if level==2 and not h.has("ad") and not h.get("custom_crown",false) and (seed_id+i)%2==0:
						var ornament:String=["flowers","louvre","deco","crest","shutter","signal"][posmod((seed_id>>2)+i,6)]
						if h.get("style","") in ["apartment","shop","rowhouse","chalet","weaver"]:ornament="flowers"
						var mount:=at+Vector3(0,-1.93,-0.32)
						var span:=Vector3(bay.size.x-2.1,0.7,0.68)
						_slot(p,Sockets.Kind.FLOWERBOX_SLOT if ornament=="flowers" else Sockets.Kind.BANNER_SLOT,mount+Vector3.UP*0.35,span)
						Panels.stamp(p,mount,Panels.patterns[ornament],Vector3(span.x/8,0.14,span.z),h.palette)
				else:
					p.box(at+Vector3.FORWARD*0.08,Vector3(bay.size.x-0.8,thick-0.5,0.16),edge,"window")
			elif j==nz-1:
				p.tag(name_id+"/glass","glass")
				p.box(Vector3(bay.get_center().x,y,body.end.z+0.08),Vector3(bay.size.x-0.35,thick-0.7,0.16),tint,"window")
		p.tag(key+"slab","concrete",false,true)
		var depth:=size.z-0.02 if level==0 else size.z+0.46
		p.box(Vector3(center.x,floor_box.end.y-0.18,center.z),Vector3(size.x+0.46,0.36,depth),edge)
		for side:int in SIDES:
			p.tag(key+"side_%d/glass"%side,"glass")
			p.box(center+Vector3(side*(size.x*0.5+0.08),y-center.y,0),Vector3(0.16,thick-0.85,size.z-1),tint,"window")
			p.tag(key+"pilaster_%d"%side,"stone")
			for end:int in SIDES:
				var corner:=Vector3(center.x+side*(size.x/2-0.3),y,center.z+end*(size.z/2-0.25))
				p.box(corner,Vector3(1,thick,1.1),edge,"trim")
				if level<3:
					p.box(corner,Vector3(1.3,0.65,1.4),h.palette[2],"trim")
				if level==0 and h.get("attachment",0)==3:
					p.shape("wedge",corner+Vector3(0,0,end*0.9),Vector3(0.9,thick,1.8),edge,"trim",PI if end>0 else 0)

static func _roof(p:RefCounted,h:Dictionary,at:Vector3,size:Vector3)->void:
	var tile:String=h.palette[2]
	var trim:String=h.palette[1]
	var w:=size.x+0.7
	var d:=size.z+0.7
	_slot(p,Sockets.Kind.ROOF_SLOT,at,Vector3(w,6,d))
	p.box(at+Vector3.UP*0.2,Vector3(w,0.4,d),tile,"trim")
	if p.lod==2:
		# Preserve the roof silhouette across the coarse skyline transition.
		if h.roof in ["hip","mansard","pagoda","gable","sawtooth"]:
			p.box(at+Vector3.UP*2.08,Vector3(w*0.79,3.4,d*0.8),tile,"trim")
		elif h.roof=="dome":
			p.box(at+Vector3.UP*3.1,Vector3(w*0.47,5.5,d*0.47),tile,"trim")
		return
	if h.has("corner") and h.roof=="flat" and not h.get("custom_crown",false):
		for side:int in SIDES:
			p.box(at+Vector3(0,0.89,side*(d*0.5-0.23)),Vector3(w,1.02,0.46),trim,"trim")
			p.box(at+Vector3(side*(w*0.5-0.23),0.89,0),Vector3(0.46,1.02,d-0.92),tile,"trim")
	if p.lod==0:
		for i in int(w/2):
			p.box(at+Vector3(i*2-w*0.5+1,-0.35,-d/2),Vector3(0.56,0.7,0.57),trim,"trim")
	match h.roof:
		"gable","sawtooth":
			var count:=4 if h.roof=="sawtooth" else 2
			for i in count:
				var position:=at+Vector3(0,2.3,d*((i+0.5)/count-0.5))
				p.shape("wedge",position,Vector3(w,3.8,d/count),tile,"trim",PI if count==2 and i else 0)
		"hip","mansard","pagoda":
			for j in 5:
				var shrink:=j*0.11
				if h.roof=="pagoda" and j%2==0: shrink-=0.07
				p.box(at+Vector3.UP*(0.8+j*0.8),Vector3(w*(1-shrink),0.8,d*(1-shrink)),tile if j%2==0 else trim,"trim")
			if h.roof=="mansard":
				for side:int in SIDES:
					var window:=at+Vector3(side*w*0.26,2,-d*0.43)
					p.box(window,Vector3(3.2,3,d*0.16),trim,"trim")
					p.box(window+Vector3.FORWARD*d*0.081,Vector3(2.4,2,0.12),STEEL,"glass")
					p.shape("wedge",window+Vector3.UP*2,Vector3(3.5,1,d*0.18),tile,"trim")
		"crenellated":
			for side:int in SIDES:
				for i in int(w/2):
					p.box(at+Vector3(i*2-w/2+1,1,side*(d/2-0.5)),Vector3(1,1.2,1),trim,"trim")
		"airlock","dome","spire":
			p.shape("cylinder",at+Vector3.UP,Vector3(w*0.6,1.2,d*0.6),trim,"trim")
			p.shape("cone" if h.roof=="spire" else "dome",at+Vector3.UP*4.6,Vector3(w*0.6,6,d*0.6),tile,"trim")
		_:
			if p.lod>0 or h.get("custom_crown",false): return
			var gear:=at+Vector3(-w*0.25,0.4,d*0.22)
			_slot(p,Sockets.Kind.CHIMNEY_SLOT,gear,Vector3(4,4,4))
			for j in int(h.get("clutter",1)):
				p.shape("cylinder",gear+Vector3(j*1.1,1,0),Vector3(0.8,2,0.8),STEEL,"trim")
				p.shape("cylinder",gear+Vector3(j*1.1,2,0),Vector3(1,0.35,1),trim,"trim")
			match h.get("crown",0):
				0:
					for j in 4:
						p.shape("wedge",gear+Vector3(0,0.4,-3-j*1.8),Vector3(5,0.8,1.7),"224578","trim")
				1:
					p.shape("cylinder",gear+Vector3(0,1,-4),Vector3(0.5,2,0.5),STEEL,"trim")
					p.shape("dome",gear+Vector3(0,2,-4),Vector3(3,0.7,3),trim,"trim")
				2:
					p.box(gear+Vector3(0,1,-4),Vector3(4,2,3),STEEL,"trim")
					for j in 6:
						p.box(gear+Vector3(0,2,-5+j*0.4),Vector3(3.7,0.2,0.2),trim,"trim")
