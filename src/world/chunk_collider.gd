extends RefCounted

const Grid := preload("res://src/core/grid.gd")
const Terrain := preload("res://src/world/terrain.gd")

# Sweep X, coalesce equal spans along Z, and merge matching footprints
# vertically. Dense terrain and sparse builds share the same last sweep.
static func _stack(slabs: Array[Rect2i], previous: Dictionary, boxes: Array[AABB], y: int, pitch: float) -> Dictionary:
	var next: Dictionary = {}
	for slab in slabs:
		if previous.has(slab):
			var idx: int = previous[slab]
			var box := boxes[idx]
			box.size.y = (y+1)*pitch-box.position.y
			boxes[idx] = box
			next[slab] = idx
		else:
			next[slab] = boxes.size()
			boxes.append(AABB(Vector3(slab.position.x,y*pitch,slab.position.y),Vector3(slab.size.x,pitch,slab.size.y)))
	return next

static func _strip(slabs: Array[Rect2i], last: Dictionary, start: int, end: int, z: int) -> void:
	var span := Vector2i(start,end)
	if last.has(span):
		var idx: int = last[span]
		if slabs[idx].end.y==z:
			slabs[idx].size.y += 1
			return
	last[span] = slabs.size()
	slabs.append(Rect2i(start,z,end-start,1))

static func dense(terrain: Terrain) -> Array[AABB]:
	var previous: Dictionary = {}
	var boxes: Array[AABB] = []
	var cells := terrain.cells
	for y in terrain.top:
		var layers: Array[Rect2i] = []
		var last: Dictionary = {}
		for z in Grid.PAGE:
			var row := Terrain.index(0,y,z)
			var start := -1
			for x in Grid.PAGE:
				if cells[row+x]!=0:
					if start<0:
						start = x
				elif start>=0:
					_strip(layers,last,start,x,z)
					start = -1
			if start>=0:
				_strip(layers,last,start,Grid.PAGE,z)
		previous = _stack(layers,previous,boxes,y,Grid.HEIGHT)
	return boxes

static func merge(cells: Dictionary) -> Array[AABB]:
	var rows: Dictionary = {}
	for c: Vector3i in cells:
		if not rows.has(c.y):
			rows[c.y] = {}
		var layer: Dictionary = rows[c.y]
		if not layer.has(c.z):
			layer[c.z] = []
		layer[c.z].append(c.x)
	var levels := rows.keys()
	levels.sort()
	var previous: Dictionary = {}
	var boxes: Array[AABB] = []
	var prior := -2
	for y: int in levels:
		if prior+1!=y:
			previous.clear()
		prior = y
		var slabs: Array[Rect2i] = []
		var last: Dictionary = {}
		var layer: Dictionary = rows[y]
		var zs := layer.keys()
		zs.sort()
		for z: int in zs:
			var xs: Array = layer[z]
			xs.sort()
			var start: int = xs[0]
			var end := start
			for x: int in xs:
				if x!=end:
					_strip(slabs,last,start,end,z)
					start = x
				end = x+1
			_strip(slabs,last,start,end,z)
		previous = _stack(slabs,previous,boxes,y,Grid.PLATE_HEIGHT)
	return boxes

# One shape owner per greedy box avoids a scene node for each collider.
static func install(parent: Node3D, boxes: Array[AABB]) -> void:
	if boxes.is_empty():
		return
	var body := StaticBody3D.new()
	var shapes: Dictionary = {}
	for box in boxes:
		var owner := body.create_shape_owner(body)
		var key := (box.size/Grid.UNIT).round()
		if not shapes.has(key):
			var shape := BoxShape3D.new()
			shape.size = key*Grid.UNIT
			shapes[key] = shape
		body.shape_owner_set_transform(owner,Transform3D(Basis.IDENTITY,box.get_center()))
		body.shape_owner_add_shape(owner,shapes[key])
	parent.add_child(body)
