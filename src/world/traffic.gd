extends Node3D
# Each block has a clockwise curb lane. Neighbours supply opposing traffic.
const Kit := preload("res://src/world/kit.gd")
const WHITE := Color("e4e6de")
const BLACK := Color("202735")
const SKY := Color("669ec1")
const PAINT := ["48778e","252836","282b32","8e463a","458e79","edb338","ac3434","c6d6c6","be3d3d","de922a","3184b7","ffba18","758e98"]
const VEHICLE_SCALE := 1.12
const LENGTH := [4.1,6.1,3.8,5.6,5.4,6.3,8.0,9.0,9.0,7.4,10.0,5.5,8.0]
const Elevation := preload("res://src/world/elevation_map.gd")
const Detail := preload("res://src/vehicles/fleet/special.gd")
const FLEET := [0,1,2,3,4,5,6,7,8,9,11,12]
var taken:Dictionary={}
var candidates:Array[Dictionary]=[]
const LEVEL := 13.42
var lights: Array = []
var batches: Array[MultiMesh] = []
var counts := PackedInt32Array()
var player_vehicle:Node3D
var walker:Node3D
var curb_stops:Array[Dictionary]=[]
var dwell:Dictionary={}
var speeds:Dictionary={}
var stalled:Dictionary={}
var nav:=preload("res://foundry/contracts/nav_clearance.gd").new()
var nearby:Array[AABB]=[]
var build_cells:Dictionary={}

func _built_obstacle(box:AABB)->bool:
	if build_cells.is_empty(): return false
	var low:=Vector3i((box.position/Vector3(1,0.4,1)).floor())
	var high:=Vector3i((box.end/Vector3(1,0.4,1)).floor())
	for x in range(low.x,high.x+1):
		for z in range(low.z,high.z+1):
			for y in range(low.y,high.y+1):
				if build_cells.has(Vector3i(x,y,z)): return true
	return false
var lanes:Dictionary={}
var delayed:Dictionary={}
var previous:Dictionary={}
var elapsed := 0.0
var accumulator := 0.0
var circuits: Dictionary = {}
var plastic := ShaderMaterial.new()
var glass := ShaderMaterial.new()

func _batch(k: Kit, capacity: int, pane: Kit = null) -> void:
	var mesh := k._surface.commit()
	mesh.surface_set_material(0,plastic)
	if pane and pane.count:
		pane._surface.commit(mesh)
		mesh.surface_set_material(1,glass)
	# Bake once so promoted vehicles, collision probes and traffic share bounds.
	var id := batches.size()
	if id in FLEET and id!=2:
		var scaled := ArrayMesh.new()
		for surface in mesh.get_surface_count():
			var tool := SurfaceTool.new()
			tool.append_from(mesh,surface,Transform3D.IDENTITY.scaled(Vector3.ONE*VEHICLE_SCALE))
			tool.commit(scaled)
			scaled.surface_set_material(surface,mesh.surface_get_material(surface))
		mesh = scaled
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.use_custom_data=true
	mm.instance_count = capacity
	mm.visible_instance_count = 0
	var node := MultiMeshInstance3D.new()
	node.multimesh = mm
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	batches.append(mm)
	counts.append(0)

