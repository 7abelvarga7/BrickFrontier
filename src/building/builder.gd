extends Node3D

const Grid := preload("res://src/core/grid.gd")
const Ink := preload("res://src/world/palette.gd")
const Player := preload("res://src/player/controller.gd")
const Stream := preload("res://src/world/stream.gd")
const Ray := preload("res://src/building/ray.gd")
const REACH := 19.0
const MAX_HISTORY := 256

class Change:
	var cell: Vector3i
	var old_id: int
	var new_id: int

var world: Stream
var player: Player
var slot := 1
var target: Ray.Hit
var preview := MeshInstance3D.new()
var _material := ShaderMaterial.new()
var _undo: Array[Change] = []
var _redo: Array[Change] = []

func _ready() -> void:
	_material.shader = preload("res://src/shaders/preview.gdshader")
	var box := BoxMesh.new()
	box.size = Grid.SIZE * 1.008
	preview.mesh = box
	preview.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	preview.material_override = _material
	preview.visible = false
	add_child(preview)
	select(slot)

func select(id: int) -> void:
	slot = wrapi(id - 1, 0, Ink.LABELS.size() - 1) + 1
	_material.set_shader_parameter("tint", Ink.COLORS[slot].lightened(0.32))

func _allowed(cell: Vector3i, id: int) -> bool:
	return cell.y > 0 and cell.y < Grid.LAYERS and (id == 0 or not player.occupies(cell))

func aim() -> void:
	var view := player.camera.global_transform
	target = Ray.cast(view.origin, -view.basis.z, REACH, world.block)
	preview.visible = false
	if target:
		var cell := target.cell + target.normal
		if _allowed(cell, slot) and world.block(cell) == Grid.EMPTY:
			preview.position = Grid.center(cell)
			preview.visible = true

func build(place: bool) -> bool:
	aim()
	if not target or (place and not preview.visible):
		return false
	var change := Change.new()
	change.cell = target.cell + target.normal if place else target.cell
	change.old_id = world.block(change.cell)
	change.new_id = slot if place else Grid.EMPTY
	if not _allowed(change.cell, change.new_id) or not world.edit(change.cell, change.new_id):
		return false
	_undo.push_back(change)
	if _undo.size() > MAX_HISTORY:
		_undo.pop_front()
	_redo.clear()
	aim()
	return true

func history(redo: bool) -> bool:
	var source := _redo if redo else _undo
	var destination := _undo if redo else _redo
	if source.is_empty():
		return false
	var change: Change = source.back()
	var id := change.new_id if redo else change.old_id
	if not _allowed(change.cell, id) or not world.edit(change.cell, id):
		return false
	destination.append(source.pop_back())
	aim()
	return true
