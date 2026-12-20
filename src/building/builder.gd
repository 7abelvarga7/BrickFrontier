extends Node3D

const Hotbar := preload("res://src/ui/hotbar/hotbar.gd")
const WorldBuilder := preload("res://src/gameplay/world_builder.gd")
const Coords := preload("res://src/core/grid_coords.gd")
const Catalog := preload("res://src/core/brick_catalog.gd")
const Grid := preload("res://src/core/grid.gd")
const Ink := preload("res://src/world/palette.gd")
const Player := preload("res://src/player/controller.gd")
const Stream := preload("res://src/world/stream.gd")
const Ray := preload("res://src/building/ray.gd")
const Parts := preload("res://src/building/parts.gd")
const Kit := preload("res://src/world/kit.gd")
const REACH := 30.0
const MAX_HISTORY := 256
signal changed(placed: bool)

const Bus := preload("res://src/core/event_bus.gd")
var bus: Bus
var world: Stream
var player: Player
var slot := 1
var kind := 0
var size_id := 4
var active_slot := 0
var slots: Array[Dictionary] = Hotbar.load_slots([])
var painting := false
var valid := false
var gizmo := WorldBuilder.gizmo()
var painter := WorldBuilder.new()
signal slot_changed(index: int, entry: Dictionary)
var turn := Basis.IDENTITY
var target: Ray.Hit
var preview := MeshInstance3D.new()
var candidate: Dictionary = {}
var _material := ShaderMaterial.new()
var _undo: Array[Dictionary] = []
var _redo: Array[Dictionary] = []
var _shape := Vector2i(-1,-1)

func _ready() -> void:
	_material.shader = preload("res://src/shaders/preview.gdshader")
	preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	preview.material_override = _material
	preview.visible = false
	preview.add_child(gizmo)
	add_child(preview)
	select(slot)

func save_bar() -> Array[Dictionary]:
	return slots.duplicate(true)

func load_bar(saved: Array) -> void:
	var restored := Hotbar.load_slots(saved)
	for i in 10:
		slots[i] = restored[i]
	activate(0)

func assign(index: int, entry: Dictionary) -> void:
	if not Hotbar.valid(entry):
		return
	slots[index] = entry.duplicate()
	activate(index)

func activate(index: int) -> void:
	active_slot = wrapi(index,0,10)
	var item := slots[active_slot]
	var definition := Catalog.get_part(item.part_id)
	kind = definition.kind
	size_id = definition.size
	turn = Coords.basis(item.rotation)
	slot = item.color_id
	slot_changed.emit(active_slot,item)
	if bus:
		bus.slot_selected.emit(active_slot,item.duplicate())

func recolor(id: int) -> void:
	if id>0 and id<Ink.COLORS.size():
		slots[active_slot].color_id = id
		activate(active_slot)

func sample_target() -> void:
	aim()
	if target and target.id==255 and not target.city.is_empty():
		var color:Color=world.city_editor_bridge.sample_at(target.city)
		if color.a<=0: return
		var best:=INF
		for i in range(1,Ink.COLORS.size()):
			var c:Color=Ink.COLORS[i]
			var d:=Vector3(c.r-color.r,c.g-color.g,c.b-color.b).length_squared()
			if d<best:
				best=d
				target.id=i
	if not target or target.id<=0 or target.id>=Ink.COLORS.size():
		return
	var item := {"part_id":5,"color_id":target.id,"rotation":0}
	if world.occupied.has(target.cell):
		var part: Dictionary = world.parts[world.occupied[target.cell]]
		item.part_id = Catalog.legacy_id(part.kind,part.size)
		item.rotation = maxi(0,Coords.rotation(part.turn))
	assign(active_slot,item)

func _record_city(place:bool)->bool:
	_undo.append({"city":true})
	if _undo.size()>MAX_HISTORY: _undo.pop_front()
	_redo.clear()
	changed.emit(place)
	return true

func paint() -> bool:
	aim()
	if target and target.id==255 and not target.city.is_empty():
		return world.city_editor_bridge.paint_at(target.city,Ink.COLORS[slot]) and _record_city(true)
	if not target or not world.occupied.has(target.cell):
		return false
	var part: Dictionary = world.parts[world.occupied[target.cell]]
	if part.color==slot:
		return false
	var change := {"paint":true,"part":part,"before":part.color,"after":slot}
	if not _apply(change,true):
		return false
	_committed(change)
	_undo.push_back(change)
	if _undo.size()>MAX_HISTORY:
		_undo.pop_front()
	_redo.clear()
	changed.emit(true)
	return true

