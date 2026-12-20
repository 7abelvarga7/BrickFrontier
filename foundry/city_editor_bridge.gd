extends Node3D

const C:=preload("res://src/core/city_contract.gd")
const Graph:=preload("res://foundry/contracts/structural_graph.gd")
const Delta:=preload("res://foundry/contracts/world_delta.gd")
const Solver:=preload("res://foundry/collapse_solver.gd")
const UNIT_BOX:=AABB(-Vector3.ONE*0.5,Vector3.ONE)
const MAX_REBUILDS_PER_FRAME:=2
signal drop(position:Vector3,material:String)
signal impact(position:Vector3,strength:float)

var events:=preload("res://foundry/contracts/world_events.gd").new()
var nav:=preload("res://foundry/contracts/nav_clearance.gd").new()
var delta:=Delta.new()
var city:Node3D
var _pool:=preload("res://foundry/debris_pool.gd").new()
var _dirty:Dictionary={}
var _jobs:Array=[]
var _cracks:Dictionary={}
var _falling:Array=[]
var _undo:Array=[]
var _redo:Array=[]

func setup(owner_city:Node3D)->void:
	city=owner_city
	add_child(_pool)

func save_data()->Dictionary:
	return delta.save_data()

func load_data(data:Dictionary)->void:
	for item:Dictionary in _falling: item.body.queue_free()
	_falling.clear()
	_jobs.clear()
	_cracks.clear()
	_undo.clear()
	_redo.clear()
	var previous:=delta.chunks
	delta.load_data(data)
	_refresh_nav()
	if city:
		for i:Vector2i in city.active:
			var key:="%d,%d"%[i.x,i.y]
			if previous.has(key) or delta.chunks.has(key): _dirty[i]=true

func _refresh_nav()->void:
	nav.broken.clear()
	for d:Dictionary in delta.chunks.values():
		for xyz:Variant in d.broken_props.values():
			if xyz is Array and xyz.size()==3 and not xyz[0] is Array:
				nav.break_road(Vector3(xyz[0],xyz[1],xyz[2]))

func _record(i:Vector2i)->Dictionary:
	return {"i":i,"data":delta.chunk(i).duplicate(true)}

func _remember(i:Vector2i)->void:
	_undo.append(_record(i))
	if _undo.size()>256: _undo.pop_front()
	_redo.clear()

func _replace(i:Vector2i,data:Dictionary)->void:
	for item:Dictionary in _falling.duplicate():
		if item.i==i:
			item.body.queue_free()
			_falling.erase(item)
	for job:Dictionary in _jobs.duplicate():
		if job.i==i: _jobs.erase(job)
	_cracks.erase(i)
	delta.chunks["%d,%d"%[i.x,i.y]]=data
	_dirty[i]=true
	_refresh_nav()

func _swap(from:Array,to:Array)->bool:
	if from.is_empty(): return false
	var record:Dictionary=from.pop_back()
	to.append(_record(record.i))
	_replace(record.i,record.data)
	return true

func undo()->bool:
	return _swap(_undo,_redo)

func redo()->bool:
	return _swap(_redo,_undo)

func restore_block(i:Vector2i)->bool:
	if not delta.chunks.has("%d,%d"%[i.x,i.y]): return false
	_remember(i)
	_replace(i,Delta.new().chunk(i))
	return true

# Replay local stud cuts against the immutable slab, including its grade.
# Only centers are persisted. Geometry, picks and collider fragments share poses.
func is_paint_strip(t:Transform3D,id:String)->bool:
	return t.basis.y.length()<0.035 and (id.begins_with("road/_") or (id.begins_with("part/trim/") and is_equal_approx(t.basis.y.length(),0.022)))

