extends SceneTree
const Models := preload("res://src/assets/bricks/brick_meshes.gd")
const Catalog := preload("res://src/core/brick_catalog.gd")
const Parts := preload("res://src/building/parts.gd")
const Foliage := preload("res://src/assets/bricks/foliage.gd")
const Baker := preload("res://src/ui/thumbnail_baker.gd")

func _initialize() -> void:
	_run.call_deferred()

func _run() -> void:
	var baker := Baker.new()
	root.add_child(baker)
	for id in Catalog.ids():
		var rec := Catalog.get_part(id)
		for lod in 3:
			var shape := Models.mesh(id,lod)
			assert(shape==Models.mesh(id,lod))
			assert(shape.get_surface_count()==1)
			assert(shape.surface_get_array_len(0)>0)
			var box := shape.get_aabb()
			assert(box.position.is_finite() and box.has_volume())
			var half := Vector3(rec.extent)*Vector3(0.5,0.2,0.5)
			assert(AABB(-half-Vector3.ONE*0.005,half*2.0+Vector3(0.01,0.24,0.01)).encloses(box),"bad bounds %d %s %s"%[id,box,half])
		assert(Models.material(id)!=null)
		assert(baker.request(id,3)==baker.request(id,3))
	for kind in range(3,20):
		for size in 8:
			var alias := Catalog.legacy_id(kind,size)
			assert(Models.mesh(alias).get_aabb().has_volume())
	for style in 4:
		var seen := {}
		for row: Dictionary in Foliage.tree(style,Vector3i.ZERO,19):
			var record := Catalog.get_part(row.part_id)
			for cell in Parts.footprint_cells(Parts.make(row.at,record.kind,record.size,Basis.IDENTITY,row.color_id)):
				assert(not seen.has(cell))
				seen[cell] = true
	baker.free()
	print(Catalog.ids().size()," centered meshes × 3 LODs, all size variants, thumbnail cache and four tree masks verified")
	quit()