func _vehicle(id: int) -> void:
	var k := Kit.new()
	var g := Kit.new()
	if id in [2,7,8,10,13]:
		if id==2: Detail.motorcycle(k,g)
		elif id==13: Detail.barge(k,g)
		else: Detail.coach(k,g,id)
		_batch(k,64,g)
		return
	var tint := Color(PAINT[id])
	var d: float = LENGTH[id] * 0.5
	var w := 1.16 if id in [6,9,12] else 0.99
	var truck := id in [5,6,9,12]

	var floor_y := 0.55
	k.box(Vector3(0,floor_y,0),Vector3(w*2,0.42,d*2),BLACK)
	k.box(Vector3(0,1,0),Vector3(w*1.98,0.64,d*1.96),WHITE if id==1 else tint)
	for side: int in [-1,1]:
		k.box(Vector3(0,0.8,side*d),Vector3(w*1.94,0.19,0.16),Kit.SILVER)
		for end: int in [-1,1]:
			var x := side*w
			var z := end*(d-0.8)
			k.drum(Vector3(x,0.52,z),0.52,0.4,BLACK,Kit.Z,false,-1,10)
			k.drum(Vector3(x+side*0.21,0.52,z),0.29,0.05,Kit.SILVER,Kit.Z,false,-1,8)
			k.box(Vector3(side*w*0.68,1.1,end*d),Vector3(w*0.43,0.23,0.12),Color("fff0b7") if end<0 else Kit.RED,Vector3.ZERO,true)
	var low := -d+0.2 if truck else -d+1.4
	var high := low+2.1 if truck else d-(0.22 if id==0 else 1.0)
	var h := 1.55 if truck else 1.02
	var y := 1.3+h/2
	for s: int in [-1,1]:
		g.box(Vector3(s*w*0.9,y,(low+high)/2),Vector3(0.06,h,high-low),SKY)
		for m in 2:
			k.box(Vector3(s*w*0.91,y,lerpf(low,high,float(m))),Vector3(0.14,h,0.13),tint)
		g.box(Vector3(0,y,low if s<0 else high),Vector3(w*1.78,h,0.08),SKY)
	if id!=4:
		k.box(Vector3(0,y+h/2+0.09,(low+high)/2),Vector3(w*1.97,0.21,high-low+0.18),tint)
	k.box(Vector3(0,y-0.25,low+1.35),Vector3(w*1.45,0.62,0.37),BLACK)
	k.drum(Vector3(-0.4,y,low+0.95),0.26,0.52,Kit.GOLD,Vector3.ZERO,false,-1,8)
	for eye:int in [-1,1]:
		k.box(Vector3(-0.4+eye*0.093,y+0.045,low+0.705),Vector3(0.05,0.062,0.038),BLACK)
	k.drum(Vector3(-0.4,y+0.246,low+0.95),0.275,0.092,BLACK,Vector3.ZERO,false,-1,8)
	if id==12:
		k.drum(Vector3(0,2.25,1.31),1.01,4.32,WHITE,Kit.X+Vector3(0.12,0,0),false,0.69,12)
		# Helical paint follows the tapered barrel and its inclined axle.
		var axle:=Basis.from_euler(Kit.X+Vector3(0.12,0,0))
		for j in 36:
			var a:=j*TAU/12
			var radial:=Vector3(cos(a),0,sin(a))
			var stripe:=Vector3(0,2.25,1.31)+axle*(radial*(1.025-j*0.0089)+Vector3.UP*(j*0.116-2.03))
			k.box(stripe,Vector3(0.07,0.34,0.55),tint,(axle*Basis(Vector3.UP,-a)*Basis(Vector3.RIGHT,-0.23)).get_euler())
		for edge:int in [-1,1]:
			k.box(Vector3(0.74*edge,1.29,1.19),Vector3(0.18,0.22,5),BLACK)
			k.box(Vector3(edge*0.31,1.88,3.8),Vector3(0.09,0.34,1.6),tint,Vector3(0.49,0,0))
		k.box(Vector3(0,1.74,3.73),Vector3(0.68,0.1,1.6),Kit.SILVER,Vector3(0.49,0,0))
		k.drum(Vector3(0.98,2.17,-1.34),0.105,2.33,Kit.SILVER)
		k.drum(Vector3(0.98,3.34,-1.34),0.078,0.025,BLACK)
	elif truck:
		var cargo_h := 1.0 if id==9 else 2.25
		k.box(Vector3(0,1.3+cargo_h/2,(high+d)/2),Vector3(w*2,cargo_h,d-high-0.2),tint)
		for j in 4:
			k.box(Vector3(0,1.3+cargo_h/2,high+0.45+j*(d-high)/4),Vector3(w*2.08,cargo_h,0.12),tint.darkened(0.15))
	if id==11:
		k.box(Vector3(0,2.64,0),Vector3(0.94,0.29,0.48),Kit.GOLD,Vector3.ZERO,true)
		for j in 9:
			for side:int in [-1,1]:
				k.box(Vector3(side*w,1.14,j*0.31-1.24),Vector3(0.08,0.17,0.3),BLACK if j%2 else WHITE)
	if id==1:
		k.box(Vector3(0,0.95,-d-0.13),Vector3(1.34,0.54,0.15),BLACK)
		for s: int in [-1,1]:
			k.box(Vector3(s*0.4,2.64,0),Vector3(0.78,0.28,0.45),Kit.RED if s<0 else Kit.BLUE,Vector3.ZERO,true)
	for s: int in [-1,1]:
		k.drum(Vector3(0.52*s,1.34,-d+0.45),0.21,0.13,tint)
	for s:int in [-1,1]:
		k.box(Vector3(s*(w+0.07),1.64,low+0.19),Vector3(0.27,0.19,0.3),BLACK)
		k.box(Vector3(s*w,0.68,0),Vector3(0.11,0.17,2*d-2.6),Kit.SILVER)
		k.box(Vector3(s*w,1.21,low+1.68),Vector3(0.05,0.11,0.4),Kit.SILVER)
	k.box(Vector3(0,1.02,-d),Vector3(0.84,0.31,0.11),BLACK)
	k.box(Vector3(0,0.97,d),Vector3(0.67,0.23,0.12),WHITE)
	_batch(k,64,g)

