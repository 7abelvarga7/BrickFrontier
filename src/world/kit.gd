extends RefCounted
# Batch colored molded pieces into one surface. All shapes use a centered pivot.
const WHITE := Color("f6f9ff")
const INK := Color("12213c")
const CYAN := Color("24ebff")
const GOLD := Color("ffc328")
const BLUE := Color("1754d8")
const ORANGE := Color("ff561c")
const RED := Color("ec3034")
const SILVER := Color("9bb1c8")
const Z := Vector3(0,0,PI/2)
const X := Vector3(PI/2,0,0)
const Toy := preload("res://src/shaders/toy.gdshader")
var pose := Transform3D.IDENTITY
var _surface := SurfaceTool.new()
var count := 0
var _arrays: Dictionary = {}
var _box := BoxMesh.new()

func _init() -> void:
	_surface.begin(Mesh.PRIMITIVE_TRIANGLES)

func shape(mesh: Mesh, pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, glow := false) -> void:
	var xf := pose * Transform3D(Basis.from_euler(rot).scaled_local(size),pos)
	var a: Array
	if mesh is PrimitiveMesh:
		a = mesh.get_mesh_arrays()
	else:
		if not _arrays.has(mesh):
			_arrays[mesh] = mesh.surface_get_arrays(0)
		a = _arrays[mesh]
	var vertices: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var normals: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
	var indices: PackedInt32Array = a[Mesh.ARRAY_INDEX] if a[Mesh.ARRAY_INDEX] != null else PackedInt32Array(range(vertices.size()))
	var base := count
	var normal := xf.basis.inverse().transposed()
	var ink := color.srgb_to_linear()
	ink.a = 0.0 if glow else 1.0
	_surface.set_color(ink)
	for i in vertices.size():
		_surface.set_normal((normal * normals[i]).normalized())
		_surface.add_vertex(xf * vertices[i])
		count += 1
	for i in indices:
		_surface.add_index(base + i)

func box(pos: Vector3, size: Vector3, color: Color, rot := Vector3.ZERO, glow := false) -> void:
	shape(_box,pos,size,color,rot,glow)

func drum(pos: Vector3, radius: float, height: float, color: Color, rot := Vector3.ZERO, glow := false, top := -1.0, sides := 16) -> void:
	var cylinder := CylinderMesh.new()
	cylinder.radial_segments = sides
	cylinder.rings = 0
	cylinder.height = 1.0
	cylinder.bottom_radius = radius
	cylinder.top_radius = radius if top < 0 else top
	shape(cylinder,pos,Vector3(1,height,1),color,rot,glow)

func orb(pos: Vector3, size: Vector3, color: Color, glow := false) -> void:
	var ball := SphereMesh.new()
	ball.radial_segments = 16
	ball.rings = 8
	shape(ball,pos,size,color,Vector3.ZERO,glow)

func bake(parent: Node3D, mat: Material = null) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = _surface.commit()
	if mat == null:
		var plastic := ShaderMaterial.new()
		plastic.shader = Toy
		mat = plastic
	node.material_override = mat
	parent.add_child(node)
	return node

func triangle(a: Vector3, b: Vector3, c: Vector3, color: Color) -> void:
	_surface.set_color(color.srgb_to_linear())
	_surface.set_normal(pose.basis * (c-a).cross(b-a).normalized())
	for pt: Vector3 in [a,b,c]:
		_surface.add_index(count)
		_surface.add_vertex(pose*pt)
		count += 1
