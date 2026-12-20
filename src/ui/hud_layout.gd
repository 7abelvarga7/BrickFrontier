extends RefCounted

static func label_visible(camera: Camera3D, at: Vector3) -> bool:
	if not camera or camera.is_position_behind(at):
		return false
	var p := camera.unproject_position(at)
	var area := camera.get_viewport().get_visible_rect()
	if not area.grow_individual(-130,-56,-130,-185).has_point(p):
		return false
	return not ((p.x<540 and p.y<190) or (p.x>area.size.x-315 and p.y<345) or (absf(p.x-area.size.x*0.5)<305 and p.y<128))