func _ready() -> void:
	glass.shader = load("res://src/world/glass.gdshader")
	plastic.shader = load("res://src/world/traffic.gdshader")
	for i in 14:
		_vehicle(i)
	for phase in 3:
		var k := Kit.new()
		k.drum(Vector3(0,2,0),0.14,4,BLACK)
		k.box(Vector3(0,4,0),Vector3(0.76,1.82,0.44),BLACK)
		for j in 3:
			var hue: Color = [Color("42e689"),Kit.GOLD,Kit.RED][j]
			k.drum(Vector3(0,3.45+j*0.55,-0.25),0.21,0.12,hue if phase==j else hue.darkened(0.85),Kit.X,phase==j,-1,8)
		_batch(k,220)
	var dots := Kit.new()
	for side: int in [-1,1]:
		for end: int in [-1,1]:
			dots.box(Vector3(side*0.75,0.9,end*2),Vector3(0.37,0.29,1.5),WHITE if end<0 else Kit.RED,Vector3.ZERO,true)
	_batch(dots,600)

func _put(id: int, pos: Vector3, dir: Vector3) -> void:
	if counts[id]>=batches[id].instance_count:
		return
	batches[id].set_instance_transform(counts[id],Transform3D(Basis.looking_at(dir),pos))
	counts[id]+=1

func _phase(horizontal: bool,junction:Vector3) -> int:
	# Both approaches share the same junction clock. Stagger adjacent blocks.
	var offset:=roundi((junction.x-60)/120)*2+roundi(junction.z/120)*3
	var t := fposmod(elapsed+offset+(0.0 if horizontal else 10.0),20.0)
	return 0 if t<7.5 else (1 if t<9.0 else 2)

