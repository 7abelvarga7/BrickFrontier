extends Node3D
const C := preload("res://src/core/city_contract.gd")
const Parcel := preload("res://src/world/parcel.gd")
const Elevation:=preload("res://src/world/elevation_map.gd")
const Boards:=preload("res://src/world/signage/boards.gd")
const Kit:=preload("res://foundry/building_kit.gd")
const UNIT:=AABB(-Vector3.ONE*0.5,Vector3.ONE)
var editor:=preload("res://foundry/city_editor_bridge.gd").new()
var crowds:=preload("res://src/npcs/crowd_system.gd").new()
var pending:Dictionary={}
var active:Dictionary={}
var wanted:Dictionary={}
var cache:Dictionary={}
var queue:Array[Vector3i]=[]
var focus:=Vector2(INF,INF)
var stud_mesh:CylinderMesh
var cube:=BoxMesh.new()
var materials:Dictionary={}
var lamps:=preload("res://src/world/city_lights.gd").new()
var traffic:=preload("res://src/world/traffic.gd").new()
var obstacles:Dictionary={}
var sources:Array=[]
var light_origin:=Vector3.INF
var light_clock:=-1.0
var static_count:=0
var dirty:=true
var posters_dirty:=true
var sectors:Dictionary={}
var updates:Dictionary={}
var posters:Dictionary={}

func _batch_posters() -> void:
	var groups:Dictionary={}
	for entry:Dictionary in active.values():
		for ad:Array in entry.ads:
			if not groups.has(ad[0]): groups[ad[0]]=[]
			groups[ad[0]].append(ad[1])
	for mat:Material in posters:
		if not groups.has(mat): posters[mat].hide()
	for mat:Material in groups:
		if not posters.has(mat):
			var surface:=MultiMeshInstance3D.new()
			surface.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			surface.material_override=mat
			var instances:=MultiMesh.new()
			instances.transform_format=MultiMesh.TRANSFORM_3D
			instances.mesh=QuadMesh.new()
			surface.multimesh=instances
			add_child(surface)
			posters[mat]=surface
		var view:MultiMeshInstance3D=posters[mat]
		view.show()
		var mm:=view.multimesh
		var list:Array=groups[mat]
		if mm.instance_count<list.size(): mm.instance_count=list.size()+16
		mm.visible_instance_count=list.size()
		for j in list.size(): mm.set_instance_transform(j,list[j])


func _refresh_sectors() -> void:
	for sector:Vector2i in updates:
		var data:Array=[]
		for x in 4:
			for z in 4:
				var i:=sector*4+Vector2i(x,z)
				if not active.has(i) or active[i].lod!=2: continue
				var batch:Array=active[i].far
				for j in range(0,batch.size(),2):
					var t:Transform3D=batch[j]
					t.origin+=C.origin(i)
					data.append(t)
					data.append(batch[j+1])
		if data.is_empty():
			if sectors.has(sector):
				sectors[sector].queue_free()
				sectors.erase(sector)
			continue
		if not sectors.has(sector):
			var m:=MultiMeshInstance3D.new()
			m.multimesh=MultiMesh.new()
			m.multimesh.transform_format=MultiMesh.TRANSFORM_3D
			m.multimesh.use_colors=true
			m.multimesh.mesh=cube
			m.material_override=materials.facade
			m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(m)
			sectors[sector]=m
		var mm:MultiMesh=sectors[sector].multimesh
		var count:=data.size()>>1
		if count>mm.instance_count: mm.instance_count=ceili(count/128.0)*128
		mm.visible_instance_count=count
		for j in count:
			mm.set_instance_transform(j,data[2*j])
			mm.set_instance_color(j,data[2*j+1])
	updates.clear()


