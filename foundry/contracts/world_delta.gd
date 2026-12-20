class_name WorldDelta
extends RefCounted

const VERSION:=3
const KEYS:=["removed_cells","painted_cells","added_bricks","broken_props","collapsed_clusters","settled_rubble"]
var chunks:Dictionary={}
var quest_warning:=false

func chunk(i:Vector2i)->Dictionary:
	var key:="%d,%d"%[i.x,i.y]
	if not chunks.has(key):
		var d:Dictionary={"city_layout_version":VERSION}
		for field:String in KEYS: d[field]={}
		chunks[key]=d
	return chunks[key]

func save_data()->Dictionary:
	return {"city_layout_version":VERSION,"chunks":chunks.duplicate(true),"quest_warning":quest_warning}

func load_data(data:Dictionary)->void:
	chunks={}
	quest_warning=false
	if data.get("city_layout_version")!=VERSION or not data.get("chunks") is Dictionary: return
	quest_warning=data.get("quest_warning",false)==true
	for key:Variant in data.chunks:
		var record:Variant=data.chunks[key]
		if not key is String or not record is Dictionary: continue
		var copy:Dictionary={"city_layout_version":VERSION}
		for field:String in KEYS:
			copy[field]=record[field].duplicate(true) if record.get(field) is Dictionary else {}
		chunks[key]=copy