func select(id: int) -> void:
	slot = wrapi(id-1,0,Ink.LABELS.size()-1)+1
	_material.set_shader_parameter("tint",Ink.COLORS[slot].lightened(0.32))

func rotate_part(axis: Vector3) -> void:
	turn = turn.rotated(axis,PI/2)
	turn = Basis(turn.x.round(),turn.y.round(),turn.z.round())
	if visible:
		slots[active_slot].rotation = maxi(0,Coords.rotation(turn))
		slot_changed.emit(active_slot,slots[active_slot])

func label() -> String:
	if visible:
		var title: String = Catalog.get_part(slots[active_slot].part_id).label
		return "Paint" if painting else title
	var span: Vector2i = Parts.SIZES[size_id]
	return "%s   %d × %d" % [Parts.KINDS[kind],span.x,span.y]

# Align 2×2 or 4×4 pieces to equivalent footprints.
# Alt keeps the original one-stud cursor for offsets and overhangs.
func _anchor(dimensions:=Vector3i.ONE) -> Vector3i:
	if not target.city.is_empty():
		var extent := Vector3(dimensions)*Grid.UNIT
		var anchor := Vector3i(((target.city.position+Vector3(target.normal)*extent*0.5-extent*0.5)/Grid.UNIT).round())
		if target.normal.y>0 and kind<=2 and size_id in [4,7] and not Input.is_physical_key_pressed(KEY_ALT):
			anchor.x=floori(target.city.position.x/dimensions.x)*dimensions.x
			anchor.z=floori(target.city.position.z/dimensions.z)*dimensions.z
		return anchor
	var cell := target.cell+target.normal
	for axis in 3:
		if target.normal[axis]<0: cell[axis]-=dimensions[axis]-1
	if target.normal.y>0 and kind>=Parts.BLOOM:
		if world.occupied.has(target.cell):
			var base:Vector3i=world.occupied[target.cell]
			var support:Vector3i=world.parts[base].extent
			if support.x>=dimensions.x and support.z>=dimensions.z:
				cell.x=clampi(cell.x,base.x,base.x+support.x-dimensions.x)
				cell.z=clampi(cell.z,base.z,base.z+support.z-dimensions.z)
		return cell
	var span: Vector2i = Parts.SIZES[size_id]
	if kind>2 or size_id not in [4,7] or absf(turn.y.y)<0.99 or Input.is_physical_key_pressed(KEY_ALT):
		return cell
	var snap := Vector3i(target.cell.x & ~(span.x-1),target.cell.y,target.cell.z & ~(span.y-1))
	if world.occupied.has(target.cell):
		var origin: Vector3i = world.occupied[target.cell]
		var extent: Vector3i = world.parts[origin].extent
		if extent.x!=span.x or extent.z!=span.y:
			return cell
		snap = origin
	else:
		snap.y = Grid.base(target.cell).y*3
	if target.normal.x==0:
		cell.x = snap.x
	if target.normal.z==0:
		cell.z = snap.z
	if target.normal.y==0 and Parts.HEIGHTS[kind]==3:
		cell.y = snap.y
	return cell

# Preserve sub-cell contacts on any face without changing the saved grid key.
func _seat(part:Dictionary)->void:
	var axis:=target.normal.abs().max_axis_index()
	var offset:=Vector3.ZERO
	var box:=Parts.bounds(part)
	if not target.city.is_empty():
		var n:Vector3=target.city.get("surface",Vector3(target.normal))
		var d:Vector3=box.get_center()-target.city.position
		var correction:float=(n.abs().dot(box.size)*0.5+0.006-n.dot(d))/n[axis]
		var steps:=roundi(correction/Grid.UNIT[axis])
		var anchor:Vector3i=part.at
		anchor[axis]+=steps
		part.at=anchor
		offset[axis]=correction-steps*Grid.UNIT[axis]
	elif world.occupied.has(target.cell):
		var support:Dictionary=world.parts[world.occupied[target.cell]]
		offset=Parts.offset(support)
		var parent:=Parts.bounds(support).intersection(AABB(Vector3(target.cell)*Grid.UNIT+offset,Grid.UNIT))
		offset[axis]=parent.end[axis]-box.position[axis] if target.normal[axis]>0 else parent.position[axis]-box.end[axis]
	Parts.set_offset(part,offset)

