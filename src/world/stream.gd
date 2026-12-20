extends Node3D

const Grid := preload("res://src/core/grid.gd")
const Job := preload("res://src/world/mesh_job.gd")
const Terrain := preload("res://src/world/terrain.gd")
const Studs := preload("res://src/world/studs.gd")
const Plastic := preload("res://src/shaders/abs.gdshader")
const Catalog := preload("res://src/core/brick_catalog.gd")
const Coords := preload("res://src/core/grid_coords.gd")
const Generator := preload("res://src/world/settlements/generator.gd")
const Mesher := preload("res://src/world/chunk_mesher.gd")
const Bus := preload("res://src/core/event_bus.gd")
var bus: Bus
var generation := 2
var landmark_protected := false
var routes: Array = []
var sites: Array[Dictionary] = []
var _removed: Dictionary = {}
var _revision := 0
var _site_ready := false
var site_audit: Dictionary = {}
static var _cache: Dictionary = {}

const MAX_WORKERS := 3

class Page extends MeshInstance3D:
	var terrain: Terrain
	var studs: Dictionary

var radius := Grid.RADIUS
var stud_end := 20.0
var _focus := Vector2i.MAX
var _eye := Vector2i.MAX
var _camera_height := 0
var _part_index: Dictionary = {}
var _pages: Dictionary = {}
var _edits: Dictionary = {}
var _wanted: Dictionary = {}
var _pending: Array[Vector2i] = []
var _running: Dictionary = {}
var _assembly: Dictionary = {}
var _audit_pending := false

class Assembly extends RefCounted:
	var task := -1
	var payload: Dictionary
	func compile(page: Vector2i, items: Array[Dictionary]) -> void:
		payload = Mesher.compile({"page":page,"parts":items})

var _dirty: Dictionary = {}
var _near: Dictionary = {}
var _update_studs := true
var _port_fitted := false
var _shape := Studs.mesh()
var _material := ShaderMaterial.new()
var _stud_material := ShaderMaterial.new()

func _init() -> void:
	_material.shader = Plastic
	_material.set_shader_parameter("city_terrain",true)
	_stud_material.shader = Plastic
	_stud_material.set_shader_parameter("stud_mesh", true)

func configure(distance: int, far_stud: float) -> void:
	radius = distance
	stud_end = far_stud
	var transition := Vector2(far_stud * 0.6, far_stud)
	_material.set_shader_parameter("stud_range", transition)
	_stud_material.set_shader_parameter("stud_range", transition)
	_focus = Vector2i.MAX

func active_chunks() -> int:
	return _pages.size() * Grid.GROUP * Grid.GROUP

func is_settled() -> bool:
	return _pending.is_empty() and _running.is_empty() and _dirty.is_empty() and not _pages.is_empty() and rebuilt.is_empty() and _assembly.is_empty()

func block(cell: Vector3i) -> int:
	if cell.y < 0:
		return Grid.UNKNOWN
	if cell.y >= Grid.LAYERS:
		return Grid.EMPTY
	var page: Page = _pages.get(Grid.page_at(Vector2i(cell.x, cell.z)))
	return page.terrain.sample(cell) if page else Grid.UNKNOWN

func edit(cell: Vector3i, id: int) -> bool:
	var current := block(cell)
	if cell.y <= 0 or cell.y >= Grid.LAYERS or current == Grid.UNKNOWN or current == id:
		return false
	if id < 0 or id >= Job.Ink.COLORS.size():
		return false
	for key in Grid.dirty_pages(cell):
		if not _edits.has(key):
			_edits[key] = {}
		_edits[key][cell] = id
		if _wanted.has(key) or _running.has(key):
			_dirty[key] = true
	# Physics and targeting must see the new brick before the next GPU upload.
	var page: Page = _pages[Grid.page_at(Vector2i(cell.x, cell.z))]
	var start := page.terrain.start
	page.terrain.cells[Terrain.index(cell.x - start.x, cell.y, cell.z - start.y)] = id
	return true