# Lane dashes and crosswalks have independent IDs. Project the same hole
# into each thin strip so an edit cannot leave an unpickable floating line.
func _clip_markings(p:RefCounted,d:Dictionary,slab:Transform3D,center:Vector2,radius:=2.0)->void:
	var span:=Vector2(slab.basis.x.length(),slab.basis.z.length())
	var top:=slab*Vector3(center.x/span.x-0.5,0.5,center.y/span.y-0.5)
	var tags:Array=p.tags.get("brick",[])
	for j in tags.size():
		var id:String=tags[j][0]
		var t:Transform3D=p.batches.brick[2*j]
		if not is_paint_strip(t,id) or absf(t.origin.y-top.y)>3.0: continue
		var b:=t*UNIT_BOX
		if b.end.x<=top.x-radius or b.position.x>=top.x+radius or b.end.z<=top.z-radius or b.position.z>=top.z+radius: continue
		var local:=t.affine_inverse()*top
		if absf(local.y*t.basis.y.length())>0.08: continue
		var uv:=[(local.x+0.5)*t.basis.x.length(),(local.z+0.5)*t.basis.z.length()]
		if radius==1.0: uv.append_array(_tile_size(t))
		var cuts:Array=d.broken_props.get("cut/"+id,[])
		if not cuts.has(uv): cuts.append(uv)
		d.broken_props["cut/"+id]=cuts

# Slopes stretch local X, but masonry seams stay on the world XZ lattice.
func _tile_size(t:Transform3D)->Array:
	var result:Array=[]
	for axis:Vector3 in [t.basis.x,t.basis.z]:
		result.append(2.0*axis.length()/maxf(Vector2(axis.x,axis.z).length(),0.001))
	return result

func _hole(xy:Array)->Rect2:
	# Two-value records are legacy four-stud craters.
	var size:=Vector2(xy[2],xy[3]) if xy.size()>=4 else Vector2(4,4)
	return Rect2(Vector2(xy[0],xy[1])-size*0.5,size)

func _fragments(t:Transform3D,cuts:Array)->Array[Transform3D]:
	var span:=Vector2(t.basis.x.length(),t.basis.z.length())
	var rects:Array[Rect2]=[Rect2(Vector2.ZERO,span)]
	for xy:Array in cuts:
		var hole:=_hole(xy)
		var next:Array[Rect2]=[]
		for r:Rect2 in rects:
			var cut:=r.intersection(hole)
			if not cut.has_area():
				next.append(r)
				continue
			var a:=cut.position-r.position
			var b:=r.end-cut.end
			if a.x>0.001: next.append(Rect2(r.position,Vector2(a.x,r.size.y)))
			if b.x>0.001: next.append(Rect2(cut.end.x,r.position.y,b.x,r.size.y))
			if a.y>0.001: next.append(Rect2(cut.position.x,r.position.y,cut.size.x,a.y))
			if b.y>0.001: next.append(Rect2(cut.position.x,cut.end.y,cut.size.x,b.y))
		rects=next
	var result:Array[Transform3D]=[]
	for r:Rect2 in rects:
		var center:=r.get_center()/span-Vector2.ONE*0.5
		var basis:=Basis(t.basis.x*r.size.x/span.x,t.basis.y,t.basis.z*r.size.y/span.y)
		result.append(Transform3D(basis,t*Vector3(center.x,0,center.y)))
	return result

# Restore the surviving strips of roads broken before local cuts existed.
func _legacy_cuts(p:RefCounted,d:Dictionary)->void:
	var changed:=false
	for id:String in d.broken_props.keys():
		if not id.begins_with("road/") or "#" in id or not d.removed_cells.has(id): continue
		var point:Array=d.broken_props[id]
		if point.size()!=3: continue
		for batch:String in p.tags:
			for j:int in p.tags[batch].size():
				if p.tags[batch][j][0]!=id: continue
				var t:Transform3D=p.batches[batch][j*2]
				if maxf(t.basis.x.length(),t.basis.z.length())<=6: continue
				var pos:=Vector3(point[0],point[1],point[2])-C.origin(p.index)
				var center:=_cut_center(t,t.affine_inverse()*pos)
				for key:String in d.broken_props.keys():
					if key.begins_with(id+"#"): d.broken_props.erase(key)
				d.broken_props.erase(id)
				d.removed_cells.erase(id)
				d.broken_props[id+"#1"]=point
				d.broken_props["cut/"+id]=[[center.x,center.y]]
				_clip_markings(p,d,t,center)
				changed=true
	if changed: _refresh_nav()

func _cut_center(t:Transform3D,local:Vector3)->Vector2:
	var span:=Vector2(t.basis.x.length(),t.basis.z.length())
	var center:=((Vector2(local.x,local.z)+Vector2.ONE*0.5)*span).round()
	var margin:=span.min(Vector2.ONE*4)*0.5
	return center.clamp(margin,span-margin)