func _ready() -> void:
	add_child(editor)
	editor.setup(self)
	traffic.nav=editor.nav
	add_child(lamps)
	add_child(traffic)
	crowds.traffic=traffic
	crowds.parcels=active
	add_child(crowds)
	var brick:=ShaderMaterial.new()
	brick.shader=preload("res://src/world/masonry.gdshader")
	var studs:=CylinderMesh.new()
	studs.top_radius=0.29
	studs.bottom_radius=0.30
	studs.height=0.16
	studs.radial_segments=10
	studs.rings=0
	stud_mesh=studs
	materials.brick=brick
	var glow:=ShaderMaterial.new()
	glow.shader=preload("res://src/world/glow.gdshader")
	materials.glow=glow
	for k:String in ["glass","facade"]:
		var m:=ShaderMaterial.new()
		m.shader=load("res://src/world/"+k+".gdshader")
		materials[k]=m
	materials.window=materials.facade
	materials.stone=brick
	materials.road=brick
	preload("res://foundry/atlas_foundry.gd").bind_city(materials)
	var water:=ShaderMaterial.new()
	water.shader=preload("res://src/shaders/water.gdshader")
	water.set_shader_parameter("river",true)
	var plane:=PlaneMesh.new()
	plane.size=Vector2(120,120)
	plane.subdivide_width=29
	plane.subdivide_depth=29
	plane.material=water
	for row in C.COUNT.y:
		var reach:=MeshInstance3D.new()
		reach.mesh=plane
		reach.position=C.origin(Vector2i(9,row))+Vector3(60,Elevation.WATER,60)
		reach.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(reach)

func _plan(at:Vector2) -> void:
	focus=at
	queue.clear()
	wanted.clear()
	var priorities:Dictionary={}
	for x in C.COUNT.x:
		for z in C.COUNT.y:
			var i:=Vector2i(x,z)
			var pos:=C.origin(i)
			var d:=(at-Vector2(pos.x+60,pos.z+60)).length()
			if d>1585: continue
			var level:=0 if d<240 else (1 if d<510 else 2)
			wanted[i]=level
			if active.has(i) and active[i].lod==level: continue
			var key:=Vector3i(x,z,level)
			priorities[key]=d
			queue.append(key)
	queue.sort_custom(func(a:Vector3i,b:Vector3i)->bool:return priorities[a]<priorities[b])
	for i:Vector2i in active.keys():
		if not wanted.has(i): _drop(i)

func _drop(i:Vector2i) -> void:
	var entry:Dictionary=active[i]
	for key:Vector2i in entry.keys_used:
		obstacles[key].erase(i)
		if obstacles[key].is_empty(): obstacles.erase(key)
	for key:Vector2i in entry.pick_keys:
		picks[key]=picks[key].filter(func(item:Array)->bool: return item[2]!=i)
		if picks[key].is_empty(): picks.erase(key)
	if entry.lod==2: updates[i/4]=true
	if not entry.ads.is_empty(): posters_dirty=true
	if not entry.lights.is_empty(): dirty=true
	if is_instance_valid(entry.node): entry.node.queue_free()
	active.erase(i)
	editor.events.chunk_unloaded.emit(i)

func blocked(cell:Vector3i) -> bool:
	var key:=Vector2i(cell.x>>3,cell.z>>3)
	if not obstacles.has(key): return false
	var p:=(Vector3(cell)+Vector3.ONE*0.5)*C.Grid.UNIT
	for list:Array in obstacles[key].values():
		for item:Array in list:
			var b:AABB=item[0]
			if b.has_point(p) and (item.size()==2 or UNIT.has_point(item[2]*p)): return true
	return false