func _block(key: Vector2i, origin: Vector3, camera: Vector3, dt: float) -> void:
	var seed_id := key.x*17+key.y*43
	if not circuits.has(key):
		var init := PackedFloat32Array()
		for j in 5:
			init.append(float(j*96+seed_id%96))
		circuits[key]=init
	var cars: PackedFloat32Array = circuits[key]
	for i in 5:
		var u := cars[i]
		var side := floori(u/120.0)
		var t := fmod(u,120.0)
		var fwd: Vector3 = [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD][side]
		var inward := fwd.cross(Vector3.UP)
		var corner := origin+Vector3(60,0,60)-60*(fwd+inward)
		var junction:=corner+fwd*120
		var uid:=1000+key.x*100+key.y*5+i
		var id:int=FLEET[(seed_id+i)%12]
		var pickup:=id in [7,8,11] and key.x!=9 and not (key.y in [6,7,8,9] and key.x in [2,6,8,11])
		var pull:=0.85*(1.0-smoothstep(3,18,absf(t-36))) if pickup else 0.0
		var pos := corner+fwd*(8+t*104/110)+inward*(3+pull)
		if t>110:
			var a := (t-110)*PI/20
			pos = corner+fwd*(112+5*sin(a))+inward*(8-5*cos(a))
			fwd = fwd*cos(a)+inward*sin(a)
		var ahead:=pos+fwd*2
		var behind:=pos-fwd*2
		pos.y+=Elevation.offset(pos.x,pos.z)
		fwd.y=(Elevation.offset(ahead.x,ahead.z)-Elevation.offset(behind.x,behind.z))/4
		var next:=(i+1)%5
		var leader:int=FLEET[(seed_id+next)%12]
		var gap:=fposmod(cars[next]-u,480.0)
		var spacing:float=(LENGTH[id]+LENGTH[leader])*0.62+3.6
		var clear:=maxf(0,gap-spacing)
		var target:=9.4+float(uid%7)*0.63
		if t>95:target=lerpf(target,7.0,smoothstep(95,110,t))
		# Use an inclusive stop line. A car already beyond it clears the turn.
		var line:float=104.0-LENGTH[id]*0.55
		if t<=line+0.001 and _phase(side%2==0,junction)!=0:
			clear=minf(clear,maxf(0,line-t))
		var waiting:=false
		if pickup and t<36.01 and taken.get(uid,-1.0)<=elapsed:
			if t<35.99:
				clear=minf(clear,36-t)
			else:
				var age:float=dwell.get(uid,0.0)+dt
				dwell[uid]=age
				waiting=age<4.0
				if waiting:clear=0
		else:dwell.erase(uid)
		var speed:float=speeds.get(uid,target)
		var wish:=minf(target,sqrt(10.0*clear))
		var v:=move_toward(speed,wish,dt*(3.1 if wish>speed else 6.0))
		var move:=minf(dt*v,clear)
		var permitted:=_car(id,pos,fwd,camera,uid,v<speed or move<dt*2)
		if waiting and permitted:
			var door:=pos+inward*3.5
			door.y=LEVEL+0.16+Elevation.offset(door.x,door.z)
			curb_stops.append({"serial":uid,"door":door,"facing":-inward,"progress":dwell[uid]/4.0,"reach":2.15})
		if not permitted:
			move=0
			v=0
		speeds[uid]=v
		cars[i]=fmod(u+move,480)
	circuits[key]=cars
	for s in 4:
		var fwd: Vector3 = [Vector3.RIGHT,Vector3.BACK,Vector3.LEFT,Vector3.FORWARD][s]
		var inward := fwd.cross(Vector3.UP)
		var start := origin+Vector3(60,0.16,60)-60*(fwd+inward)
		var pole:=start+fwd*110+inward*7.55
		pole.y+=Elevation.offset(pole.x,pole.z)
		_put(14+_phase(s%2==0,start+fwd*120),pole,-fwd)

func _express(camera: Vector3, night: float,dt:float) -> void:
	for lane in 6:
		var sign_x := 1 if lane>=3 else -1
		var fwd := Vector3.RIGHT*sign_x
		for i in 88:
			fwd=Vector3.RIGHT*sign_x
			# Equal time spacing, stretched time in the two toll lanes.
			var uid:=lane*88+i
			var u := fposmod(elapsed*24+lane*205+i*60-delayed.get(uid,0.0),5280)
			var offset := 53*sign_x
			var x := u-0.5*clampf(u-270-offset,0,120)-0.5*clampf(u-1410-offset,0,120)
			var pos := Vector3(960+sign_x*(x-900),37.2,-70+4*lane)
			if u>=1920:
				var v:=u-1920
				if v<780:
					pos=Vector3(960+sign_x*900,37.2,-60-v)
					fwd=Vector3.FORWARD
				elif v<2580:
					pos=Vector3(960+sign_x*(1680-v),37.2,-840)
					pos.z+=Elevation.north_bend(pos.x)
					fwd=Vector3.LEFT*sign_x
					fwd.z=fwd.x*(Elevation.north_bend(pos.x+1)-Elevation.north_bend(pos.x-1))*0.5
					fwd=fwd.normalized()
				else:
					pos=Vector3(960-sign_x*900,37.2,-840+v-2580)
					fwd=Vector3.BACK
				pos+=fwd.cross(Vector3.UP)*(1.5+3*(lane%3))
			if u<1920 and lane in [2,3] and pos.x>180 and pos.x<1740:
				pos.z+=Elevation.skyway_bend(pos.x)
				fwd.z=fwd.x*(Elevation.skyway_bend(pos.x+1)-Elevation.skyway_bend(pos.x-1))*0.5
				fwd=fwd.normalized()
				pos.y+=minf(10,minf(pos.x-180,1740-pos.x)/12)
			var d := pos.distance_squared_to(camera)
			if d<160000:
				if not _car(FLEET[(i+lane*3)%12],pos,fwd,camera,uid,false):
					delayed[uid]=delayed.get(uid,0.0)+dt*24
			elif night>0.05 and d<1690000:
				_put(17,pos,fwd)