func apply_delta(p:RefCounted)->RefCounted:
	var i:Vector2i=p.index
	if not delta.chunks.has("%d,%d"%[i.x,i.y]): return p
	var d:=delta.chunk(i)
	if p.lod==0: _legacy_cuts(p,d)
	var cracks:Dictionary=_cracks.get(i,{})
	var copy:RefCounted=p.get_script().new(i,p.lod)
	copy.meta=p.meta
	copy.rise=p.rise
	copy.nav=p.nav
	copy.sockets=p.sockets
	for at:Vector3 in p.lights:
		if not d.broken_props.has("light/"+str(at)): copy.lights.append(at)
	for sign_data:Array in p.signs:
		if not d.broken_props.has("sign/"+str(sign_data[0])): copy.signs.append(sign_data)
	copy.slopes=p.slopes.duplicate()
	var solid_cuts:Dictionary={}
	for k:int in p.bounds.size():
		var id:String=p.bound_ids[k]
		if d.broken_props.has("cut/"+id):
			solid_cuts[id]=true
			copy.slopes.erase(id)
			continue
		if d.removed_cells.has(id):
			copy.slopes.erase(id)
			continue
		copy.bounds.append(p.bounds[k])
		copy.bound_ids.append(id)
	for key:String in p.batches:
		var data:Array=p.batches[key]
		var tags:Array=p.tags[key]
		var out:Array=[]
		var kept:Array=[]
		for j in tags.size():
			var tag:Array=tags[j]
			var id:String=tag[0]
			if d.removed_cells.has(id): continue
			if p.lod>0 and tag[1] in ["leaf","wood"] and d.removed_cells.has(id.get_slice("/",0)+"/trunk_root"): continue
			var pose:Transform3D=data[2*j]
			var tint:Color=data[2*j+1]
			if d.painted_cells.has(id):
				tint=Color(Color.from_string(str(d.painted_cells[id]),tint),tint.a)
			if cracks.has(id):
				tint=tint.lerp(Color.ORANGE_RED,0.55)
				pose.origin.x+=0.045
			if d.broken_props.has("cut/"+id):
				for part:Transform3D in _fragments(pose,d.broken_props["cut/"+id]):
					out.append(part)
					out.append(tint)
					kept.append(tag)
					if solid_cuts.has(id):
						var piece:=id+"#"+str(copy.bounds.size())
						copy.bounds.append(part*UNIT_BOX)
						copy.bound_ids.append(piece)
						copy.slopes[piece]=part
				continue
			out.append(pose)
			out.append(tint)
			kept.append(tag)
		if not out.is_empty():
			copy.batches[key]=out
			copy.tags[key]=kept
	if p.lod>0 and copy.tags.has("facade"):
		var rebuilt:Dictionary={}
		var source:RefCounted
		for tag:Array in copy.tags.facade.duplicate():
			var shell:String=tag[0]
			if not shell.ends_with("/shell"): continue
			var prefix:=shell.get_slice("/",0)
			for id:String in d.removed_cells:
				if not id.begins_with(prefix+"/") or rebuilt.has(prefix): continue
				if not source:
					source=p.get_script().new(i,0)
					source.build()
				preload("res://foundry/hlod_baker.gd").rebake(copy,source,prefix,d.removed_cells)
				rebuilt[prefix]=true
	for id:String in d.settled_rubble:
		var r:Array=d.settled_rubble[id]
		if r.size()!=4 or d.removed_cells.has(id): continue
		copy.rise=0.0
		copy.tag(id,"stone",true)
		copy.box(Vector3(r[0],r[1],r[2]),Vector3(r[3],0.55,r[3]),d.painted_cells.get(id,"857e75"))
	copy.rise=p.rise
	return copy

func _parcel(i:Vector2i)->RefCounted:
	if not city or not city.active.has(i): return null
	return city.active[i].parcel

