extends RefCounted

const Catalog := preload("res://src/core/brick_catalog.gd")
const Coords := preload("res://src/core/grid_coords.gd")

var doc: Dictionary
var occupied: Dictionary = {}
var histogram: Dictionary = {}
var extents: Dictionary = {}
var turns: Array[int] = []

func _init(id: String, planet: int, center: Vector2i, pad: Rect2i, landmark := false) -> void:
	for i: int in 4:
		turns.append(Coords.rotation(Basis(Vector3.UP,i*PI/2).orthonormalized()))
	doc = {"version":2,"kind":"landmark" if landmark else "settlement","id":id,"planet":planet,
		"origin":[center.x,33,center.y],"pad":[pad.position.x,pad.position.y,pad.size.x,pad.size.y],
		"surface_plate":33,"parts":[],"sockets":[],"tracks":[],"markers":[],"paths":[],"landmark_protected":landmark}

# Always address the lower bound. Refuse intersections before adding a UID,
# including along the edges of curved borders and layered tree canopies.
func put(id: int,x: int,y: int,z: int,color: int,yaw := 0) -> bool:
	var turn := posmod(yaw,4)
	if not extents.has(id):
		extents[id] = Catalog.get_part(id).extent
	var size: Vector3i = extents[id]
	if turn%2:
		size = Vector3i(size.z,size.y,size.x)
	for xx: int in range(x,x+size.x):
		for zz: int in range(z,z+size.z):
			for yy: int in range(y,y+size.y):
				if occupied.has(Vector3i(xx,yy,zz)):
					return false
	var uid: int = doc.parts.size()+1
	for xx: int in range(x,x+size.x):
		for zz: int in range(z,z+size.z):
			for yy: int in range(y,y+size.y):
				occupied[Vector3i(xx,yy,zz)] = uid
	doc.parts.append({"uid":uid,"part_id":id,"color_id":color,"at":[x,y,z],"rotation":turns[turn],"state":{}})
	histogram[id] = histogram.get(id,0)+1
	return true

func marker(id: String,x: int,y: int,z: int,quest := "") -> void:
	doc.markers.append({"id":id,"at":[x,y,z],"quest":quest})

func lamp(x: int,y: int,z: int) -> void:
	put(44,x,y,z,19)
	put(47,x,y+3,z,3)
	put(1088,x,y+6,z,21)
	put(45,x,y+9,z,3)

func bench(x: int,y: int,z: int) -> void:
	for side: int in [0,3]:
		put(9,x+side,y,z,19)
		put(9,x+side,y+1,z,19)
	put(20,x,y+2,z,20,1)
	put(30,x,y,z+1,19)
	put(30,x+2,y,z+1,19)
