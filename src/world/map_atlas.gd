extends RefCounted

const Plan:=preload("res://world/bricksburg_plan.gd")
const Terrain:=preload("res://src/world/terrain.gd")
const Stream:=preload("res://src/world/stream.gd")
const ORIGIN:=Vector2(-240,-864)
const DIM:=Vector2i(528,432)
const TILE:=12
const PIXEL:=4
const SEA:=Color("22668d")
const LAND:=[Color("6fa761"),Color("9495b3"),Color("c46238"),Color("7d6eb9")]
const DISTRICTS:=[Color("77a5b7"),Color("d4b989"),Color("bb876e"),Color("799d75"),Color("ae7859"),Color("4b9961"),Color("63647e"),Color("68a994")]
const PADS:=[Vector2(0,15.5),Vector2(906,7),Vector2(540,480),Vector2(1260,480),Vector2(780,-480)]
const LABELS:=["Cape Space","Downtown","Midtown","Old Town","Hillside"]
var tier:=1
var revision:=0
var waypoint:=Vector2.INF
var elapsed:=0.0
var explored:Dictionary={}
var discovered:Dictionary={}
var marks:Dictionary={}
var planet:=0
var image:=Image.create(DIM.x,DIM.y,false,Image.FORMAT_RGBA8)
var texture:=ImageTexture.create_from_image(image)
var world:Stream
var city:Node3D
var sample:=Terrain.new(Vector2i.ZERO)
var _queue:Array[Vector2i]=[]
var _urgent:Dictionary={}
var _previous:=Vector2i.MAX
var _waypoints:Dictionary={}
var rings:Array[Dictionary]=[]
var cars:=PackedVector2Array()
var trains:=PackedVector2Array()
var veins:=PackedVector2Array()

func setup(stream:Stream,metro:Node3D=null)->void:
	world=stream
	city=metro
	planet=stream.planet
	sample.planet=planet
	sample.generation=stream.generation
	waypoint=_waypoints.get(planet,Vector2.INF)
	veins.clear()
	for cell:Vector2i in Terrain.fuel_sites(planet):veins.append(Vector2(cell))
	cars.clear()
	trains.clear()
	rings.clear()
	_reset()

func _reset()->void:
	image.fill(Color("1d3952"))
	_previous=Vector2i.MAX
	_urgent.clear()
	_queue.clear()
	for z in DIM.y/TILE:
		for x in DIM.x/TILE:
			var key:=Vector2i(x,z)
			if planet==0 or x<11 and z in range(13,23):_queue.append(key)

func _key(point:Vector2)->Vector2i:
	return Vector2i(((point-ORIGIN)/(PIXEL*TILE)).floor())

func mark_edit(point:Vector2,color:=Color.ORANGE)->void:
	if not Rect2(ORIGIN,Vector2(DIM*PIXEL)).has_point(point):return
	var key:=_key(point)
	var id:=Vector3i(key.x,key.y,planet)
	if not marks.has(id):marks[id]={}
	marks[id][Vector2i((point-ORIGIN)/PIXEL)]=color
	_urgent[key]=true

func set_waypoint(point:Vector2)->void:
	waypoint=point
	_waypoints[planet]=point

func save()->Dictionary:
	return {"time":elapsed,"tier":tier,"explored":explored,"pads":discovered,"marks":marks,"waypoints":_waypoints,"planet":planet,"point":waypoint}

func restore(data:Dictionary)->void:
	elapsed=data.get("time",0.0)
	tier=clampi(data.get("tier",1),1,4)
	explored=data.get("explored",{})
	discovered=data.get("pads",{})
	marks=data.get("marks",{})
	_waypoints=data.get("waypoints",{})
	planet=data.get("planet",0)
	set_waypoint(data.get("point",Vector2.INF))
	_reset()