func advance(point: Vector3, camera := Vector3.INF) -> void:
	var eye := camera if camera.is_finite() else point
	var quantized := Vector2i(roundi(eye.x/3),roundi(eye.z/3))*3
	var height := roundi(eye.y/4.0)*4
	if quantized!=_eye or height!=_camera_height:
		_eye = quantized
		_camera_height = height
		_update_studs = true
	var focus := Grid.chunk_at(Vector2i(floori(point.x), floori(point.z)))
	if focus != _focus:
		_retarget(focus)
	_collect_one()
	_dispatch()
	if _update_studs:
		_refresh_studs()
	if not rebuilt.is_empty() or not _assembly.is_empty():
		upload_parts()
	if _audit_pending and is_settled():
		_audit_pending = false
		report_site_budget()

func _retarget(focus: Vector2i) -> void:
	_focus = focus
	_wanted.clear()
	_pending.clear()
	for key in Grid.pages_in_view(focus, radius):
		_wanted[key] = true
		if not _pages.has(key) and not _running.has(key):
			_pending.append(key)
	for key: Vector2i in _pages.keys():
		if not _wanted.has(key):
			_unload(key)
	for key: Vector2i in _dirty.keys():
		if not _wanted.has(key) and not _running.has(key):
			_dirty.erase(key)
	for key: Vector2i in batches.keys():
		if not _wanted.has(key):
			batches[key].queue_free()
			batches.erase(key)
	for key: Vector2i in _part_index:
		if _wanted.has(key) and not batches.has(key) and not _assembly.has(key):
			rebuilt[key] = true
	_update_studs = true

func _dispatch() -> void:
	# Edits take priority over the horizon. At most one job owns a page.
	for key: Vector2i in _dirty.keys():
		if _running.size() >= MAX_WORKERS:
			return
		if not _running.has(key):
			_dirty.erase(key)
			_pending.erase(key)
			_start(key)
	while _running.size() < MAX_WORKERS and not _pending.is_empty():
		_start(_pending.pop_front())

func _start(key: Vector2i) -> void:
	var job := Job.new(key)
	var snapshot: Dictionary = _edits.get(key, {}).duplicate()
	job.task_id = WorkerThreadPool.add_task(job.run.bind(snapshot,planet,generation), false, "Brick terrain")
	_running[key] = job

func _collect_one() -> void:
	for key: Vector2i in _running:
		var job: Job = _running[key]
		if not WorkerThreadPool.is_task_completed(job.task_id):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task_id)
		_running.erase(key)
		# Edits during this job supersede its entire snapshot.
		if not _wanted.has(key):
			_dirty.erase(key)
		elif not _dirty.has(key):
			_install(job)
		return

func _unload(key: Vector2i) -> void:
	var page: Page = _pages[key]
	for chunk: Vector2i in page.studs:
		_near.erase(chunk)
	page.queue_free()
	_pages.erase(key)

func _install(job: Job) -> void:
	if _pages.has(job.page):
		_unload(job.page)
	var page := Page.new()
	page.position = Vector3(job.terrain.start.x, 0, job.terrain.start.y)
	page.mesh = job.make_mesh()
	page.material_override = _material
	page.terrain = job.terrain
	page.studs = job.studs
	_pages[job.page] = page
	add_child(page)
	job.install_collision(page)
	_revision += 1
	if bus:
		bus.page_ready.emit(planet,job.page,_revision)
	if job.page==Vector2i.ZERO and not _port_fitted:
		_port_fitted = true
		_fit_port()
	_update_studs = true

func _refresh_studs() -> void:
	_update_studs = false
	# Include the full focus chunk in the bound, even when crossing its edge.
	var reach := ceili((stud_end+3) / Grid.CHUNK)
	var center := Grid.chunk_at(_eye)
	var keep: Dictionary = {}
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var key := center+Vector2i(x,z)
			var gap := (key*Grid.CHUNK+Vector2i.ONE*(Grid.CHUNK>>1)-_eye).abs()-Vector2i.ONE*(Grid.CHUNK>>1)
			if gap.max(Vector2i.ZERO).length_squared()>pow(stud_end+2.2,2):
				continue
			keep[key] = true
			if _near.has(key):
				continue
			var page: Page = _pages.get(Grid.page_at(key * Grid.CHUNK))
			if page and page.studs.has(key):
				var node := Studs.instances(page.studs[key], _shape, _stud_material)
				page.add_child(node)
				_near[key] = node
	for key: Vector2i in _near.keys():
		if not keep.has(key):
			_near[key].queue_free()
			_near.erase(key)