func _trains(camera: Vector3) -> void:
	const ARC := PI*10
	const HALF := 1600+2*ARC
	for track in 2:
		var direction := 1 if track==0 else -1
		for train in 4:
			for car in 4:
				var u := fposmod((elapsed*25-11*car)*direction+train*HALF/2+track*325,HALF*2)
				var flip := 1 if u<HALF else -1
				u = fmod(u,HALF)
				var x := 200.0+minf(u,1400)
				var z := clampf(u-1400-ARC,0,200)
				var a := clampf((u-1400)/20,0,PI/2)+clampf((u-1600-ARC)/20,0,PI/2)
				var tangent := Vector3(cos(a),0,sin(a))*flip
				var pos := Vector3(900,39.2,120)+Vector3(x-900+20*sin(a),0,z-100-20*cos(a))*flip
				pos += tangent.cross(Vector3.UP)*direction*2.5
				if pos.distance_squared_to(camera)<160000:
					_put(10,pos,tangent*direction)
					if pos.distance_squared_to(camera)<4900:
						nearby.append(Transform3D(Basis.looking_at(tangent),pos)*batches[10].mesh.get_aabb())

func step(delta: float, camera: Vector3, night: float) -> void:
	accumulator+=delta
	if accumulator<0.03:
		return
	var dt := minf(accumulator,0.12)
	accumulator=0
	elapsed+=dt
	lights.clear()
	curb_stops.clear()
	candidates.clear()
	nearby.clear()
	previous=lanes
	lanes={}
	counts.fill(0)
	plastic.set_shader_parameter("night",night)
	var active: Dictionary = {}
	for x in 15:
		for z in 14:
			var start := Vector3(60+120*x,LEVEL,-840+120*z)
			if (start+Vector3(60,0,60)).distance_squared_to(camera)<160000:
				var key := Vector2i(x,z)
				_block(key,start,camera,dt)
				active[key]=circuits[key]
	circuits=active
	_express(camera,night,dt)
	_local_routes(camera,dt)
	_trains(camera)
	for j in 9:
		var z:=fposmod(elapsed*6+j*186,1680)-840
		var boat:=Vector3(1200+15*sin(z*PI/240),13.2+Elevation.WATER,z)
		if boat.distance_squared_to(camera)<160000:
			_put(13,boat,Vector3(15*PI/240*cos(z*PI/240),0,1))
	for i in batches.size():
		batches[i].visible_instance_count=counts[i]

func _car(id:int,pos:Vector3,fwd:Vector3,camera:Vector3,uid:int,brake:bool) -> bool:
	if taken.get(uid,-1.0)>elapsed: return true
	var pose:=Transform3D(Basis.looking_at(fwd),pos)
	var box:=pose*batches[id].mesh.get_aabb()
	var probe:=box.merge(AABB(box.position+fwd*2.6,box.size)).grow(0.18)
	var nose:=batches[id].mesh.get_aabb().size.z*0.5+3.0
	var stop:=nav.blocked(pos+fwd*nose)
	if not build_cells.is_empty() and pos.distance_squared_to(camera)<10000:
		if _built_obstacle(box): return _blocked(uid,pos,camera)
		stop=stop or _built_obstacle(probe)
	if is_instance_valid(walker) and probe.intersects(AABB(walker.global_position-Vector3(0.35,0,0.35),Vector3(0.7,2.25,0.7))):
		stop=true
	if is_instance_valid(player_vehicle) and player_vehicle.visible:
		var vehicle_box:AABB=player_vehicle.global_transform*player_vehicle.envelope
		stop=stop or probe.intersects(vehicle_box.grow(0.35))
	var bin:=Vector2i(floori(pos.x/16),floori(pos.z/16))
	for x in range(bin.x-1,bin.x+2):
		for z in range(bin.y-1,bin.y+2):
			var key:=Vector2i(x,z)
			for other:Array in previous.get(key,[]):
				if other[0]==uid or not probe.intersects(other[1]):continue
				var ahead:float=fwd.dot(other[1].get_center()-pos)
				if ahead<=0:continue
				# In a crossing conflict, admit the car already nearer the crossing.
				# Stable IDs resolve ties without two cars yielding to each other.
				var toward:float=other[2].dot(pos-other[1].get_center())
				if toward<=0 or ahead>toward+0.2 or (absf(ahead-toward)<=0.2 and uid>other[0]):
					stop=true
			for other:Array in lanes.get(key,[]):
				if box.intersects(other[1]): return _blocked(uid,pos,camera)
	if not lanes.has(bin): lanes[bin]=[]
	lanes[bin].append([uid,box,fwd])
	if stop:
		if _blocked(uid,pos,camera):return true
	else:stalled.erase(uid)
	brake=brake or stop
	var slot:=counts[id]
	_put(id,pos,fwd)
	if counts[id]==slot: return not stop
	batches[id].set_instance_custom_data(slot,Color(1 if brake else 0,0,0,0))
	if pos.distance_squared_to(camera)<2500:
		nearby.append(box)
		var spot:Vector3=pos+fwd*nose
		lights.append(Vector4(spot.x,spot.y+1,spot.z,spot.y))
		candidates.append({"id":id,"slot":slot,"uid":uid,"transform":pose,"box":box})
	return not stop

