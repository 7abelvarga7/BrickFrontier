class_name WorldRecipe
extends RefCounted

const STAMPS:=["flatten_pad","river_canyon","lake_basin","impact_crater","mesa_plateau","volcano_caldera","arch_rock","cave_tunnel","coast_beach","rolling_hills"]

static func read(path:String)->Dictionary:
	if not FileAccess.file_exists(path): return {}
	var text:=FileAccess.get_file_as_string(path)
	if text.strip_edges().count("\n")>=119: return {}
	var data:Variant=JSON.parse_string(text)
	if not data is Dictionary: return {}
	for key:String in ["id","biome","theme"]:
		if not data.get(key) is String or not data[key].is_valid_identifier(): return {}
	if not ResourceLoader.exists("res://data/themes/%s_theme.tres"%data.theme): return {}
	if typeof(data.get("seed")) not in [TYPE_INT,TYPE_FLOAT] or not data.get("stamps") is Array: return {}
	if not is_finite(data.seed) or floorf(data.seed)!=data.seed: return {}
	for field:String in ["flora","lots","tiles"]:
		if not data.get(field,[]) is Array: return {}
		for id:Variant in data.get(field,[]):
			if not id is String or not id.is_valid_identifier(): return {}
	for s:Variant in data.stamps:
		if not s is Dictionary or s.get("kind") not in STAMPS: return {}
		for key:String in ["x","z","radius","height"]:
			if typeof(s.get(key)) not in [TYPE_INT,TYPE_FLOAT] or not is_finite(s[key]): return {}
		if s.radius<=0: return {}
	return data