func _exit_tree() -> void:
	_join_workers()

func _join_workers() -> void:
	for batch: Assembly in _assembly.values():
		WorkerThreadPool.wait_for_task_completion(batch.task)
	_assembly.clear()
	for job: Job in _running.values():
		WorkerThreadPool.wait_for_task_completion(job.task_id)
	_running.clear()

const Parts := preload("res://src/building/parts.gd")
const Kit := preload("res://src/world/kit.gd")
var parts: Dictionary = {}
var occupied: Dictionary = {}
var protected: Array[AABB] = []
var batches: Dictionary = {}
var rebuilt: Dictionary = {}

var city_blocked:Callable
var city_editor_bridge:Node3D
var city_pick:Callable
var traffic:Node3D
func plate(cell: Vector3i) -> int:
	if cell.x>=46 and city_blocked.is_valid() and city_blocked.call(cell):
		return 255
	return base_plate(cell)

func base_plate(cell:Vector3i)->int:
	if occupied.has(cell):
		return parts[occupied[cell]].color
	return terrain_plate(cell)

func terrain_plate(cell:Vector3i)->int:
	if absi(cell.x)>22 or absi(cell.z)>28 or cell.y<Terrain.GROUND*3 or cell.y>Terrain.GROUND*3+25:
		return block(Grid.base(cell))
	var point := (Vector3(cell)+Vector3.ONE*0.5)*Grid.UNIT
	for bounds in protected:
		if bounds.has_point(point):
			return 255
	return block(Grid.base(cell))

# Trace shifted solids in their physical location. Sampling at half a plate
# and visiting the adjacent cells catches seams without scanning whole pages.
func pick_part(from:Vector3,dir:Vector3,reach:float)->Dictionary:
	var result:Dictionary={}
	if occupied.is_empty() or reach<=0.0: return result
	var seen:Dictionary={}
	var finish:=from+dir*reach
	var last:=Vector3i.MAX
	for step in ceili(reach/0.2)+1:
		if step*0.2>reach+0.2: break
		var cell:=Grid.plate_at(from+dir*(step*0.2))
		if cell==last: continue
		last=cell
		for x in range(cell.x-1,cell.x+2):
			for z in range(cell.z-1,cell.z+2):
				for y in range(cell.y-1,cell.y+2):
					var key:=Vector3i(x,y,z)
					if not occupied.has(key): continue
					var at:Vector3i=occupied[key]
					var part:Dictionary=parts[at]
					var masked:bool=part.kind in [6,20,21]
					var token:=key if masked else at
					if seen.has(token): continue
					seen[token]=true
					var box:=Parts.bounds(part)
					if masked: box=box.intersection(AABB(Vector3(key)*Grid.UNIT+Parts.offset(part),Grid.UNIT))
					if not box.has_volume(): continue
					var hit:Variant=box.intersects_segment(from,finish)
					if hit==null: continue
					var point:Vector3=hit
					var axis:=((point-box.get_center())/box.size).abs().max_axis_index()
					var normal:=Vector3i.ZERO
					normal[axis]=1 if point[axis]>box.get_center()[axis] else -1
					var selected:=Grid.plate_at(point-Parts.offset(part)-Vector3(normal)*0.001)
					selected=selected.clamp(at,at+part.extent-Vector3i.ONE)
					if masked: selected=key
					reach=from.distance_to(point)
					finish=point
					result={"cell":selected,"distance":reach,"normal":normal,"id":part.color}
	return result

func solid(cell: Vector3i) -> int:
	if occupied.has(cell) and parts[occupied[cell]].get("open",false):
		return 0
	return plate(cell)

func toggle_door(cell: Vector3i, player: Node3D) -> bool:
	if not occupied.has(cell):
		return false
	var at: Vector3i = occupied[cell]
	var part: Dictionary = parts[at]
	if part.kind!=9 or Parts.center(part).distance_to(player.position)>6:
		return false
	if part.get("open",false):
		for piece:Vector3i in Parts.footprint_cells(part):
			if player.occupies_plate(piece,Parts.offset(part)): return false
	part.open = not part.get("open",false)
	_index_part(at)
	return true

