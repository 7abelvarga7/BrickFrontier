extends RefCounted
const Kit := preload("res://src/world/kit.gd")
const Grid := preload("res://src/core/grid.gd")
const Ink := preload("res://src/world/palette.gd")
const Studs := preload("res://src/world/studs.gd")
static var _stud: ArrayMesh
const SIZES := [Vector2i(1,1),Vector2i(1,2),Vector2i(1,3),Vector2i(1,4),Vector2i(2,2),Vector2i(2,3),Vector2i(2,4),Vector2i(4,4)]
const KINDS := ["Brick","Plate","Tile","Slope","Inverted slope","Wedge","Arch","Pillar","Fence","Door","Window","Light","Glass","Crystal","Masonry","Grille","Fluted post","Bloom","Ribbed panel","Axle brick"]
enum { MASONRY = 14, GRILLE, POST, BLOOM, RIBBED, AXLE }
const HEIGHTS := [3,1,1,3,3,3,12,9,5,10,6,2,3,6,3,1,6,3,3,3]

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
		0,1,2:
			_shell(k,d,c)
			if p.kind < 2:
				_studs(k,d,c)
		MASONRY:
			# Stagger two courses on a dark inset web to avoid coplanar faces.
			k.box(Vector3.ZERO,d-Vector3(0.13,0.12,0.13),c.darkened(0.37))
			for row in 2:
				var x := 0
				while x<int(d.x):
					var width := mini(int(d.x)-x,1 if row==1 and x==0 else 2)
					k.box(Vector3(x+width*0.5-d.x*0.5,row*0.6-0.3,0),Vector3(width-0.043,0.565,d.z-0.024),c)
					x += width
			_studs(k,d,c,0.02)
		GRILLE:
			k.box(Vector3(0,-0.09,0),Vector3(d.x-0.03,0.2,d.z-0.03),c.darkened(0.5))
			for i in int(d.z)*3:
				var z := (i+0.5)/3.0-d.z*0.5
				k.box(Vector3(0,0.1,z),Vector3(d.x-0.045,0.185,0.204),c)
			for side: int in [-1,1]:
				k.box(Vector3((d.x*0.5-0.087)*side,0.08,0),Vector3(0.13,0.2,d.z-0.05),c)
		POST:
			for side: int in [-1,1]:
				k.box(Vector3(0,side*1.05,0),Vector3(d.x-0.025,0.285,d.z-0.025),c)
			for z in int(d.z):
				for x in int(d.x):
					var axis := Vector3(x+0.5-d.x/2,0,z+0.5-d.z/2)
					k.drum(axis,0.385,1.84,c)
					for side: int in [-1,1]:
						k.drum(axis+Vector3.UP*side*0.785,0.464,0.18,c.darkened(0.115))
			_studs(k,d,c,0.01)
		BLOOM:
			# A repeatable flower plate with a stud in every centre.
			k.box(Vector3(0,-0.5,0),Vector3(d.x-0.034,0.19,d.z-0.034),Ink.COLORS[Ink.PINE])
			for z in int(d.z):
				for x in int(d.x):
					var axis := Vector3(x+0.5-d.x/2,0,z+0.5-d.z/2)
					k.drum(axis,0.136,0.89,Ink.COLORS[Ink.GREEN],Vector3.ZERO,false,-1,8)
					for i in 5:
						var radial := Vector3.RIGHT.rotated(Vector3.UP,i*TAU/5.0)
						k.drum(axis+radial*0.292+Vector3.UP*0.434,0.193,0.216,c,Vector3.ZERO,false,-1,8)
					k.drum(axis+Vector3.UP*0.495,0.306,0.195,Kit.GOLD)
			_studs(k,d,Kit.GOLD,0.01)
		RIBBED:
			k.box(Vector3.ZERO,Vector3(d.x-0.17,d.y-0.012,d.z-0.17),c.darkened(0.18))
			for side: int in [-1,1]:
				for i in int(d.x)*2:
					k.box(Vector3(i*0.5+0.25-d.x/2,0,side*(d.z/2-0.06)),Vector3(0.27,1.14,0.085),c)
				for i in int(d.z)*2:
					k.box(Vector3(side*(d.x/2-0.06),0,i*0.5+0.25-d.z/2),Vector3(0.085,1.14,0.27),c)
			_studs(k,d,c)
		AXLE:
			k.box(Vector3.ZERO,d-Vector3(0.02,0.012,0.128),c)
			for side: int in [-1,1]:
				for x in int(d.x):
					var hub := Vector3(x+0.5-d.x/2,0,side*(d.z/2-0.05))
					k.drum(hub,0.403,0.069,c.darkened(0.18),Kit.X)
					k.drum(hub+Vector3.BACK*side*0.033,0.315,0.027,c.lightened(0.09),Kit.X)
					k.box(hub+Vector3.BACK*side*0.047,Vector3(0.46,0.14,0.005),Kit.INK)
					k.box(hub+Vector3.BACK*side*0.044,Vector3(0.14,0.46,0.009),Kit.INK)
			_studs(k,d,c)
		_:
			k.box(Vector3.ZERO,d-Vector3.ONE*0.012,c,Vector3.ZERO,p.kind==11)
	k.pose = Transform3D.IDENTITY

static func _studs(k: Kit, d: Vector3, c: Color, inset := 0.006) -> void:
	if not _stud:
		_stud = Studs.mesh()
	for x in int(d.x):
		for z in int(d.z):
			k.shape(_stud,Vector3(x+0.5-d.x/2,d.y/2-inset,z+0.5-d.z/2),Vector3.ONE,c)

# An octagonal perimeter and a narrow chamfer catch the sun at every seam.
# The recess and studs fit inside the next brick without changing grid pitch.
static func _ring(x: float, y: float, z: float, r: float) -> PackedVector3Array:
	return PackedVector3Array([
		Vector3(-x+r,y,-z), Vector3(x-r,y,-z), Vector3(x,y,-z+r), Vector3(x,y,z-r),
		Vector3(x-r,y,z), Vector3(-x+r,y,z), Vector3(-x,y,z-r), Vector3(-x,y,-z+r)
	])

static func _band(k: Kit, a: PackedVector3Array, b: PackedVector3Array, c: Color) -> void:
	for i in 8:
		var j := (i+1)%8
		k.triangle(a[i],a[j],b[j],c)
		k.triangle(a[i],b[j],b[i],c)

static func _shell(k: Kit, dims: Vector3, c: Color) -> void:
	var half := dims*0.5-Vector3(0.012,0.006,0.012)
	var x := half.x
	var z := half.z
	var h := half.y
	var top := _ring(x-0.025,h,z-0.025,0.022)
	var high := _ring(x,h-0.025,z,0.04)
	var low := _ring(x,-h+0.025,z,0.04)
	var foot := _ring(x-0.025,-h,z-0.025,0.022)
	var mouth := _ring(x-0.15,-h,z-0.15,0.04)
	var inside := _ring(x-0.15,h-0.13,z-0.15,0.04)
	_band(k,high,top,c)
	_band(k,low,high,c)
	_band(k,foot,low,c.darkened(0.1))
	_band(k,mouth,foot,c)
	_band(k,inside,mouth,c.darkened(0.22))
	for i in range(1,7):
		k.triangle(top[0],top[i],top[i+1],c)
		k.triangle(inside[0],inside[i+1],inside[i],c.darkened(0.34))
