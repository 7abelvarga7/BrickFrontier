extends RefCounted

static func label_visible(camera: Camera3D, at: Vector3) -> bool:
	if not camera or camera.is_position_behind(at):
		return false
	var p := camera.unproject_position(at)
	var area := camera.get_viewport().get_visible_rect()
	if not area.grow_individual(-130,-56,-130,-185).has_point(p):
		return false
	return not ((p.x<540 and p.y<190) or (p.x>area.size.x-315 and p.y<345) or (absf(p.x-area.size.x*0.5)<305 and p.y<128))

# Work in the viewport's logical space. Window stretching already accounts
# for DPI, so use the same transform for drawing, GUI picking and drag targets.
static func fit(surface: Control) -> void:
	var available := surface.get_viewport_rect().size
	if available.x<=0 or available.y<=0:
		return
	var ratio := minf(1.0,minf(available.x/1920.0,available.y/1080.0))
	surface.scale = Vector2.ONE*ratio
	surface.size = available/ratio
	surface.position = Vector2.ZERO
	surface.queue_redraw()

static func center_box(box: Control, dimensions: Vector2) -> void:
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	box.offset_left = -dimensions.x*0.5
	box.offset_right = dimensions.x*0.5
	box.offset_top = -dimensions.y*0.5
	box.offset_bottom = dimensions.y*0.5