func aim() -> void:
	var view := player.camera.global_transform
	target = Ray.cast(view.origin,-view.basis.z,REACH,world.terrain_plate,true)
	var piece:=world.pick_part(view.origin,-view.basis.z,target.distance if target else REACH)
	if not piece.is_empty():
		target=Ray.Hit.new()
		target.cell=piece.cell
		target.distance=piece.distance
		target.id=piece.id
		target.normal=piece.normal
	if world.city_pick.is_valid() and view.origin.x+REACH>=46:
		var reach := REACH
		if target:
			# Thin pavement can coincide with the terrain voxel face. Never
			# reach through a player's placed part to hit a city surface.
			reach=minf(REACH,target.distance+(0.0 if world.occupied.has(target.cell) else 0.05))
		var city:Dictionary=world.city_pick.call(view.origin,-view.basis.z,reach)
		if not city.is_empty():
			target=Ray.Hit.new()
			target.city=city
			target.cell=city.cell
			target.normal=city.normal
			target.id=255
	preview.visible = false
	valid = false
	if not target or target.normal == Vector3i.ZERO:
		return
	candidate = Parts.make(Vector3i.ZERO,kind,size_id,turn,slot)
	candidate.at=_anchor(candidate.extent)
	_seat(candidate)
	valid = true
	if painting:
		if not target.city.is_empty():
			candidate=Parts.make(target.cell,1,0,Basis.IDENTITY,slot)
		elif world.occupied.has(target.cell):
			valid=not (world.landmark_protected and world.is_landmark(target.cell))
			candidate=world.parts[world.occupied[target.cell]]
		else:
			valid=false
			return
	else:
		var box:=Parts.bounds(candidate).grow(-0.002)
		if world.vehicle_overlap(box) or world.overlaps_neighbor(candidate): valid=false
		for cell in Parts.footprint_cells(candidate):
			if cell.y<0 or cell.y>=Grid.LAYERS*3 or world.plate(cell)!=0 or player.occupies_plate(cell,Parts.offset(candidate)):
				valid = false
				break
	_material.set_shader_parameter("tint",Ink.COLORS[slot].lightened(0.28) if valid else Color("ff2548"))
	var shape := Vector2i(candidate.kind,candidate.size)
	if _shape != shape:
		_shape = shape
		var k := Kit.new()
		var sample := Parts.make(Vector3i.ZERO,shape.x,shape.y,Basis.IDENTITY,slot)
		Parts.draw(k,sample)
		var mesh := k.bake(self)
		preview.mesh = mesh.mesh
		mesh.free()
		_material.set_shader_parameter("dims",sample.dims)
		gizmo.position = sample.dims*Vector3(0.5,1.0,0.5)+Vector3.UP*0.28
	var orientation: Basis = candidate.turn
	var scale_factor := 1.007 if painting else 1.0
	preview.transform = Transform3D(orientation.scaled(Vector3.ONE*scale_factor),Parts.center(candidate)-orientation*(candidate.dims*0.5)*scale_factor)
	preview.visible = true

func _committed(change: Dictionary, undo := false) -> void:
	if not bus or change.has("city"):
		return
	var cells: Array[Vector3i] = []
	if change.has("terrain"):
		for cell: Vector3i in change.terrain:
			for layer in 3:
				cells.append(Vector3i(cell.x,cell.y*3+layer,cell.z))
	elif change.has("group"):
		for item: Dictionary in change.group:
			cells.append_array(Parts.footprint_cells(item))
	else:
		cells = Parts.footprint_cells(change.part)
	if world.city_editor_bridge and not undo:
		if change.has("paint"):
			world.city_editor_bridge.events.brick_painted.emit(change.part.at,Ink.COLORS[change.after])
		elif change.get("placed",false) or change.has("group"):
			for cell:Vector3i in cells: world.city_editor_bridge.events.brick_placed.emit(cell)
	bus.edit_committed.emit(world.planet,cells,undo)