func step(dt:float,pos:Vector3,relays:=0,completed:=0)->void:
	var point:=Vector2(pos.x,pos.z)
	elapsed+=dt
	var sector:=Vector2i((point/120.0).floor())
	explored[Vector3i(sector.x,sector.y,planet)]=true
	var score:=elapsed+25*explored.size()+90*(relays+completed)
	var target:=1+int(score>=90)+int(score>=240)+int(score>=480)
	if target>tier:
		tier=target
		_reset()
	if planet==0:
		for i in PADS.size():
			if point.distance_squared_to(PADS[i])<48*48:discovered[i]=true
	var key:=_key(point)
	if key!=_previous:
		_previous=key
		for radius in 3:
			for z in range(-radius,radius+1):
				for x in range(-radius,radius+1):
					_urgent[key+Vector2i(x,z)]=true
	var changed:=false
	for n in 2:
		var tile:Vector2i
		if not _urgent.is_empty():
			tile=_urgent.keys()[0]
			_urgent.erase(tile)
		elif not _queue.is_empty():tile=_queue.pop_front()
		else:break
		if not Rect2i(Vector2i.ZERO,DIM/TILE).has_point(tile):continue
		_bake(tile)
		revision+=1
		changed=true
	if changed:texture.update(image)

func _bake(tile:Vector2i)->void:
	var start:=tile*TILE
	var id:=Vector3i(tile.x,tile.y,planet)
	for y in TILE:
		for x in TILE:
			var pixel:=start+Vector2i(x,y)
			var p:=ORIGIN+Vector2(pixel)*PIXEL+Vector2(2,2)
			var i:=Plan.index_at(p.x,p.y)
			var sector:=Vector2i((p/120).floor())
			var visible:=tier>=3 or explored.has(Vector3i(sector.x,sector.y,planet))
			var color:Color=LAND[planet]
			if planet==0 and Plan.GRID.has_point(i):
				if tier>=2:
					var d:=Plan.district(i)
					color=DISTRICTS[d]
					var local:=p-Vector2(Plan.CITY.position+i*120)
					var road:=minf(absf(local.x-60),absf(local.y-60))
					if i.x==9 and absf(p.x-Plan.channel_center(p.y))<Plan.channel_radius(p.y):color=SEA
					if maxf(absf(local.x-60),absf(local.y-60))>=54 and (i.x!=9 or tier>=3 or road<54):color=Color("36445c")
					elif i.y==6 and absf(local.y-60)<12:color=Color("f1ac55")
					elif tier>=3 and d not in [5,6] and road>8 and road<42:color=color.lightened(0.13+float((i.x+i.y)%3)*0.07)
					var axis:=(p-Vector2(900,120)).abs()-Vector2(700,100)
					if absf(axis.max(Vector2.ZERO).length()+minf(maxf(axis.x,axis.y),0.0)-20)<3.5:color=Color("f9a678")
					if tier>=3 and is_instance_valid(city) and city.editor.delta.chunks.has("%d,%d"%[i.x,i.y]) and road<4:color=Color("d87b52")
			else:
				var h:=sample._height(int(p.x),int(p.y))
				if h<Terrain.SEA and planet==0:color=SEA
				else:color=color.lightened(clampf((h-9)*0.018,0,0.36))
			if tier>=3 and world:
				var anchor:Vector3i=Vector3i(int(p.x),0,int(p.y))
				var page:Vector2i=Stream.Grid.page_at(Vector2i(anchor.x,anchor.z))
				if world._pages.has(page):
					var terrain:Terrain=world._pages[page].terrain
					anchor.y=mini(terrain.top,Stream.Grid.LAYERS-1)
					while anchor.y>0 and terrain.sample(anchor)==0:anchor.y-=1
					if anchor.y>0 and not (planet==0 and Plan.GRID.has_point(i)):
						color=Terrain.Ink.COLORS[terrain.sample(anchor)]
			if not visible or tier==1 and p.length()>80:color=color.lerp(Color("233951"),0.77)
			image.set_pixelv(pixel,color)
	if tier>=3 and world:
		_roofs(start)
		var page:=Stream.Grid.page_at(Vector2i(ORIGIN)+start*PIXEL)
		for a:Vector3i in world._part_index.get(page,{}):
			if world.parts.has(a):
				var pixel:=Vector2i((Vector2(a.x,a.z)-ORIGIN)/PIXEL)
				if Rect2i(start,Vector2i.ONE*TILE).has_point(pixel):
					var index:int=world.parts[a].color
					if index>=0 and index<Terrain.Ink.COLORS.size():image.set_pixelv(pixel,Terrain.Ink.COLORS[index])
	if tier>=3:
		for pixel:Vector2i in marks.get(id,{}):image.set_pixelv(pixel,marks[id][pixel])

