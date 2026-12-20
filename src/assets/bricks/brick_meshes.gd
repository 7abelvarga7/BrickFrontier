extends RefCounted

const Catalog := preload("res://src/core/brick_catalog.gd")
const Parts := preload("res://src/building/parts.gd")
const Kit := preload("res://src/world/kit.gd")
const Plastic := preload("res://src/assets/bricks/plastic.gdshader")
static var _cache: Dictionary = {}
static var _plastic: ShaderMaterial
static var _glass: StandardMaterial3D

# Main thread only. No nodes are needed to build a mesh.
static func mesh(id: int, lod := 0, opened := false) -> ArrayMesh:
	var level := clampi(lod,0,2)
	var key := Vector3i(id,level,int(opened))
	if _cache.has(key):
		return _cache[key]
	var spec := Catalog.get_part(id)
	if spec.is_empty():
		push_error("Unsupported mesh ID %d"%id)
		return ArrayMesh.new()
	var p := Parts.make(Vector3i.ZERO,spec.kind,spec.size,Basis.IDENTITY,9)
	p.open = opened
	p.centered = true
	p.lod = level
	var kit := Kit.new()
	Parts.draw(kit,p)
	var shape := kit._surface.commit()
	_cache[key] = shape
	return shape

static func material(id: int) -> Material:
	if Catalog.get_part(id).get("kind",-1)==12:
		if not _glass:
			_glass = StandardMaterial3D.new()
			_glass.vertex_color_use_as_albedo = true
			_glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			_glass.albedo_color.a = 0.41
			_glass.roughness = 0.13
		return _glass
	if not _plastic:
		_plastic = ShaderMaterial.new()
		_plastic.shader = Plastic
	return _plastic