func sample_at(hit:Dictionary)->Color:
	var i:Vector2i=hit.parcel
	var id:String=hit.structural_id
	var p:=_parcel(i)
	if not p: return Color.TRANSPARENT
	var d:Dictionary=delta.chunks.get("%d,%d"%[i.x,i.y],{})
	var cuts:Array=d.get("broken_props",{}).get("cut/"+id,[])
	if not cuts.is_empty():
		# A stale hit in the removed span must not paint or break the survivors.
		var point:Vector3=hit.position-C.origin(i)
		for batch:String in p.tags:
			for j:int in p.tags[batch].size():
				if p.tags[batch][j][0]!=id: continue
				var slab:Transform3D=p.batches[batch][2*j]
				var local:=slab.affine_inverse()*point+Vector3.ONE*0.5
				var uv:=Vector2(local.x*slab.basis.x.length(),local.z*slab.basis.z.length())
				for xy:Array in cuts:
					if xy.size()==2:
						if _hole(xy).has_point(uv): return Color.TRANSPARENT
						continue
					# Half-open world seams also work for reversed local axes.
					var center:=slab*Vector3(xy[0]/slab.basis.x.length()-0.5,0,xy[1]/slab.basis.z.length()-0.5)
					if floori(point.x/2)==floori(center.x/2) and floori(point.z/2)==floori(center.z/2):
						return Color.TRANSPARENT
	elif d.get("removed_cells",{}).has(id): return Color.TRANSPARENT
	if d.get("painted_cells",{}).has(id): return Color.from_string(str(d.painted_cells[id]),Color.TRANSPARENT)
	if d.get("settled_rubble",{}).has(id): return Color("857e75")
	var best:=INF
	var color:=Color.TRANSPARENT
	var pos:Vector3=hit.position-C.origin(i)
	for key:String in p.tags:
		var tags:Array=p.tags[key]
		for k in tags.size():
			if tags[k][0]!=id: continue
			var t:Transform3D=p.batches[key][2*k]
			var box:=t*UNIT_BOX
			var dist:=pos.distance_squared_to(pos.clamp(box.position,box.end))
			if dist<best:
				best=dist
				color=p.batches[key][2*k+1]
	return color

func paint_at(hit:Dictionary,color:Color)->bool:
	var before:=sample_at(hit)
	if before==Color.TRANSPARENT or before.is_equal_approx(color): return false
	_remember(hit.parcel)
	delta.chunk(hit.parcel).painted_cells[hit.structural_id]=color.to_html(false)
	_touch(hit.parcel,hit.structural_id)
	events.brick_painted.emit(hit.cell,color)
	return true

# Materialize only the selected structure, indexing connections by height.
func _graph(p:RefCounted,id:String,d:Dictionary)->Graph:
	var g:=Graph.new()
	var prefix:=id.get_slice("/",0)
	var pane:=id.ends_with("/glass") and "/column_" in id
	var total:=0.0
	var columns:Dictionary={}
	for key:String in p.tags:
		var tags:Array=p.tags[key]
		for j in tags.size():
			var tag:Array=tags[j]
			var name_id:String=tag[0]
			if (prefix=="part" or pane) and name_id!=id: continue
			if name_id.get_slice("/",0)!=prefix: continue
			var t:Transform3D=p.batches[key][j*2]
			if key=="stud": t=t.scaled_local(Vector3(0.6,0.16,0.6))
			var box:=t*UNIT_BOX
			if not g.nodes.has(name_id):
				g.add(name_id,box,0.0,tag[2],tag[3],0.0,tag[1],[])
			var n:Dictionary=g.nodes[name_id]
			n.aabb=n.aabb.merge(box)
			var mass:=maxf(0.01,absf(t.basis.determinant()))
			n.mass+=mass
			total+=mass
			var tint:Color=p.batches[key][j*2+1]
			if d.painted_cells.has(name_id): tint=Color.from_string(str(d.painted_cells[name_id]),tint)
			n.mesh_refs.append([t,tint,key])
	var layers:Dictionary={}
	var tree:=g.nodes.has(prefix+"/trunk_root")
	for name_id:String in g.nodes.keys():
		var n:Dictionary=g.nodes[name_id]
		if n.is_load_bearing:
			var tier:=roundi(n.aabb.position.y)
			columns[tier]=int(columns.get(tier,0))+1
		if d.removed_cells.has(name_id):
			g.remove(name_id)
			continue
		if tree:
			# Crossing foliage does not transfer structural loads.
			if name_id.ends_with("/canopy"):
				var parent:=name_id.trim_suffix("/canopy")
				g.link(name_id,prefix+"/branch" if parent==prefix else parent)
			elif name_id!=prefix+"/trunk_root":
				g.link(name_id,prefix+"/trunk_root")
			continue
		if name_id.ends_with("/glass") and "/column_" in name_id:
			# Window trim hangs on its own bay, never braces adjacent floors.
			g.link(name_id,name_id.trim_suffix("/glass"))
			continue
		var b:AABB=n.aabb.grow(0.16)
		for y in range(floori(b.position.y/4),floori(b.end.y/4)+1):
			if not layers.has(y): layers[y]=[]
			for other:String in layers[y]:
				if b.intersects(g.nodes[other].aabb): g.link(name_id,other)
			layers[y].append(name_id)
	for n:Dictionary in g.nodes.values():
		if n.is_load_bearing:
			n.column_capacity=1.28*total/columns[roundi(n.aabb.position.y)]
	return g

