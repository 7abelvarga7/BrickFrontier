extends SceneTree

const City := preload("res://src/world/settlements/city.gd")
const Schema := preload("res://src/core/blueprint_schema.gd")
const Catalog := preload("res://src/core/brick_catalog.gd")
const Coords := preload("res://src/core/grid_coords.gd")
const Parts := preload("res://src/building/parts.gd")

func _initialize() -> void:
	var doc := City.build()
	var issues := Schema.validate(doc)
	assert(issues.is_empty(),str(issues))
	var cells := {}
	var bounds := Rect2i(-96,144,192,192)
	for item: Dictionary in doc.parts:
		var entry := Catalog.get_part(item.part_id)
		var at := Vector3i(item.at[0],item.at[1],item.at[2])
		var part := Parts.make(at,entry.kind,entry.size,Coords.basis(item.rotation),item.color_id)
		for p in Parts.footprint_cells(part):
			assert(not cells.has(p),str("overlap ",p))
			assert(bounds.has_point(Vector2i(p.x,p.z)))
			cells[p] = item.uid
	for i in range(-3,4):
		for n in range(-88,88):
			assert(cells.has(Vector3i(i*22,0,240+n)),str("missing avenue ",i," ",n))
			assert(cells.has(Vector3i(n,0,240+i*22)),str("missing road ",i," ",n))
	var count := 0
	var styles := {}
	for m: Dictionary in doc.markers:
		if m.id in ["Meridian Line","Pocket garden"]:
			continue
		count += 1
		styles[m.id.get_slice(" ",0)] = true
		for z in range(m.at[2],m.at[2]+6):
			for y in range(1,10):
				var point := Vector3i(m.at[0]+2,y,z)
				assert(not cells.has(point),str("blocked entry ",m.id," ",point))
	for track: Dictionary in doc.tracks:
		assert(not cells.has(Vector3i(track.start.x,0,track.start.z)))
	print("Meridian: ",doc.parts.size()," parts, ",cells.size()," occupied cells, ",count," buildings, ",styles.size()," distinct styles, ",doc.tracks.size()," tracks")
	assert(count==58 and styles.size()>=12)
	quit()