func _apply(change: Dictionary, forward: bool) -> bool:
	if change.has("city"):
		return world.city_editor_bridge.redo() if forward else world.city_editor_bridge.undo()
	if change.has("paint"):
		painter.world = world
		return painter.apply_edit({"part":change.part,"color":change.after if forward else change.before})
	if change.has("group"):
		var applied: Array = []
		for p: Dictionary in change.group:
			if not _apply({"placed":true,"part":p},forward):
				for done: Dictionary in applied:
					_apply({"placed":true,"part":done},not forward)
				return false
			applied.append(p)
		return true
	if change.has("terrain"):
		var cells: Dictionary = change.terrain
		for c: Vector3i in cells:
			if (world.landmark_protected and world.is_landmark(Vector3i(c.x,c.y*3,c.z))) or world.block(c)==Grid.UNKNOWN or (not forward and player.occupies(c)):
				return false
			if not forward:
				for y in 3:
					if world.occupied.has(Vector3i(c.x,c.y*3+y,c.z)):
						return false
		for c: Vector3i in cells:
			world.edit(c,0 if forward else cells[c])
		return true
	var part: Dictionary = change.part
	if forward == change.placed:
		for cell in Parts.footprint_cells(part):
			if player.occupies_plate(cell,Parts.offset(part)):
				return false
		return world.insert(part)
	if world.landmark_protected and world.is_landmark(part.at):
		return false
	return world.remove_part(part.at)

func build(place: bool) -> bool:
	aim()
	if not target or (place and (not preview.visible or not valid)):
		return false
	if not place and target.id==255:
		if target.city.is_empty() or target.cell.y<0: return false
		return world.city_editor_bridge.break_at(target.city) and _record_city(false)
	var change := {"placed":place}
	if place:
		change.part = candidate
	elif world.occupied.has(target.cell):
		change.part = world.parts[world.occupied[target.cell]]
	else:
		var base := Grid.base(target.cell)
		if base.y<=0:
			return false
		var anchor := Grid.macro(base)
		var cells: Dictionary = {}
		for x in 2:
			for z in 2:
				var c := anchor+Vector3i(x,0,z)
				if world.block(c)==target.id:
					cells[c] = target.id
		change.terrain = cells
	if not _apply(change,true):
		return false
	_committed(change)
	_undo.push_back(change)
	if _undo.size()>MAX_HISTORY:
		_undo.pop_front()
	_redo.clear()
	var fx := CPUParticles3D.new()
	fx.amount = 10
	fx.lifetime = 0.28
	fx.one_shot = true
	fx.direction = Vector3.UP
	fx.spread = 80
	fx.initial_velocity_min = 2
	fx.initial_velocity_max = 5
	var cube := BoxMesh.new()
	cube.size = Vector3.ONE*0.12
	fx.mesh = cube
	fx.position = Vector3(target.cell)*Grid.UNIT+Vector3(0.5,0.6,0.5)
	fx.finished.connect(fx.queue_free)
	add_child(fx)
	changed.emit(place)
	aim()
	return true

func history(redo: bool) -> bool:
	var source := _redo if redo else _undo
	var destination := _undo if redo else _redo
	if source.is_empty() or not _apply(source.back(),redo):
		return false
	_committed(source.back(),not redo)
	destination.append(source.pop_back())
	aim()
	return true

var clipboard: Array = []

func copy_nearby() -> int:
	aim()
	if not target:
		return 0
	var origin := world.occupied.get(target.cell,target.cell) as Vector3i
	var group: Array = []
	var lowest := origin
	for key: Vector3i in world.parts:
		if group.size()>=128:
			break
		var p: Dictionary = world.parts[key]
		var d: Vector3i = (p.at-origin).abs()
		if d.x<=6 and d.y<=18 and d.z<=6:
			var copy := p.duplicate()
			for field: String in ["landmark","source_uid","source_color","uid"]:
				copy.erase(field)
			group.append(copy)
			lowest = lowest.min(p.at)
	if not group.is_empty():
		for p: Dictionary in group:
			p.at -= lowest
		clipboard = group
	return group.size()

func paste() -> bool:
	aim()
	if not target or clipboard.is_empty():
		return false
	var group: Array = []
	var origin:=_anchor()
	var shift:=Parts.offset(candidate)-Parts.offset(clipboard[0])
	for p: Dictionary in clipboard:
		var item := p.duplicate()
		item.at += origin
		Parts.set_offset(item,Parts.offset(p)+shift)
		group.append(item)
	var change := {"group":group}
	if not _apply(change,true):
		return false
	_committed(change)
	_undo.push_back(change)
	_redo.clear()
	return true

func reset_history() -> void:
	_undo.clear()
	_redo.clear()
