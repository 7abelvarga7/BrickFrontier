extends RefCounted
const Kit := preload("res://src/world/kit.gd")
const Grid := preload("res://src/core/grid.gd")
const Ink := preload("res://src/world/palette.gd")
const SIZES := [Vector2i(1,1),Vector2i(1,2),Vector2i(1,3),Vector2i(1,4),Vector2i(2,2),Vector2i(2,3),Vector2i(2,4),Vector2i(4,4)]
const KINDS := ["Brick","Plate","Tile","Slope","Inverted slope","Wedge","Arch","Pillar","Fence","Door","Window","Light","Glass","Crystal"]
const HEIGHTS := [3,1,1,3,3,3,12,9,5,10,6,2,3,6]

static func make(at: Vector3i, kind: int, footprint: int, turn: Basis, color: int) -> Dictionary:
	var span: Vector2i = SIZES[footprint]
	var dims := Vector3(span.x, HEIGHTS[kind]*0.4, span.y)
	if kind in [6,8,9,10]:
		dims.x = maxf(3 if kind==6 else 2,dims.x)
		dims.z = 1
	var bounds := (turn*dims).abs()
	var cells := Vector3i((bounds/Grid.UNIT-Vector3.ONE*0.0001).ceil())
	return {"at":at,"kind":kind,"size":footprint,"turn":turn,"color":color,"extent":cells,"dims":dims}

static func center(part: Dictionary) -> Vector3:
	var exact := (part.turn*part.dims as Vector3).abs()
	return Vector3(part.at)*Grid.UNIT+exact*0.5

static func footprint_cells(part: Dictionary) -> Array[Vector3i]:
	var cells: Array[Vector3i] = []
	var e: Vector3i = part.extent
	for x in e.x:
		for y in e.y:
			for z in e.z:
				if part.kind == 6 and y < 10 and e.y == 12 and ((x>0 and x<e.x-1) or (z>0 and z<e.z-1)):
					continue
				cells.append(part.at+Vector3i(x,y,z))
	return cells

static func draw(k: Kit, p: Dictionary) -> void:
	var d: Vector3 = p.dims
	var c: Color = Ink.COLORS[p.color]
	k.pose = Transform3D(p.turn,center(p))
	match p.kind:
		3,4,5:
			var reverse: bool = p.kind == 4
			# A wedge is a triangular prism with a flat toe.
			var angles := Vector3(PI if reverse else 0.0,0,0)
			if p.kind == 5:
				angles.y = PI/2
				d = Vector3(d.z,d.y,d.x)
			k.pose.basis *= Basis.from_euler(angles)
			var base := BoxMesh.new()
			var arrays := base.get_mesh_arrays()
			var v: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
			var ids: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
			for j in v.size():
				if v[j].z>0 and v[j].y>0:
					v[j].y = -0.30
			for j in range(0,ids.size(),3):
				k.triangle(v[ids[j]]*d,v[ids[j+1]]*d,v[ids[j+2]]*d,c)
		6,8,9,10:
			var post := 1.0 if p.kind==6 else 0.2
			for side: int in [-1,1]:
				k.box(Vector3(side*(d.x-post)/2,0,0),Vector3(post,d.y,d.z),c)
			k.box(Vector3(0,d.y/2-0.2,0),Vector3(d.x-2*post,0.4,d.z),c)
			if p.kind == 8 or p.kind == 10:
				k.box(Vector3(0,-d.y/2+0.2,0),Vector3(d.x-2*post,0.4,d.z),c)
			if p.kind == 9:
				if p.get("open",false):
					k.pose = k.pose.translated_local(Vector3(-d.x*0.5+0.2,0,0)).rotated_local(Vector3.UP,-PI/2).translated_local(Vector3(d.x*0.5-0.2,0,0))
				k.box(Vector3.ZERO,Vector3(d.x-0.42,d.y-0.02,0.36),c.darkened(0.22))
				k.orb(Vector3(d.x*0.25,0,0.24),Vector3.ONE*0.21,Kit.GOLD)
		7: k.drum(Vector3.ZERO,minf(d.x,d.z)*0.48,d.y,c)
		13: k.drum(Vector3.ZERO,minf(d.x,d.z)*0.5,d.y,c,Vector3.ZERO,true,0,5)
		_:
			k.box(Vector3.ZERO,d-Vector3.ONE*0.012,c,Vector3.ZERO,p.kind==11)
			if p.kind < 2:
				for x in int(d.x):
					for z in int(d.z):
						k.drum(Vector3(x+0.5-d.x/2,d.y/2+0.08,z+0.5-d.z/2),0.296,0.18,c)
	k.pose = Transform3D.IDENTITY
