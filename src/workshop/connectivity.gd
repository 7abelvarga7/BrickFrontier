extends RefCounted
const Pick := preload("res://src/workshop/picking.gd")

# A socket can bridge at most one plate on mechanical hardpoints.
static func loose(items: Array) -> Array[int]:
	var free: Array[int] = []
	var boxes: Array[AABB] = []
	var queue: Array[int] = []
	for i in items.size():
		boxes.append(Pick.bounds(items[i]))
		if items[i].get("type","")=="Frame" and queue.is_empty():
			queue.append(i)
		else:
			free.append(i)
	while not queue.is_empty():
		var i: int = queue.pop_back()
		for j in range(free.size()-1,-1,-1):
			var k := free[j]
			var gap := 0.001 if items[i].has("brick") and items[k].has("brick") else 0.401
			# Thin fleet trim has recessed clips. Test contact within the clip depth.
			var custom:bool=items[i].has("mould") and items[k].has("mould")
			if custom:gap=0.09
			var overlap := boxes[i].grow(gap).intersection(boxes[k])
			if overlap.has_volume():
				var face := overlap.size
				if custom or maxi(int(face.x>gap)+int(face.y>gap)+int(face.z>gap),0)>=2:
					queue.append(k)
					free.remove_at(j)
	return free