# Trace rendered trim as well as solid bays. Restrict exact oriented-box
# tests to the bins crossed by the short build ray.
func pick_ray(origin:Vector3,dir:Vector3,reach:float)->Dictionary:
	var result:Dictionary={}
	var finish:=origin+dir*reach
	var low:=(origin.min(finish)/8).floor()
	var high:=(origin.max(finish)/8).floor()
	for x in range(int(low.x),int(high.x)+1):
		for z in range(int(low.z),int(high.z)+1):
			for item:Array in picks.get(Vector2i(x,z),[]):
				var bounds:AABB=item[0]
				if bounds.intersects_segment(origin,finish)==null: continue
				var inverse:Transform3D=item[1]
				var local:=inverse*origin
				var point:Variant=UNIT.intersects_segment(local,inverse*finish)
				if point==null: continue
				var hit:Vector3=inverse.affine_inverse()*point
				var distance:=origin.distance_to(hit)
				if distance>=reach: continue
				var face:=Vector3.ZERO
				var axis:int=point.abs().max_axis_index()
				# At a shared edge choose the face crossed by the ray.
				var travel:Vector3=(inverse.basis*dir).abs()
				for k in 3:
					if absf(point[k])>=0.4999 and travel[k]>travel[axis]: axis=k
				face[axis]=signf(point[axis])
				var surface:=(inverse.basis.transposed()*face).normalized()
				axis=surface.abs().max_axis_index()
				var normal:=Vector3i.ZERO
				normal[axis]=1 if surface[axis]>0 else -1
				var cell:=C.Grid.plate_at(hit-surface*0.001)
				var contact:={"parcel":item[2],"structural_id":item[3],"position":hit,"cell":cell,"normal":normal,"surface":surface}
				# A fragment edge can still intersect a ray on the removed tile's seam.
				if axis==1 and (absf(point.x)>0.49999 or absf(point.z)>0.49999):
					var damage:Dictionary=editor.delta.chunks.get("%d,%d"%[item[2].x,item[2].y],{})
					if damage.get("broken_props",{}).has("cut/"+item[3]) and editor.sample_at(contact)==Color.TRANSPARENT: continue
				result=contact
				reach=distance
				finish=hit
	return result

var picks:Dictionary={}
func _index_pick(t:Transform3D,i:Vector2i,id:String,entry:Dictionary)->void:
	t.origin+=C.origin(i)
	if is_zero_approx(t.basis.determinant()): return
	var b:=t*UNIT
	var item:=[b,t.affine_inverse(),i,id]
	for x in range(floori(b.position.x/8),floori(b.end.x/8)+1):
		for z in range(floori(b.position.z/8),floori(b.end.z/8)+1):
			var key:=Vector2i(x,z)
			if not picks.has(key): picks[key]=[]
			picks[key].append(item)
			entry.pick_keys[key]=true

func _install(p:Parcel) -> void:
	var i:=p.index
	if wanted.get(i,-1)!=p.lod: return
	if active.has(i): _drop(i)
	var node:=StaticBody3D.new()
	node.position=C.origin(i)
	var entry:Dictionary={"parcel":p,"pick_keys":{},"node":node,"lod":p.lod,"lights":[],"keys_used":[],"ads":[]}
	active[i]=entry
	p=editor.apply_delta(p) as Parcel
	entry.rendered=p
	if not p.lights.is_empty() and p.lod!=2: dirty=true
	for s:Array in p.signs:
		if s[2]>=20 or s[1].begins_with("DAILY NEWS"):
			var ad:=Boards.panel(node.position,s,p.lod)
			if not ad.is_empty(): entry.ads.append(ad)
	if not entry.ads.is_empty(): posters_dirty=true
	if p.lod==2:
		node.free()
		entry.far=p.batches.get("facade",[])
		editor.events.chunk_loaded.emit(i)
		updates[i/4]=true
		return
	add_child(node)
	for v:Vector3 in p.lights:
		var pos:=node.position+v
		var h:=C.START.y+Elevation.sample_height(pos.x,pos.z)+0.06
		entry.lights.append(Vector4(pos.x,pos.y,pos.z,h))
	for batch:String in p.batches:
		var kind:=batch.get_slice("@",0)
		var data:Array=p.batches[batch]
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=stud_mesh if kind=="stud" else Kit.mesh(batch.get_slice("@",1) if batch.contains("@") else "cube")
		mm.instance_count=data.size()>>1
		for j in mm.instance_count:
			mm.set_instance_transform(j,data[2*j])
			mm.set_instance_color(j,data[2*j+1])
			if p.lod==0:
				var pose:Transform3D=data[2*j]
				var id:String=p.tags[batch][j][0]
				if kind=="brick" and editor.is_paint_strip(pose,id): continue
				if kind=="stud": pose=pose.scaled_local(Vector3(0.60,0.16,0.60))
				_index_pick(pose,i,id,entry)
		var mesh:=MultiMeshInstance3D.new()
		mesh.multimesh=mm
		if kind=="stud": mesh.visibility_range_end=110
		mesh.material_override=materials.get(kind,materials.brick)
		if p.lod!=0 or kind=="glass": mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.add_child(mesh)
	for n in p.bounds.size():
		var b:=p.bounds[n]
		var id:String=p.bound_ids[n]
		var collider:=CollisionShape3D.new()
		collider.position=b.get_center()
		b.position+=node.position
		var item:=[b,id]
		if p.slopes.has(id):
			var t:Transform3D=p.slopes[id]
			var shape:=ConvexPolygonShape3D.new()
			var points:=PackedVector3Array()
			for j in 8: points.append(t.basis*UNIT.get_endpoint(j))
			shape.points=points
			collider.shape=shape
			t.origin+=node.position
			item.append(t.affine_inverse())
		else:
			var shape:=BoxShape3D.new()
			shape.size=b.size
			collider.shape=shape
		node.add_child(collider)
		for x in range(floori(b.position.x/8),floori(b.end.x/8)+1):
			for z in range(floori(b.position.z/8),floori(b.end.z/8)+1):
				var key:=Vector2i(x,z)
				if not obstacles.has(key): obstacles[key]={}
				if not obstacles[key].has(i):
					obstacles[key][i]=[]
					entry.keys_used.append(key)
				obstacles[key][i].append(item)
	for s:Array in p.signs:
		if s[2]>=20 or s[1].begins_with("DAILY NEWS"): continue
		var label:=Boards.plate(s[1],s[2],0.49 if s[1] in ["NEWS","CITY BUS"] else 1.18)
		label.position=s[0]+Basis(Vector3.UP,s[3]).z*0.18
		label.rotation.y=s[3]
		label.visibility_range_end=145
		node.add_child(label)
	editor.events.chunk_loaded.emit(i)

