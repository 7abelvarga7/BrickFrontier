extends SceneTree
const Generator := preload("res://src/world/settlements/generator.gd")
const Catalog := preload("res://src/core/brick_catalog.gd")
const Coords := preload("res://src/core/grid_coords.gd")
const Parts := preload("res://src/building/parts.gd")

func _initialize() -> void:
	for planet in 4:
		var cells: Dictionary = {}
		for doc in Generator.plan(planet,91371):
			var origin := Vector3i(doc.origin[0],doc.origin[1],doc.origin[2])
			var palette: Dictionary = {}
			var histogram: Dictionary = {}
			var anchors: Dictionary = {}
			for item: Dictionary in doc.parts:
				var entry := Catalog.get_part(item.part_id)
				var id: int = entry.kind+22 if entry.kind>=3 else entry.id
				histogram[id] = histogram.get(id,0)+1
				palette[item.color_id] = palette.get(item.color_id,0)+1
				var at := origin+Vector3i(item.at[0],item.at[1],item.at[2])
				assert(not anchors.has(at))
				anchors[at] = true
				var part := Parts.make(at,entry.kind,entry.size,Coords.basis(item.rotation),item.color_id)
				for p in Parts.footprint_cells(part):
					assert(not cells.has(p),str(doc.id," overlap ",p))
					cells[p] = item.uid
			print(doc.id," parts ",doc.parts.size()," tracks ",doc.tracks.size())
			if doc.landmark_protected:
				histogram.sort()
				print("canonical part audit ",histogram.size()," ",histogram)
				assert(histogram.size()>=40)
				palette.sort()
				for index: int in palette:
					print(index," #",preload("res://src/world/palette.gd").COLORS[index].to_html(false)," ×",palette[index])
				_access(cells)
	quit()

func _access(cells: Dictionary) -> void:
	# Validate against actual part masks and the controller's nine-plate
	# headroom and single-plate step allowance. Never jump across gaps.
	var queue: Array[Vector3i] = [Vector3i(-8,33,24)]
	var visited: Dictionary = {queue[0]:true}
	var i := 0
	while i<queue.size():
		var p := queue[i]
		i += 1
		for heading: Vector3i in [Vector3i.RIGHT,Vector3i.LEFT,Vector3i.FORWARD,Vector3i.BACK]:
			var q := p+heading
			if absi(q.x)>47 or q.z<20 or q.z>=144 or (q.z<48 and (q.x < -12 or q.x>=4)):
				continue
			if cells.has(q):
				q.y += 1
			elif q.y>33 and not cells.has(q+Vector3i.DOWN):
				q.y -= 1
			if visited.has(q) or (q.y>33 and not cells.has(q+Vector3i.DOWN)):
				continue
			var clear := true
			for h in 9:
				if cells.has(q+Vector3i.UP*h):
					clear = false
					break
			if clear:
				visited[q] = true
				queue.append(q)
	for goal: Vector3i in [Vector3i(0,34,48),Vector3i(-23,40,67),Vector3i(23,40,67),Vector3i(2,37,88),Vector3i(0,37,100),Vector3i(9,53,117),Vector3i(-10,53,117)]:
		assert(visited.has(goal),str("No walking path to ",goal))
	print("Reachable from station: both bridges, entrance, atrium, both mezzanine landings")
