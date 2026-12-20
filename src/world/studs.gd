extends RefCounted

# A shared lathed stud with a vertical skirt, rounded lip and planar cap.
static func mesh() -> ArrayMesh:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	const SIDES := 12
	const RADII := [0.30, 0.30, 0.29, 0.265]
	const LEVELS := [0.0, 0.19, 0.215, 0.225]
	const ANGLES := [0.0, 0.0, 0.785398, 1.570796]
	for ring in 4:
		for j in SIDES:
			var angle := TAU * j / SIDES
			var outward := Vector3(cos(angle), 0.0, sin(angle))
			surface.set_normal(outward * cos(ANGLES[ring]) + Vector3.UP * sin(ANGLES[ring]))
			surface.add_vertex(outward * RADII[ring] + Vector3.UP * LEVELS[ring])
	surface.set_normal(Vector3.UP)
	surface.add_vertex(Vector3.UP * LEVELS[3])
	for j in SIDES:
		var next := (j + 1) % SIDES
		for ring in 3:
			var a := j + ring * SIDES
			var b := next + ring * SIDES
			for idx: int in [a, b, b + SIDES, a, b + SIDES, a + SIDES]:
				surface.add_index(idx)
		surface.add_index(4 * SIDES)
		surface.add_index(3 * SIDES + j)
		surface.add_index(3 * SIDES + next)
	return surface.commit()

static func instances(buffer: PackedFloat32Array, shape: ArrayMesh, material: Material) -> MultiMeshInstance3D:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	batch.mesh = shape
	batch.instance_count = buffer.size() >> 4
	batch.buffer = buffer
	var node := MultiMeshInstance3D.new()
	node.multimesh = batch
	node.material_override = material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
