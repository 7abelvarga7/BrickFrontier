extends RefCounted

const Catalog := preload("res://src/core/brick_catalog.gd")
const Manifest := preload("res://src/core/planet_manifest.gd")
const VERSION := 2
const KINDS := ["structure","vehicle","settlement","landmark"]

static func _integer(value:Variant,low:=-2147483648,high:=2147483647) -> bool:
	if value is int:
		return value>=low and value<=high
	return value is float and is_finite(value) and floorf(value)==value and value>=low and value<=high

static func _triple(value:Variant) -> bool:
	return value is Vector3i or value is Array and value.size()==3 and _integer(value[0]) and _integer(value[1]) and _integer(value[2])

static func _name(value:Variant) -> bool:
	return value is String and not value.strip_edges().is_empty()

static func _normal(value:Variant) -> bool:
	return _triple(value) and absf(value[0])+absf(value[1])+absf(value[2])==1

static func _state(value:Variant) -> bool:
	if not value is Dictionary: return false
	for key:Variant in value:
		if key=="open":
			if not value[key] is bool: return false
		elif key=="legacy_offset":
			var offset:Variant = value[key]
			if not offset is Array or offset.size()!=3: return false
			for n:Variant in offset:
				if not (n is float or n is int) or not is_finite(n): return false
		else:
			return false
	return true

static func validate(doc:Dictionary) -> PackedStringArray:
	var issues := PackedStringArray()
	if not _integer(doc.get("version"),VERSION,VERSION):
		issues.append("Expected schema version 2")
	if not doc.get("kind") in KINDS or not _name(doc.get("id")):
		issues.append("Unknown blueprint kind or blank ID")
	if not _integer(doc.get("planet"),0,Manifest.NAMES.size()-1):
		issues.append("Unknown planet")
	if not _triple(doc.get("origin")) or not doc.get("landmark_protected") is bool:
		issues.append("Invalid origin or protection flag")
	if not doc.get("parts") is Array or not doc.get("sockets") is Array:
		issues.append("Expected parts and sockets arrays")
		return issues
	if doc.get("kind")=="vehicle":
		if not _integer(doc.get("class_id"),0,4) or not _integer(doc.get("bay"),0,2) or not _integer(doc.get("finish"),0,6):
			issues.append("Invalid vehicle class, bay or finish")
		if doc.parts.size()>128 or doc.get("origin")!=[0,0,0]:
			issues.append("Vehicle must have a local zero origin and at most 128 parts")
	if doc.get("kind") in ["landmark","settlement"]:
		_validate_site(doc,issues)
	var used := {}
	var known := {}
	for i:int in doc.parts.size():
		var p:Variant = doc.parts[i]
		if not p is Dictionary or not _integer(p.get("uid"),1) or used.has(int(p.uid)):
			issues.append("Invalid or duplicate UID at part %d"%i)
			continue
		used[int(p.uid)] = true
		if not _integer(p.get("part_id"),1):
			issues.append("Missing part ID at %d"%i)
		else:
			var id := int(p.part_id)
			if not known.has(id): known[id] = not Catalog.get_part(id).is_empty()
			if not known[id]: issues.append("Unknown part %d"%id)
		if not _triple(p.get("at")) or not _integer(p.get("rotation"),0,23):
			issues.append("Invalid placement at part %d"%i)
		if not _integer(p.get("color_id"),1,22) or not _state(p.get("state")):
			issues.append("Invalid color or state at part %d"%i)
	var names := {}
	for s:Variant in doc.sockets:
		if not s is Dictionary or not _name(s.get("name")) or names.has(s.name) or not _triple(s.get("at")) or not _normal(s.get("normal")):
			issues.append("Invalid or duplicate socket")
			continue
		names[s.name] = true
	return issues

static func _validate_site(doc:Dictionary,issues:PackedStringArray) -> void:
	var pad:Variant = doc.get("pad")
	if not pad is Array or pad.size()!=4 or not _integer(pad[0]) or not _integer(pad[1]) or not _integer(pad[2],1) or not _integer(pad[3],1):
		issues.append("Invalid site footprint")
	if not _integer(doc.get("surface_plate"),0,191) or not doc.get("markers") is Array or not doc.get("tracks") is Array or not doc.get("paths") is Array:
		issues.append("Missing or invalid site fields")
		return
	for marker:Variant in doc.markers:
		if not marker is Dictionary or not _name(marker.get("id")) or not _triple(marker.get("at")) or not marker.get("quest") is String:
			issues.append("Invalid site marker")
	for path:Variant in doc.paths:
		if not path is Array or path.size()<2:
			issues.append("Path needs two anchors")
			continue
		for point:Variant in path:
			if not _triple(point): issues.append("Invalid path anchor")
	for track:Variant in doc.tracks:
		if not track is Dictionary or not _triple(track.get("start")) or not _normal(track.get("heading")) or track.heading[1]!=0 or not _integer(track.get("piece"),0,4):
			issues.append("Invalid rail segment")

static func encode(doc:Dictionary) -> String:
	if not validate(doc).is_empty(): return ""
	return JSON.stringify(_wire(doc),"",true,true)

static func _wire(value:Variant) -> Variant:
	if value is Vector3i: return [value.x,value.y,value.z]
	if value is Dictionary:
		var record := {}
		for key:String in value.keys(): record[key] = _wire(value[key])
		return record
	if value is Array:
		var items:Array = []
		for element:Variant in value: items.append(_wire(element))
		return items
	return value

static func _normalize(value:Variant) -> Variant:
	if value is float and _integer(value): return int(value)
	if value is Dictionary:
		for key:String in value.keys():
			value[key] = _normalize(value[key])
	if value is Array:
		for i:int in value.size():
			value[i] = _normalize(value[i])
	return value

static func decode(text:String) -> Dictionary:
	var json := JSON.new()
	if json.parse(text)!=OK or not json.data is Dictionary:
		return {}
	var doc:Dictionary = _normalize(json.data)
	return doc if validate(doc).is_empty() else {}
