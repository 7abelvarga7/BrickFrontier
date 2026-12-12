extends RefCounted
const ROOT := "user://saves/"
const FORMAT := 1

static func write(data: Dictionary, slot := "frontier") -> bool:
	var dir := DirAccess.open("user://")
	if not dir.dir_exists("saves") and dir.make_dir("saves")!=OK:
		return false
	var path := ROOT+slot
	var file := FileAccess.open(path+".tmp",FileAccess.WRITE)
	if not file:
		return false
	var payload := var_to_bytes(data)
	var hash_ctx := HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(payload)
	file.store_32(FORMAT)
	file.store_buffer(hash_ctx.finish())
	file.store_buffer(payload)
	file.flush()
	var ok := file.get_error()==OK
	file.close()
	if not ok:
		return false
	if FileAccess.file_exists(path+".sav") and not _read(path+".sav").is_empty():
		if dir.rename(path+".sav",path+".bak")!=OK:
			return false
	return dir.rename(path+".tmp",path+".sav")==OK

static func _read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var file := FileAccess.open(path,FileAccess.READ)
	if not file or file.get_length()<37 or file.get_32()!=FORMAT:
		return {}
	var digest := file.get_buffer(32)
	var payload := file.get_buffer(file.get_length()-36)
	var hash_ctx := HashingContext.new()
	hash_ctx.start(HashingContext.HASH_SHA256)
	hash_ctx.update(payload)
	if digest!=hash_ctx.finish():
		return {}
	var data: Variant = bytes_to_var(payload)
	return data if data is Dictionary else {}

static func read(slot := "frontier") -> Dictionary:
	var result := _read(ROOT+slot+".sav")
	return _read(ROOT+slot+".bak") if result.is_empty() else result
