class_name UrbanPlanner
extends RefCounted

enum Ground { ROAD,SIDEWALK,PLAZA,PARK,GARDEN,COURTYARD,ALLEY,RAIL,WATER,LOT,RETAINING_WALL }
const LABELS:=["road","sidewalk","plaza","park","garden","courtyard","alley","rail","water","lot","retaining_wall"]
const DIRECTIONS: Array[Vector2i]=[Vector2i.UP,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.LEFT]

static func parcel(i:Vector2i,grid:Rect2i,bounds:Rect2i,inset:int,district:int,theme_id:String,use:String,height_tier:int,elevation:float) -> Dictionary:
	var neighbors:Array[Vector2i]=[]
	for d in DIRECTIONS:
		if grid.has_point(i+d): neighbors.append(i+d)
	# The variant index always changes on a cardinal edge; quotient values
	# separately select entrances and wings without repeating facade families.
	var variant:=posmod(i.x*5+i.y*3+district*8,8)
	var corner:bool=neighbors.size()<4 or variant%3==0
	return {"index":i,"district":district,"theme_id":theme_id,"bounds":bounds,
		"lot":bounds.grow(-inset),"street_edge":DIRECTIONS[variant%4],"corner":corner,
		"l_wing":corner and variant%2==0,"height_tier":height_tier,"neighbors":neighbors,
		"variant":variant,"use":use,"pocket":Rect2i(),"elevation":elevation}