func _carve(hit:Dictionary,d:Dictionary)->bool:
	var i:Vector2i=hit.parcel
	var id:String=hit.structural_id
	var p:=_parcel(i)
	var pos:Vector3=hit.position-C.origin(i)
	for key:String in p.tags:
		var tags:Array=p.tags[key]
		for k in tags.size():
			if tags[k][0]!=id: continue
			var t:Transform3D=p.batches[key][2*k]
			var span:=Vector2(t.basis.x.length(),t.basis.z.length())
			if maxf(span.x,span.y)<=2.001 or t.basis.y.length()>2.4: continue
			if absf(t.basis.y.normalized().y)<0.95: continue
			var road:=key=="road" or id.begins_with("road/road_") or id.begins_with("bridge/bridge_")
			var curb:=id.begins_with("road/curb_")
			var ground:=id.begins_with("part/") and absf(t.origin.y-p.rise)<1.5
			if not (road or curb or ground or id.get_slice("/",0) in ["grass","pad","sidewalk","curb"]): continue
			var local:=t.affine_inverse()*pos
			if not UNIT_BOX.grow(0.002).has_point(local): continue
			var tile:Vector3=(pos/2.0).floor()*2.0+Vector3.ONE
			var uv:=t.affine_inverse()*tile
			var center:=(Vector2(uv.x,uv.z)+Vector2.ONE*0.5)*span
			var record:=[center.x,center.y]+_tile_size(t)
			var cuts:Array=d.broken_props.get("cut/"+id,[])
			if cuts.has(record): return false
			_remember(i)
			cuts.append(record)
			d.broken_props["cut/"+id]=cuts
			_dirty[i]=true
			_clip_markings(p,d,t,center,1.0)
			if road:
				var at:=C.origin(i)+t*Vector3(center.x/span.x-0.5,0.5,center.y/span.y-0.5)
				d.broken_props[id+"#"+str(cuts.size())]=[at.x,at.y,at.z]
				nav.break_road(at)
				events.road_segment_broken.emit(at)
			_pool.burst(hit.position,p.batches[key][2*k+1],12,hit.get("surface",Vector3.UP))
			events.cell_removed.emit(i,id)
			drop.emit(hit.position,tags[k][1])
			return true
	return false

func break_at(hit:Dictionary)->bool:
	if sample_at(hit)==Color.TRANSPARENT: return false
	var d:=delta.chunk(hit.parcel)
	if d.settled_rubble.has(hit.structural_id):
		_remember(hit.parcel)
		d.settled_rubble.erase(hit.structural_id)
		d.painted_cells.erase(hit.structural_id)
		_dirty[hit.parcel]=true
		return true
	if _carve(hit,d): return true
	if d.broken_props.has("cut/"+hit.structural_id):
		return false
	var g:=_graph(_parcel(hit.parcel),hit.structural_id,d)
	if not g.nodes.has(hit.structural_id): return false
	_remember(hit.parcel)
	_cut(hit.parcel,g,hit.structural_id,hit.position)
	return true

func _detach_fixtures(i:Vector2i,box:AABB,d:Dictionary)->void:
	var p:=_parcel(i)
	if not p: return
	var entry:Dictionary=city.active[i]
	var origin:=C.origin(i)
	for point:Vector3 in p.lights:
		if not box.has_point(point): continue
		d.broken_props["light/"+str(point)]=true
		for lamp:Vector4 in entry.lights:
			if Vector3(lamp.x,lamp.y,lamp.z).is_equal_approx(origin+point):
				entry.lights.erase(lamp)
				city.dirty=true
				break
	for sign_data:Array in p.signs:
		var point:Vector3=sign_data[0]
		if not box.has_point(point): continue
		d.broken_props["sign/"+str(point)]=true
		for ad:Array in entry.ads:
			if ad[1].origin.distance_squared_to(origin+point)<0.05:
				entry.ads.erase(ad)
				city.dirty=true
				break
		if entry.lod!=2:
			for child:Node in entry.node.get_children():
				if child is Sprite3D and child.position.distance_squared_to(point)<0.05: child.hide()

