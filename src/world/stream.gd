extends Node3D

const Grid := preload("res://src/core/grid.gd")
const Job := preload("res://src/world/mesh_job.gd")
const Terrain := preload("res://src/world/terrain.gd")
const Studs := preload("res://src/world/studs.gd")
const Plastic := preload("res://src/shaders/abs.gdshader")
const MAX_WORKERS := 3

class Page extends MeshInstance3D:
	var terrain: Terrain
	var studs: Dictionary

var radius := Grid.RADIUS
var stud_end := 20.0
var _focus := Vector2i.MAX
var _pages: Dictionary = {}
var _edits: Dictionary = {}
var _wanted: Dictionary = {}
var _pending: Array[Vector2i] = []
var _running: Dictionary = {}
var _dirty: Dictionary = {}
var _near: Dictionary = {}
var _update_studs := true
var _shape := Studs.mesh()
var _material := ShaderMaterial.new()
var _stud_material := ShaderMaterial.new()

func _init() -> void:
	_material.shader = Plastic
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
	return _pending.is_empty() and _running.is_empty() and _dirty.is_empty() and not _pages.is_empty()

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

func advance(point: Vector3) -> void:
	if not rebuilt.is_empty():
		upload_parts()
	var focus := Grid.chunk_at(Vector2i(floori(point.x), floori(point.z)))
	if focus != _focus:
		_retarget(focus)
	_collect_one()
	_dispatch()
	if _update_studs:
		_refresh_studs()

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
	job.task_id = WorkerThreadPool.add_task(job.run.bind(snapshot,planet), false, "Brick terrain")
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
	_update_studs = true

func _refresh_studs() -> void:
	_update_studs = false
	# Include the full focus chunk in the bound, even when crossing its edge.
	var reach := ceili(stud_end / Grid.CHUNK)
	var keep: Dictionary = {}
	for z in range(-reach, reach + 1):
		for x in range(-reach, reach + 1):
			var gap := Vector2(maxi(0, absi(x) - 1), maxi(0, absi(z) - 1)) * Grid.CHUNK
			if gap.length_squared() >= stud_end * stud_end:
				continue
			var key := _focus + Vector2i(x, z)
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

func plate(cell: Vector3i) -> int:
	if occupied.has(cell):
		return parts[occupied[cell]].color
	var point := (Vector3(cell)+Vector3.ONE*0.5)*Grid.UNIT
	for bounds in protected:
		if bounds.has_point(point):
			return 255
	return block(Grid.base(cell))

func insert(part: Dictionary) -> bool:
	var cells := Parts.footprint_cells(part)
	for cell in cells:
		if cell.y >= Grid.LAYERS*3 or plate(cell)!=0:
			return false
	for cell in cells:
		occupied[cell] = part.at
	parts[part.at] = part
	rebuilt[Grid.chunk_at(Vector2i(part.at.x,part.at.z))] = true
	return true

func remove_part(at: Vector3i) -> bool:
	if not parts.has(at):
		return false
	for cell in Parts.footprint_cells(parts[at]):
		occupied.erase(cell)
	parts.erase(at)
	rebuilt[Grid.chunk_at(Vector2i(at.x,at.z))] = true
	return true

func upload_parts() -> void:
	for key: Vector2i in rebuilt:
		if batches.has(key):
			batches[key].queue_free()
		var group := Node3D.new()
		add_child(group)
		batches[key] = group
		var kit := Kit.new()
		var glass := Kit.new()
		for at: Vector3i in parts:
			if Grid.chunk_at(Vector2i(at.x,at.z))!=key:
				continue
			var p: Dictionary = parts[at]
			Parts.draw(glass if p.kind==12 else kit,p)
			if p.kind == 10:
				glass.pose = Transform3D(p.turn,Parts.center(p))
				glass.box(Vector3.ZERO,Vector3(p.dims.x-0.4,p.dims.y-0.8,0.1),Kit.CYAN)
			if p.kind in [11,13]:
				var lamp := OmniLight3D.new()
				lamp.position = Parts.center(p)+Vector3.UP
				lamp.light_color = Job.Ink.COLORS[p.color]
				lamp.omni_range = 5.0
				lamp.distance_fade_enabled = true
				group.add_child(lamp)
		if kit.count:
			kit.bake(group)
		if glass.count:
			var mat := StandardMaterial3D.new()
			mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			mat.vertex_color_use_as_albedo = true
			mat.albedo_color.a = 0.38
			mat.roughness = 0.08
			glass.bake(group,mat)
	rebuilt.clear()

var planet := 0

func snapshot() -> Dictionary:
	# Only persist the owner of a terrain cell, never its seam copies.
	var edits: Dictionary = {}
	for key: Vector2i in _edits:
		for c: Vector3i in _edits[key]:
			if Grid.page_at(Vector2i(c.x,c.z))==key:
				edits[c] = _edits[key][c]
	return {"edits":edits,"parts":parts.duplicate(true)}

func restore(data: Dictionary, id: int) -> void:
	_exit_tree()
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
	var edits: Dictionary = data.get("edits",{})
	for cell: Vector3i in edits:
		for page in Grid.dirty_pages(cell):
			if not _edits.has(page):
				_edits[page] = {}
			_edits[page][cell] = edits[cell]
	parts = data.get("parts",{}).duplicate(true)
	occupied.clear()
	for at: Vector3i in parts:
		for cell in Parts.footprint_cells(parts[at]):
			occupied[cell] = at
		rebuilt[Grid.chunk_at(Vector2i(at.x,at.z))] = true
