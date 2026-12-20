extends Node3D
var plane: MeshInstance3D
var drive: MeshInstance3D
var lift: MeshInstance3D
var warnings: Array[MeshInstance3D] = []

func marker(shape: Mesh, tint: Color) -> MeshInstance3D:
	var mesh := MeshInstance3D.new()
	mesh.mesh = shape
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.emission_enabled = true
	mat.emission = Color(tint,1.0)*0.45
	mat.albedo_color = tint
	mat.no_depth_test = true
	mat.render_priority = 2 if tint.a>0.5 else 1
	mesh.material_override = mat
	mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mesh)
	return mesh

func _ready() -> void:
	var box := BoxMesh.new()
	box.size = Vector3(0.022,8,15)
	plane = marker(box,Color(0.04,0.82,1,0.14))
	plane.position.y = 2.0
	box = BoxMesh.new()
	box.size = Vector3(0.17,0.17,1.35)
	drive = marker(box,Color("2beaff"))
	box = BoxMesh.new()
	box.size = Vector3(0.17,1.35,0.17)
	lift = marker(box,Color("ff399e"))

func refresh(items: Array, spec: Dictionary, paired: bool, inspect: bool) -> void:
	plane.visible = paired
	drive.visible = inspect and spec.thrust>0
	lift.visible = inspect and spec.has_lift
	drive.position = spec.cot
	lift.position = spec.col
	while warnings.size()<spec.loose.size():
		var dot := SphereMesh.new()
		dot.radius = 0.13
		dot.height = 0.26
		warnings.append(marker(dot,Color("ff3729")))
	for i in warnings.size():
		warnings[i].visible = i<spec.loose.size()
		if warnings[i].visible:
			warnings[i].position = items[spec.loose[i]].pos
