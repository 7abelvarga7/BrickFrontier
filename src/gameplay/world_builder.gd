extends RefCounted
const Grid := preload("res://src/core/grid.gd")
const Parts := preload("res://src/building/parts.gd")
const Stream := preload("res://src/world/stream.gd")
var world: Stream

# A paint edit keeps the source UID, orientation and any open-door state.
func apply_edit(change: Dictionary) -> bool:
	var part: Dictionary = change.part
	if not world.parts.has(part.at) or world.parts[part.at]!=part:
		return false
	if world.landmark_protected and world.is_landmark(part.at):
		return false
	part.color = change.color
	if part.has("color_id"):
		part.color_id = change.color
	world._index_part(part.at)
	return true

static func gizmo() -> MeshInstance3D:
	var mesh := ImmediateMesh.new()
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.vertex_color_use_as_albedo = true
	mesh.surface_begin(Mesh.PRIMITIVE_LINES,mat)
	for i in 3:
		var direction := Vector3.ZERO
		direction[i] = 1.0
		var orthogonal := Vector3.ZERO
		orthogonal[(i+1)%3] = 1.0
		mesh.surface_set_color([Color("ff546f"),Color("67fb95"),Color("49bcff")][i])
		mesh.surface_add_vertex(Vector3.ZERO)
		mesh.surface_add_vertex(direction)
		for s: float in [-0.12,0.12]:
			mesh.surface_add_vertex(direction)
			mesh.surface_add_vertex(direction*0.8+orthogonal*s)
	mesh.surface_end()
	var axis := MeshInstance3D.new()
	axis.mesh = mesh
	axis.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return axis