func step(dt:float,at:Vector3,night:float,port_lights:Array) -> void:
	var point:=Vector2(at.x,at.z)
	if focus.distance_to(point)>24: _plan(point)
	var budget:=Time.get_ticks_usec()+2400
	for key:Vector3i in pending.keys():
		var job:Dictionary=pending[key]
		if not WorkerThreadPool.is_task_completed(job.id): continue
		WorkerThreadPool.wait_for_task_completion(job.id)
		pending.erase(key)
		cache[key]=job.data
		if cache.size()>36: cache.erase(cache.keys()[0])
		_install(job.data)
		if Time.get_ticks_usec()>budget: break
	while pending.size()<4 and not queue.is_empty() and Time.get_ticks_usec()<budget:
		var key:Vector3i=queue.pop_front()
		if pending.has(key): continue
		var i:=Vector2i(key.x,key.y)
		if active.has(i) and active[i].lod==key.z: continue
		if cache.has(key):
			var saved:Parcel=cache[key]
			cache.erase(key)
			cache[key]=saved
			_install(saved)
		else:
			var p:=Parcel.new(i,key.z)
			pending[key]={"data":p,"id":WorkerThreadPool.add_task(p.build)}
	if not updates.is_empty(): _refresh_sectors()
	if posters_dirty:
		_batch_posters()
		posters_dirty=false
	materials.glow.set_shader_parameter("night",night)
	materials.facade.set_shader_parameter("night",night)
	traffic.step(dt,at,night)
	crowds.step(dt,at,night)
	if night<=0.001:
		lamps.visible=false
		light_clock=-1.0
	elif dirty or light_clock!=traffic.elapsed or light_origin.distance_squared_to(at)>256:
		# Static sources only need a fresh shortlist every 16 metres. The
		# margin keeps every in-range lamp available through the next refresh.
		if dirty or light_origin.distance_squared_to(at)>256:
			light_origin=at
			sources.clear()
			sources.append_array(port_lights)
			var reach:=lamps.REACH+16.0
			for entry:Dictionary in active.values():
				for light:Vector4 in entry.lights:
					if at.distance_squared_to(Vector3(light.x,light.y,light.z))<=reach*reach:
						sources.append(light)
			static_count=sources.size()
			dirty=false
		sources.resize(static_count)
		sources.append_array(traffic.lights)
		lamps.step(at,night,sources)
		light_clock=traffic.elapsed
	else:
		lamps.material.set_shader_parameter("night",night)

func _exit_tree() -> void:
	for job:Dictionary in pending.values(): WorkerThreadPool.wait_for_task_completion(job.id)