# Retire distant blocked traffic after sustained obstruction. Its scheduling
# slot advances off-screen while the blockade remains physically respected.
func _blocked(uid:int,pos:Vector3,camera:Vector3)->bool:
	if not stalled.has(uid):stalled[uid]=elapsed
	if elapsed-stalled[uid]<7 or pos.distance_squared_to(camera)<8100:return false
	taken[uid]=elapsed+13.0
	stalled.erase(uid)
	return true

func model(id:int) -> Mesh:
	return batches[id].mesh if id in FLEET else null

func car_count() -> int:
	var total:=0
	for id:int in FLEET: total+=counts[id]
	return total

func promote(at:Vector3) -> Dictionary:
	var best:=36.01
	var found:Dictionary={}
	for candidate in candidates:
		var pose:Transform3D=candidate.transform
		var hull:AABB=candidate.box
		var nearest:=at.clamp(hull.position,hull.end)
		var d:=at.distance_squared_to(nearest)+0.001*at.distance_squared_to(pose.origin)
		if d<best:
			best=d
			found=candidate
	if found.is_empty(): return {}
	taken[found.uid]=elapsed+40
	candidates.erase(found)
	nearby.erase(found.box)
	batches[found.id].set_instance_transform(found.slot,Transform3D(Basis.IDENTITY.scaled(Vector3.ZERO),Vector3.ZERO))
	return {"id":found.id,"transform":found.transform,"mesh":model(found.id)}

# A local circulator climbs the eastbound ramp and descends the next
# ramp via the east cross street. All points use absolute street heights.
func _local_routes(camera:Vector3,dt:float) -> void:
	for x:int in [480]:
		var center:=Vector3(x,13.47,420)
		if camera.distance_squared_to(center)>160000: continue
		for j in 3:
			var a:float=(elapsed-delayed.get(4000+x+j,0.0))*0.49+j*TAU/3
			var pos:=center+Vector3(cos(a),0,sin(a))*15
			if not _car([0,3,11][j],pos,Vector3(-sin(a),0,cos(a)),camera,4000+x+j,false):
				delayed[4000+x+j]=delayed.get(4000+x+j,0.0)+dt
	for j in 9:
		var u:=fposmod(elapsed*10+j*144-delayed.get(5000+j,0.0),1296)
		var pos:=_ramp_point(u)
		if camera.distance_squared_to(pos)>160000: continue
		var dir:=(_ramp_point(fposmod(u+2,1296))-pos).normalized()
		if not _car([0,3,11][j%3],pos,dir,camera,5000+j,false):
			delayed[5000+j]=delayed.get(5000+j,0.0)+dt*10

func _ramp_point(u:float) -> Vector3:
	# Two 594 m traverses with a return via the waterfront street.
	var p:=Vector3.ZERO
	if u<594:
		var z:=-43.5-6.5*smoothstep(84,108,minf(u,594-u))
		var low:=Elevation.offset(1260 if u<297 else 1860,-60)+0.4
		var h:=lerpf(low,24,clampf(minf(u-7,587-u)/84,0,1))
		return Vector3(1263+u,13.2+h,z)
	if u<648:
		p=Vector3(1857,LEVEL,lerpf(-43.5,-3,(u-594)/54))
	elif u<1242:
		p=Vector3(1857-(u-648),LEVEL,-3)
	else:
		p=Vector3(1263,LEVEL,lerpf(-3,-43.5,(u-1242)/54))
	p.y+=Elevation.offset(p.x,p.z)
	return p
