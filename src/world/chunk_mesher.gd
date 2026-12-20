extends RefCounted

const Grid := preload("res://src/core/grid.gd")
const Catalog := preload("res://src/core/brick_catalog.gd")
const Coords := preload("res://src/core/grid_coords.gd")
const Parts := preload("res://src/building/parts.gd")
const Ink := preload("res://src/world/palette.gd")
const Collider := preload("res://src/world/chunk_collider.gd")
const Library := preload("res://src/assets/bricks/brick_meshes.gd")
const DIRS := [Vector3i.LEFT,Vector3i.RIGHT,Vector3i.UP,Vector3i.DOWN,Vector3i.FORWARD,Vector3i.BACK]

# One page-level test manages the three cached meshes of all batches in
# that page. Hysteresis keeps geometric studs stable near a threshold.
class LODPage extends Node3D:
	var skyline: MultiMeshInstance3D
	var level := 0
	var batches: Array[MultiMeshInstance3D] = []
	var focus := Vector3(Grid.HALF,0,Grid.HALF)
	var clock := 0.0

	func _process(delta: float) -> void:
		clock -= delta
		if clock>0.0:
			return
		clock = 0.18
		var camera := get_viewport().get_camera_3d()
		if not camera:
			return
		var p := camera.global_position-global_position-focus
		var dist := maxf(absf(p.x),absf(p.z))-Grid.HALF
		var next := 2 if dist> (75 if level==2 else 83) else 1 if dist> (23 if level>0 else 28) else 0
		if next==level:
			return
		level = next
		if skyline:
			skyline.visible = level==2
		for node in batches:
			if skyline and node.has_meta("silhouette"):
				node.visible = level!=2
				if level==2:
					continue
			var id: int = node.get_meta("mesh_id")
			node.multimesh.mesh = Library.mesh(absi(id),level,id<0)

static func _vector(value: Variant) -> Vector3i:
	if value is Vector3i:
		return value
	return Vector3i(value[0],value[1],value[2])

static func _adapt(record: Dictionary, origin: Vector3i) -> Dictionary:
	if record.has("kind"):
		return record
	var info := Catalog.get_part(record.part_id)
	var part := Parts.make(origin+_vector(record.at),info.kind,info.size,Coords.basis(record.rotation),record.color_id)
	var state: Dictionary = record.get("state",{})
	Parts.set_offset(part,Parts.offset(state))
	if state.get("open",false):
		part.open = true
	return part

static func _buried(cells: Array[Vector3i], opaque: Dictionary) -> bool:
	for c in cells:
		for direction: Vector3i in DIRS:
			if not opaque.has(c+direction):
				return false
	return not cells.is_empty()

# Data compilation is worker-safe on an immutable page snapshot. The
# optional halo contains opaque cells only. Never infer opacity from mere
# occupancy: glass and decorative parts do not hide adjacent geometry.
static func compile(data: Dictionary) -> Dictionary:
	var page: Vector2i = data.page
	var offset := Grid.origin(page)
	var base := Vector3i(offset.x,0,offset.y)
	var origin := _vector(data.get("origin",Vector3i.ZERO))
	var palette := Ink.linear()
	var instances: Dictionary = {}
	var solid: Dictionary = {}
	var shifted:Dictionary={}
	var opaque: Dictionary = data.get("opaque",{}).duplicate()
	var pieces: Array[Dictionary] = []
	var masks: Array[Array] = []
	var hidden := 0
	for record: Dictionary in data.parts:
		var part := _adapt(record,origin)
		var cells := Parts.footprint_cells(part)
		pieces.append(part)
		masks.append(cells)
		if part.get("open",false):
			continue
		var full: bool = part.kind in [0,1,2,14,18,32]
		var lift:=Parts.offset(part)
		for cell in cells:
			if lift==Vector3.ZERO:
				solid[cell-base] = true
			else:
				if not shifted.has(lift): shifted[lift]={}
				shifted[lift][cell-base]=true
			if full and lift==Vector3.ZERO:
				opaque[cell] = true
	for i in pieces.size():
		var part := pieces[i]
		var open: bool = part.get("open",false)
		if not open and Parts.offset(part)==Vector3.ZERO and _buried(masks[i],opaque):
			hidden += 1
			continue
		var id := Catalog.legacy_id(part.kind,part.size)
		if open:
			id = -id
		if not instances.has(id):
			instances[id] = []
		var xf := Transform3D(part.turn,Parts.center(part)-Vector3(base)*Grid.UNIT)
		instances[id].append([xf,palette[part.color]])
	var boxes:=Collider.merge(solid)
	for lift:Vector3 in shifted:
		for box:AABB in Collider.merge(shifted[lift]):
			box.position+=lift
			boxes.append(box)
	return {"page":page,"planet":data.get("planet",0),"revision":data.get("revision",0),
		"boxes":boxes,"instances":instances,"hidden":hidden}

static func install(data: Dictionary, parent: Node3D) -> Node3D:
	var group := LODPage.new()
	var offset := Grid.origin(data.page)
	group.position = Vector3(offset.x,0,offset.y)
	var instances: Dictionary = data.instances
	group.set_meta("batches",instances.size())
	group.set_meta("boxes",data.boxes.size())
	group.set_meta("hidden",data.hidden)
	# Combine distant opaque rectangular courses into one colored batch.
	# Retain the actual roofs, glass, arches, signs and other silhouettes.
	var courses: Array = []
	for id: int in instances:
		var records: Array = instances[id]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.mesh = Library.mesh(absi(id),0,id<0)
		mm.instance_count = records.size()
		for i in records.size():
			mm.set_instance_transform(i,records[i][0])
			mm.set_instance_color(i,records[i][1])
		var node := MultiMeshInstance3D.new()
		node.multimesh = mm
		node.material_override = Library.material(absi(id))
		node.set_meta("mesh_id",id)
		if id>0 and data.page.y>=3 and Catalog.get_part(id).kind in [0,1,2,14,18,32]:
			var dims := Vector3(Catalog.get_part(id).extent)*Grid.UNIT-Vector3.ONE*0.012
			node.set_meta("silhouette",true)
			for record: Array in records:
				var xf: Transform3D = record[0]
				courses.append([xf.scaled_local(dims),record[1]])
		group.batches.append(node)
		group.add_child(node)
	if not courses.is_empty():
		var distant := MultiMesh.new()
		distant.transform_format = MultiMesh.TRANSFORM_3D
		distant.use_colors = true
		distant.mesh = BoxMesh.new()
		distant.instance_count = courses.size()
		for i in courses.size():
			distant.set_instance_transform(i,courses[i][0])
			distant.set_instance_color(i,courses[i][1])
		group.skyline = MultiMeshInstance3D.new()
		group.skyline.multimesh = distant
		group.skyline.material_override = Library.material(5)
		group.skyline.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		group.skyline.hide()
		group.add_child(group.skyline)
	Collider.install(group,data.boxes)
	parent.add_child(group)
	return group
