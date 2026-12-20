extends Node3D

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

var world: Stream
var player: Player
var slot := 1
var kind := 0
var size_id := Parts.SIZES.size()-1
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
	add_child(preview)
	select(slot)

func select(id: int) -> void:
	slot = wrapi(id-1,0,Ink.LABELS.size()-1)+1
	_material.set_shader_parameter("tint",Ink.COLORS[slot].lightened(0.32))

func rotate_part(axis: Vector3) -> void:
	turn = turn.rotated(axis,PI/2)
	turn = Basis(turn.x.round(),turn.y.round(),turn.z.round())

func label() -> String:
	var span: Vector2i = Parts.SIZES[size_id]
	return "%s   %d × %d" % [Parts.KINDS[kind],span.x,span.y]

# Align full-size pieces to the terrain or to a previously placed 4×4.
# Alt keeps the original one-stud cursor for offsets and overhangs.
func _anchor() -> Vector3i:
	var cell := target.cell+target.normal
	if (kind>2 and kind<Parts.MASONRY) or Parts.SIZES[size_id]!=Vector2i(4,4) or absf(turn.y.y)<0.99 or Input.is_physical_key_pressed(KEY_ALT):
		return cell
	var snap := Grid.macro(target.cell)
	if world.occupied.has(target.cell):
		var origin: Vector3i = world.occupied[target.cell]
		var extent: Vector3i = world.parts[origin].extent
		if extent.x!=4 or extent.z!=4:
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

func aim() -> void:
	var view := player.camera.global_transform
	target = Ray.cast(view.origin,-view.basis.z,REACH,world.plate,true)
	preview.visible = false
	if not target or target.normal == Vector3i.ZERO:
		return
	candidate = Parts.make(_anchor(),kind,size_id,turn,slot)
	for axis in 3:
		if target.normal[axis]<0:
			candidate.at[axis] -= candidate.extent[axis]-1
	for cell in Parts.footprint_cells(candidate):
		if cell.y>=Grid.LAYERS*3 or world.plate(cell)!=0 or player.occupies_plate(cell):
			return
	if _shape != Vector2i(kind,size_id):
		_shape = Vector2i(kind,size_id)
		var k := Kit.new()
		var sample := Parts.make(Vector3i.ZERO,kind,size_id,Basis.IDENTITY,slot)
		Parts.draw(k,sample)
		var mesh := k.bake(self)
		preview.mesh = mesh.mesh
		mesh.free()
		_material.set_shader_parameter("dims",sample.dims)
	preview.transform = Transform3D(turn,Parts.center(candidate)-turn*(candidate.dims*0.5))
	preview.visible = true

func _apply(change: Dictionary, forward: bool) -> bool:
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
			if world.block(c)==Grid.UNKNOWN or (not forward and player.occupies(c)):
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
			if player.occupies_plate(cell):
				return false
		return world.insert(part)
	return world.remove_part(part.at)

func build(place: bool) -> bool:
	aim()
	if not target or (place and not preview.visible) or (not place and target.id==255):
		return false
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
		for x in 4:
			for z in 4:
				var c := anchor+Vector3i(x,0,z)
				if world.block(c)==target.id:
					cells[c] = target.id
		change.terrain = cells
	if not _apply(change,true):
		return false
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
	for p: Dictionary in world.parts.values():
		var d: Vector3i = (p.at-origin).abs()
		if d.x<=6 and d.y<=18 and d.z<=6:
			group.append(p.duplicate())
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
	for p: Dictionary in clipboard:
		var item := p.duplicate()
		item.at += _anchor()
		group.append(item)
	var change := {"group":group}
	if not _apply(change,true):
		return false
	_undo.push_back(change)
	_redo.clear()
	return true

func reset_history() -> void:
	_undo.clear()
	_redo.clear()