var craft:Node3D
func vehicle_overlap(box:AABB)->bool:
	if is_instance_valid(craft) and craft.visible and box.intersects(craft.global_transform*craft.envelope):
		return true
	if is_instance_valid(traffic):
		for other:AABB in traffic.nearby:
			if box.intersects(other): return true
	return false

func overlaps_neighbor(part:Dictionary)->bool:
	if occupied.is_empty() or part.kind in [6,20,21]: return false
	var box:=Parts.bounds(part).grow(-0.002)
	var lo:Vector3i=part.at-Vector3i.ONE
	var hi:Vector3i=part.at+part.extent
	var seen:Dictionary={}
	for x in range(lo.x,hi.x+1):
		for z in range(lo.z,hi.z+1):
			for y in range(lo.y,hi.y+1):
				var cell:=Vector3i(x,y,z)
				if not occupied.has(cell): continue
				var at:Vector3i=occupied[cell]
				if seen.has(at): continue
				seen[at]=true
				var other:Dictionary=parts[at]
				if other.kind not in [6,20,21] and box.intersects(Parts.bounds(other)): return true
	return false

func insert(part: Dictionary) -> bool:
	var size:Vector3=(part.turn*part.dims as Vector3).abs()
	if vehicle_overlap(AABB(Parts.center(part)-size*0.5,size).grow(-0.002)): return false
	if parts.has(part.at) or overlaps_neighbor(part):
		return false
	var cells := Parts.footprint_cells(part)
	for cell in cells:
		if cell.y >= Grid.LAYERS*3 or plate(cell)!=0:
			return false
	for cell in cells:
		occupied[cell] = part.at
	if part.has("source_uid"):
		_removed.erase(part.source_uid)
	parts[part.at] = part
	_index_part(part.at)
	return true

func _index_part(at: Vector3i) -> void:
	var key := Grid.page_at(Vector2i(at.x,at.z))
	if not _part_index.has(key):
		_part_index[key] = {}
	_part_index[key][at] = true
	rebuilt[key] = true

func remove_part(at: Vector3i) -> bool:
	if not parts.has(at):
		return false
	for cell in Parts.footprint_cells(parts[at]):
		occupied.erase(cell)
	if parts[at].has("source_uid"):
		_removed[parts[at].source_uid] = true
	parts.erase(at)
	var key := Grid.page_at(Vector2i(at.x,at.z))
	_part_index[key].erase(at)
	if _part_index[key].is_empty():
		_part_index.erase(key)
	rebuilt[key] = true
	return true

func upload_parts() -> void:
	# Keep the last complete page on screen until its replacement is ready.
	for page: Vector2i in _assembly:
		var job: Assembly = _assembly[page]
		if not WorkerThreadPool.is_task_completed(job.task):
			continue
		WorkerThreadPool.wait_for_task_completion(job.task)
		_assembly.erase(page)
		if _wanted.has(page) and not rebuilt.has(page):
			_replace_batch(page,job.payload)
		break
	for key: Vector2i in rebuilt.keys():
		if _assembly.size()>=2:
			break
		if _assembly.has(key):
			continue
		rebuilt.erase(key)
		if not _wanted.has(key) or not _part_index.has(key):
			if batches.has(key):
				batches[key].queue_free()
				batches.erase(key)
			continue
		var items: Array[Dictionary] = []
		for at: Vector3i in _part_index[key]:
			items.append(parts[at].duplicate())
		var job := Assembly.new()
		job.task = WorkerThreadPool.add_task(job.compile.bind(key,items),false,"Build brick page")
		_assembly[key] = job

func _replace_batch(page: Vector2i, payload: Dictionary) -> void:
	if batches.has(page):
		batches[page].queue_free()
	batches[page] = Mesher.install(payload,self)

func report_site_budget() -> Dictionary:
	var draws := 0
	var boxes := 0
	var peak := 0
	var hidden := 0
	var landmark_boxes := 0
	for key: Vector2i in batches:
		var node: Node3D = batches[key]
		var count: int = node.get_meta("boxes",0)
		if Rect2i(Grid.origin(key),Vector2i.ONE*Grid.PAGE).intersects(Rect2i(-48,48,96,96)):
			landmark_boxes += count
		draws += node.get_meta("batches",0)
		hidden += node.get_meta("hidden",0)
		boxes += count
		peak = maxi(peak,count)
	var stats := {"part_batches":draws,"merged_boxes":boxes,"peak_boxes":peak,"buried":hidden}
	for site in sites:
		if site.landmark_protected and bus:
			var audit: Dictionary = site_audit[site.id]
			bus.landmark_audited.emit(site.id,audit.ids,audit.placed,landmark_boxes)
	print("Brick page budget ",stats)
	return stats