func _damage(i:Vector2i,id:String,n:Dictionary,at:Vector3)->void:
	var d:=delta.chunk(i)
	d.removed_cells[id]=true
	_detach_fixtures(i,n.aabb.grow(0.65),d)
	d.painted_cells.erase(id)
	_touch(i,id)
	events.cell_removed.emit(i,id)
	var kind:String=(id+" "+n.material_class).to_lower()
	if n.material_class in ["road","bridge","rail"] and not id.begins_with("road/curb_") and not id.begins_with("road/_"):
		d.broken_props[id]=[at.x,at.y,at.z]
		nav.break_road(at)
		# A single cut can remove a long sloping deck. Close its full span at
		# the correct tier without blocking parallel surface roads below.
		if n.material_class in ["road","bridge","rail"]:
			for ref:Array in n.mesh_refs:
				var t:Transform3D=ref[0]
				var axis:=t.basis.x if t.basis.x.length_squared()>t.basis.z.length_squared() else t.basis.z
				if axis.length()<8.0: continue
				var steps:=ceili(axis.length()/6.0)
				for k in steps+1:
					var point:=C.origin(i)+t.origin+t.basis.y*.5+axis*(float(k)/steps-.5)
					d.broken_props[id+"#"+str(d.broken_props.size())]=[point.x,point.y,point.z]
					nav.break_road(point)
		events.road_segment_broken.emit(at)
	if "trunk" in kind: events.tree_toppled.emit(at)
	if id.begins_with("nova_anchor:"): delta.quest_warning=true
	drop.emit(at,n.material_class)

func _cut(i:Vector2i,g:Graph,id:String,at:Vector3)->void:
	if not g.nodes.has(id) or delta.chunk(i).removed_cells.has(id): return
	_damage(i,id,g.nodes[id],at)
	_pool.burst(at,g.nodes[id].mesh_refs[0][1])
	var s:=Solver.new()
	s.begin(g,id)
	_jobs.append({"i":i,"solver":s})

func _finish(i:Vector2i,s:Solver)->void:
	var d:=delta.chunk(i)
	for ids:Array in s.islands:
		var refs:Array=[]
		var removed:Array=[]
		for id:String in ids:
			if d.removed_cells.has(id): continue
			var n:Dictionary=s.graph.nodes[id]
			_damage(i,id,n,C.origin(i)+n.aabb.get_center())
			refs.append_array(n.mesh_refs)
			removed.append(id)
		if refs.is_empty(): continue
		d.collapsed_clusters[removed[0]]=removed
		events.structure_collapsed.emit(i,removed)
		_spawn(i,refs,Transform3D(Basis.IDENTITY,C.origin(i)),0)
	for id:String in s.stress:
		var ratio:float=s.stress[id]
		if ratio<=1.0 or d.removed_cells.has(id): continue
		if not _cracks.has(i): _cracks[i]={}
		if _cracks[i].has(id): continue
		_cracks[i][id]={"delay":0.15+abs(id.hash()%301)*0.001,"p":_parcel(i)}
		events.structure_damaged.emit(i,id,ratio)
		_touch(i,id)

func _process(dt:float)->void:
	for i:Vector2i in _cracks.keys():
		var cracks:Dictionary=_cracks[i]
		for id:String in cracks.keys():
			var crack:Dictionary=cracks[id]
			crack.delay-=dt
			if crack.delay>0: continue
			cracks.erase(id)
			if not crack.p or delta.chunk(i).removed_cells.has(id): continue
			var g:=_graph(crack.p,id,delta.chunk(i))
			if g.nodes.has(id):
				_cut(i,g,id,C.origin(i)+g.nodes[id].aabb.get_center())
				break
		if cracks.is_empty(): _cracks.erase(i)
	var budget:=Solver.MAX_BFS_VISITS_PER_FRAME
	while not _jobs.is_empty() and budget>0:
		var job:Dictionary=_jobs[0]
		var s:Solver=job.solver
		if s.advance(budget):
			_jobs.pop_front()
			_finish(job.i,s)
		budget-=s.visits
	for k in mini(MAX_REBUILDS_PER_FRAME,_dirty.size()):
		var i:Vector2i=_dirty.keys()[0]
		var touched:Variant=_dirty[i]
		_dirty.erase(i)
		var p:=_parcel(i)
		if not p: continue
		if touched is Dictionary and p.lod==0 and city.active[i].has("rendered"):
			_patch(i,city.active[i],touched)
		else: city._install(p)

