class_name ThemePack
extends Resource

@export var id:StringName=&"bricksburg"
@export var palettes:Array=[]
@export var brick_finishes:Dictionary={"abs":0.26,"roof":0.3,"stone":0.32}
@export var roof_rules:PackedStringArray
@export var flora:PackedInt32Array
@export var props:Dictionary
@export var road_finishes:Dictionary={"asphalt":"3d444e","sidewalk":"a6a9a2","paint":"fff1cf","divider":"ffc631"}
@export var ad_atlas:PackedStringArray
@export var vehicles:PackedInt32Array
@export var citizens:PackedInt32Array

func wall(district:int,seed_id:int)->String:
	var swatch:Array=palettes[posmod(district,palettes.size())]
	return swatch[posmod(seed_id,swatch.size())]

func complete()->bool:
	if id.is_empty() or palettes.is_empty() or roof_rules.is_empty() or flora.is_empty() or props.is_empty() or vehicles.is_empty() or citizens.is_empty() or ad_atlas.is_empty(): return false
	for row:Array in palettes:
		if row.is_empty(): return false
		for hue:String in row:
			if not Color.html_is_valid(hue): return false
	return road_finishes.has_all(["asphalt","sidewalk","paint","divider"])