func track(rail:Node3D)->void:
	if tier<4:return
	cars.clear()
	trains.clear()
	if is_instance_valid(city):
		for ride:Array in city.traffic.drivers:
			var t:Transform3D=ride[1]
			cars.append(Vector2(t.origin.x,t.origin.z))
	if rail.visible:
		for car:Node3D in rail.vehicles:trains.append(Vector2(car.position.x,car.position.z))

func radar(canvas:Control,at:Vector2,point:Vector2,heading:float)->void:
	var vertices:=PackedVector2Array()
	var uv:=PackedVector2Array()
	for i in 64:
		var ray:=Vector2.RIGHT.rotated(TAU*i/64.0)*98
		vertices.append(at+ray)
		uv.append((point+ray.rotated(heading)-ORIGIN)/Vector2(DIM*PIXEL))
	canvas.draw_polygon(vertices,PackedColorArray([Color.WHITE]),uv,texture)
	if waypoint.is_finite():canvas.draw_circle(at+(waypoint-point).rotated(-heading).limit_length(90),6,Color("ff619d"))
	for ring:Dictionary in rings:
		var offset:Vector2=(ring.center-point).rotated(-heading)
		var radius:=float(ring.radius)
		if offset.length()>98+radius:continue
		for j in 40:
			var p:=offset+Vector2.RIGHT.rotated(TAU*j/40)*radius
			if p.length()<96:canvas.draw_circle(at+p,1.8,Color("ffdc6b"))
	if tier>=4:
		for dots:PackedVector2Array in [cars,trains,veins]:
			for dot:Vector2 in dots:
				var d:=dot-point
				if d.length_squared()<90*90:canvas.draw_circle(at+d.rotated(-heading),3,Color("47e7ff") if dots==veins else Color.WHITE)

func _roofs(start:Vector2i)->void:
	if not is_instance_valid(city):return
	var low:=ORIGIN+Vector2(start*PIXEL)
	var high:=low+Vector2.ONE*(TILE*PIXEL-1)
	var first:=Plan.index_at(low.x,low.y)
	var last:=Plan.index_at(high.x,high.y)
	for z in range(first.y,last.y+1):
		for x in range(first.x,last.x+1):
			var i:=Vector2i(x,z)
			if not city.active.has(i):continue
			var parcel:RefCounted=city.active[i].rendered
			var root:=Vector2(Plan.CITY.position+i*120)
			var heights:Dictionary={}
			for name:String in parcel.batches:
				if name.get_slice("@",0) not in ["facade","brick"]:continue
				var data:Array=parcel.batches[name]
				var stride:=2*maxi(1,ceili(data.size()/192.0))
				for n in range(0,data.size(),stride):
					var pose:Transform3D=data[n]
					var span:=pose.basis.get_scale()
					if minf(span.x,span.z)<3:continue
					var center:=root+Vector2(pose.origin.x,pose.origin.z)
					var box:=Rect2(center-Vector2(span.x,span.z)*0.5,Vector2(span.x,span.z))
					if not box.intersects(Rect2(low,high-low)):continue
					var a:=Vector2i((box.position.max(low)-ORIGIN)/PIXEL)
					var b:=Vector2i((box.end.min(high)-ORIGIN)/PIXEL)
					for py in range(a.y,b.y+1):
						for px in range(a.x,b.x+1):
							var pixel:=Vector2i(px,py)
							var top:=pose.origin.y+span.y*0.5
							if top<=float(heights.get(pixel,-INF)):continue
							heights[pixel]=top
							var tint:Color=data[n+1]
							tint.a=1
							image.set_pixelv(pixel,tint)