static func collider(body: StaticBody3D, bounds: AABB) -> void:
	var shape := BoxShape3D.new()
	shape.size = bounds.size
	var node := CollisionShape3D.new()
	node.shape = shape
	node.position = bounds.get_center()
	body.add_child(node)

var planet := 0

func snapshot() -> Dictionary:
	# Only persist the owner of a terrain cell, never its seam copies.
	var edits: Dictionary = {}
	for key: Vector2i in _edits:
		for c: Vector3i in _edits[key]:
			if Grid.page_at(Vector2i(c.x,c.z))==key:
				edits[c] = _edits[key][c]
	# Store changes to deterministic settlements, never the entire skyline.
	var authored: Dictionary = {}
	var hidden := _removed.duplicate()
	for anchor: Vector3i in parts:
		var p: Dictionary = parts[anchor]
		if p.has("source_uid"):
			if p.color==p.source_color and not p.get("open",false):
				continue
			hidden[p.source_uid] = true
		authored[anchor] = p.duplicate(true)
	return {"generation":generation,"removed":hidden,"edits":edits,"parts":authored,"port_fitted":_port_fitted}

func restore(data: Dictionary, id: int) -> void:
	_join_workers()
	for key: Vector2i in _pages.keys():
		_unload(key)
	for batch: Node3D in batches.values():
		batch.queue_free()
	batches.clear()
	rebuilt.clear()
	_wanted.clear()
	_pending.clear()
	_dirty.clear()
	_edits.clear()
	_focus = Vector2i.MAX
	planet = id
	generation = data.get("generation",2)
	_material.set_shader_parameter("city_terrain",id==0 and generation>=2)
	_removed = data.get("removed",{}).duplicate()
	_site_ready = false
	routes.clear()
	sites = []
	site_audit.clear()
	_port_fitted = data.get("port_fitted",false)
	var edits: Dictionary = data.get("edits",{})
	for cell: Vector3i in edits:
		for page in Grid.dirty_pages(cell):
			if not _edits.has(page):
				_edits[page] = {}
			_edits[page][cell] = edits[cell]
	parts = data.get("parts",{}).duplicate(true)
	occupied.clear()
	_part_index.clear()
	for at: Vector3i in parts:
		for cell in Parts.footprint_cells(parts[at]):
			occupied[cell] = at
		_index_part(at)