func _touch(i:Vector2i,id:String)->void:
	if not _dirty.has(i): _dirty[i]={}
	if _dirty[i] is Dictionary: _dirty[i][id]=true

# The installed arrays retain their slots until streaming or restore. Change
# just the affected instances and unlink their spatial references.
func _patch(i:Vector2i,entry:Dictionary,touched:Dictionary)->void:
	var p:RefCounted=entry.rendered
	var d:=delta.chunk(i)
	var cracks:Dictionary=_cracks.get(i,{})
	var k:=0
	var deleted:Dictionary={}
	for key:String in p.batches:
		var tags:Array=p.tags[key]
		var view:MultiMeshInstance3D=entry.node.get_child(k)
		k+=1
		for j in tags.size():
			var id:String=tags[j][0]
			if not touched.has(id): continue
			var pose:Transform3D=p.batches[key][2*j]
			var tint:Color=p.batches[key][2*j+1]
			if d.removed_cells.has(id):
				deleted[id]=true
				pose.basis=Basis.IDENTITY.scaled(Vector3.ZERO)
			else:
				if d.painted_cells.has(id): tint=Color(Color.from_string(str(d.painted_cells[id]),tint),tint.a)
				if cracks.has(id):
					tint=tint.lerp(Color.ORANGE_RED,0.55)
					pose.origin.x+=0.045
				view.multimesh.set_instance_color(j,tint)
			view.multimesh.set_instance_transform(j,pose)
	if deleted.is_empty(): return
	for j:int in p.bound_ids.size():
		if deleted.has(p.bound_ids[j]):
			var shape:CollisionShape3D=entry.node.get_child(k+j)
			shape.disabled=true
	for key:Vector2i in entry.keys_used:
		var boxes:Array=city.obstacles[key][i]
		for j in range(boxes.size()-1,-1,-1):
			if deleted.has(boxes[j][1]): boxes.remove_at(j)
	for key:Vector2i in entry.pick_keys:
		var picks:Array=city.picks[key]
		for j in range(picks.size()-1,-1,-1):
			if picks[j][2]==i and deleted.has(picks[j][3]): picks.remove_at(j)

# Each island owns one physics body. Bound shape count independently of
# decoration density and retain the original local poses through fracture.
func _spawn(i:Vector2i,refs:Array,frame:Transform3D,depth:int,velocity:=Vector3.ZERO,spin:=Vector3(0.13,0.04,-0.12))->void:
	var box:AABB=refs[0][0]*UNIT_BOX
	for ref:Array in refs: box=box.merge(ref[0]*UNIT_BOX)
	# A building-sized merged body can envelop the player or jam in adjacent lots.
	# Partition along its longest axis before allocating any rigid bodies.
	if box.size[box.size.max_axis_index()]>12 and refs.size()>1 and _falling.size()<Solver.MAX_DYNAMIC_CLUSTERS:
		var axis:=box.size.max_axis_index()
		refs.sort_custom(func(a:Array,b:Array)->bool: return a[0].origin[axis]<b[0].origin[axis])
		var mid:=refs.size()>>1
		_spawn(i,refs.slice(0,mid),frame,depth,velocity,spin)
		_spawn(i,refs.slice(mid),frame,depth,velocity,spin)
		return
	var pivot:=box.get_center()
	if box.size[box.size.max_axis_index()]>12:
		_pool.burst(frame*pivot,refs[0][1])
		return
	if _falling.size()>=Solver.MAX_DYNAMIC_CLUSTERS:
		_pool.burst(frame*pivot,refs[0][1])
		return
	var body:=RigidBody3D.new()
	body.transform=frame*Transform3D(Basis.IDENTITY,pivot)
	var volume:=0.0
	for ref:Array in refs:
		var pose:Transform3D=ref[0]
		volume+=absf(pose.basis.determinant())
	body.mass=clampf(volume,1,5000)
	body.linear_velocity=velocity+spin.cross(body.position-frame.origin) if depth>0 else velocity
	body.contact_monitor=true
	body.max_contacts_reported=4
	body.continuous_cd=true
	body.angular_velocity=spin
	var batches:Dictionary={}
	var hulls:Dictionary={}
	for ref:Array in refs:
		var key:String=ref[2]
		var primitive:=key.get_slice("@",1) if "@" in key else "cube"
		if not batches.has(primitive): batches[primitive]=[]
		batches[primitive].append(ref)
		var t:Transform3D=ref[0]
		var region:=Vector3i((t.origin-pivot).sign())
		var bounds:=t*UNIT_BOX
		hulls[region]=hulls[region].merge(bounds) if hulls.has(region) else bounds
	for b:AABB in hulls.values():
		var child:=CollisionShape3D.new()
		var shape:=BoxShape3D.new()
		shape.size=b.size.max(Vector3.ONE*0.04)
		child.shape=shape
		child.position=b.get_center()-pivot
		body.add_child(child)
	for primitive:String in batches:
		var view:=MultiMeshInstance3D.new()
		var mm:=MultiMesh.new()
		mm.transform_format=MultiMesh.TRANSFORM_3D
		mm.use_colors=true
		mm.mesh=preload("res://foundry/building_kit.gd").mesh(primitive)
		mm.instance_count=batches[primitive].size()
		for j in mm.instance_count:
			var ref:Array=batches[primitive][j]
			var t:Transform3D=ref[0]
			t.origin-=pivot
			mm.set_instance_transform(j,t)
			mm.set_instance_color(j,ref[1])
		view.multimesh=mm
		view.material_override=city.materials.brick
		body.add_child(view)
	add_child(body)
	_falling.append({"i":i,"body":body,"refs":refs,"depth":depth,"pivot":pivot,"speed":0.0,"still":0.0,"age":0.0})