# New assemblies share the normal placement, save, copy and demolition paths.
# Install each as a unit only where the original ground is intact and clear.
func _fit_port() -> void:
	const Ink := Job.Ink
	var trim: int = [Ink.BLUE,Ink.ORANGE,Ink.GOLD,Ink.AZURE][planet]
	var station: Array[Dictionary] = []
	var cargo: Array[Dictionary] = []
	var y := Terrain.GROUND*3
	for bay in 2:
		var base := Vector3i(-20+4*bay,y,16)
		station.append(Parts.make(base,2,7,Basis.IDENTITY,Ink.BLACK))
		for edge: int in [0,3]:
			var foot := base+Vector3i(edge,1,3)
			for level in 2:
				station.append(Parts.make(foot+Vector3i.UP*level*6,Parts.POST,0,Basis.IDENTITY,Ink.WHITE))
		# Two courses of masonry, a glazed back and a cantilevered striped roof.
		var back := base+Vector3i.UP
		var across := Basis(Vector3.BACK,Vector3.UP,Vector3.LEFT)
		for level in 2:
			station.append(Parts.make(back+Vector3i.UP*level*3,Parts.MASONRY,3,across,trim))
		station.append(Parts.make(back+Vector3i.UP*6,10,7,Basis.IDENTITY,Ink.WHITE))
		station.append(Parts.make(base+Vector3i.UP*13,1,7,Basis.IDENTITY,trim))
		for strip in 4:
			station.append(Parts.make(base+Vector3i(strip,14,0),Parts.GRILLE,3,Basis.IDENTITY,Ink.WHITE if strip%2 else trim))
		# Short bench between columns.
		station.append(Parts.make(base+Vector3i(1,1,1),Parts.AXLE,1,across,Ink.BLACK))
		station.append(Parts.make(base+Vector3i(1,4,1),2,1,across,Ink.ORANGE))
		for crate in range(2-bay):
			var corner := Vector3i(12+4*bay,y+crate*8,16)
			var color: int = [Ink.ORANGE,trim,Ink.WHITE][bay*2+crate]
			cargo.append(Parts.make(corner,1,7,Basis.IDENTITY,Ink.BLACK))
			for layer in 2:
				cargo.append(Parts.make(corner+Vector3i.UP*(1+3*layer),Parts.RIBBED,7,Basis.IDENTITY,color))
			cargo.append(Parts.make(corner+Vector3i.UP*7,Parts.GRILLE,7,Basis.IDENTITY,Ink.BLACK))
	_fit_site(station)
	_fit_site(cargo)
	for side: int in [-1,1]:
		var bed := Vector3i(-15 if side<0 else 13,y,10)
		var planter: Array[Dictionary] = [Parts.make(bed,Parts.MASONRY,4,Basis.IDENTITY,Ink.WHITE)]
		for column in 2:
			planter.append(Parts.make(bed+Vector3i(column,3,0),Parts.BLOOM,1,Basis.IDENTITY,Ink.RED if column==0 else Ink.VIOLET))
		_fit_site(planter)

func _fit_site(items: Array[Dictionary]) -> void:
	for item in items:
		for cell in Parts.footprint_cells(item):
			if plate(cell)!=0 or block(Vector3i(cell.x,Terrain.GROUND-1,cell.z))<=0:
				return
	for item in items:
		insert(item)

func is_landmark(cell: Vector3i) -> bool:
	if occupied.has(cell):
		return parts[occupied[cell]].get("landmark",false)
	return false

static func _xyz(v: Array) -> Vector3i:
	return Vector3i(v[0],v[1],v[2])

func plan_sites() -> void:
	if _site_ready or generation<2:
		return
	_site_ready = true
	_audit_pending = true
	if not _cache.has(planet):
		_cache[planet] = Generator.plan(planet,91371)
	sites = _cache[planet]
	var records: Dictionary = {}
	for site: Dictionary in sites:
		var offset := _xyz(site.origin)
		routes.append_array(site.tracks)
		var histogram: Dictionary = {}
		var total := 0
		var conflicts := 0
		for row: Dictionary in site.parts:
			var uid := "%s/%d"%[site.id,row.uid]
			if _removed.has(uid):
				continue
			var anchor := offset+_xyz(row.at)
			if not records.has(row.part_id):
				records[row.part_id] = Catalog.get_part(row.part_id)
			var info: Dictionary = records[row.part_id]
			var part := Parts.make(anchor,info.kind,info.size,Coords.basis(row.rotation),row.color_id)
			var mask := Parts.footprint_cells(part)
			var blocked := parts.has(anchor)
			for cell: Vector3i in mask:
				if occupied.has(cell):
					blocked = true
					break
			if blocked:
				conflicts += 1
				continue
			part.source_uid = uid
			part.source_color = row.color_id
			part.landmark = site.landmark_protected
			parts[anchor] = part
			for cell: Vector3i in mask:
				occupied[cell] = anchor
			_index_part(anchor)
			var canonical: int = info.kind+22 if info.kind>=3 else info.id
			histogram[canonical] = histogram.get(canonical,0)+1
			total += 1
		site_audit[site.id] = {"ids":histogram.size(),"placed":total,"conflicts":conflicts}
		if site.landmark_protected:
			histogram.sort()
			print("Prestige installed ",site_audit[site.id]," catalog ",histogram)
		if conflicts:
			push_warning("%s skipped %d overlapping pieces"%[site.id,conflicts])


func water_level(at:Vector3) -> float:
	if planet==0 and generation>=2 and absf(at.x-1200)<60 and absf(at.z)<840:
		return Terrain.GROUND*Grid.HEIGHT+preload("res://world/bricksburg_plan.gd").WATER
	return Terrain.WATER