func _physics_process(dt:float)->void:
	for item:Dictionary in _falling.duplicate():
		var body:RigidBody3D=item.body
		item.age+=dt
		var speed:=body.linear_velocity.length()
		if item.speed>5.0 and body.get_contact_count()>0 and speed<item.speed*0.75:
			_pool.burst(body.position,Color("d4b999"),16)
			impact.emit(body.position,item.speed)
			if item.depth<Solver.MAX_FRACTURE_DEPTH and item.refs.size()>=2:
				var refs:Array=item.refs
				var frame:=body.transform*Transform3D(Basis.IDENTITY,-item.pivot)
				_falling.erase(item)
				body.queue_free()
				var mid:=refs.size()>>1
				# Carry the parent's velocity field through a split.
				var spin:=body.angular_velocity
				var velocity:=body.linear_velocity+spin.cross(frame.origin-body.position)
				_spawn(item.i,refs.slice(0,mid),frame,item.depth+1,velocity,spin)
				_spawn(item.i,refs.slice(mid),frame,item.depth+1,velocity,spin)
				continue
		item.speed=speed
		item.still=item.still+dt if body.sleeping or (speed<0.15 and body.angular_velocity.length()<0.15) else 0.0
		if item.still>2.5 or item.age>25.0 or body.position.y< -40:
			if body.position.y>= -40: _settle(item)
			body.queue_free()
			_falling.erase(item)

func _settle(item:Dictionary)->void:
	var count:=0
	var oldest:Dictionary={}
	var owner_key:=""
	for key:String in delta.chunks:
		var d:Dictionary=delta.chunks[key]
		count+=d.settled_rubble.size()
		if oldest.is_empty() and not d.settled_rubble.is_empty():
			oldest=d.settled_rubble
			owner_key=key
	if count>=Solver.MAX_RUBBLE_CHUNKS:
		oldest.erase(oldest.keys()[0])
		_dirty[Vector2i(int(owner_key.get_slice(",",0)),int(owner_key.get_slice(",",1)))]=true
	var body:RigidBody3D=item.body
	var bottom:=INF
	for ref:Array in item.refs:
		var t:Transform3D=ref[0]
		t.origin-=item.pivot
		var box:=body.transform*t*UNIT_BOX
		bottom=minf(bottom,box.position.y)
	var pos:=Vector3(body.position.x,bottom+0.275,body.position.z)-C.origin(item.i)
	var id:="rubble_%s"%str(pos)
	delta.chunk(item.i).settled_rubble[id]=[pos.x,pos.y,pos.z,clampf(sqrt(item.refs.size()),0.65,5)]
	_dirty[item.i]=true
