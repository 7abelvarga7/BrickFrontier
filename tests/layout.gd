extends SceneTree

const HUD := preload("res://src/ui/hud.gd")
const Builder := preload("res://src/building/builder.gd")
const Tray := preload("res://src/workshop/tray.gd")
var failures := 0
var checks := 0

func _initialize() -> void:
	run.call_deferred()

func verify(ok: bool, message: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(message)

func bounds(control: Control) -> Rect2:
	return control.get_global_transform_with_canvas()*Rect2(Vector2.ZERO,control.size)

func inside(control: Control, safe: Rect2) -> void:
	var box := bounds(control)
	verify(box.has_area() and safe.encloses(box),"%s outside safe area %s: %s"%[control.get_path(),safe,box])

func run() -> void:
	var viewport := SubViewport.new()
	viewport.size = Vector2i(1920,1080)
	root.add_child(viewport)
	var canvas := CanvasLayer.new()
	viewport.add_child(canvas)
	var hud := HUD.new()
	var builder := Builder.new()
	viewport.add_child(builder)
	canvas.add_child(hud)
	hud.bind_builder(builder)
	var tray := Tray.new()
	viewport.add_child(tray)
	tray.update_info(4,2,52,1,false,false,4)
	hud.inventory.open(false)
	hud.set_menu(true)
	# Exercise initial creation, live resize, portrait and a return to 16:9.
	for dimensions: Vector2i in [Vector2i(1920,1080),Vector2i(1366,768),Vector2i(1280,720),Vector2i(800,600),Vector2i(3440,1440),Vector2i(720,1280),Vector2i(1920,1080)]:
		viewport.size = dimensions
		for i in 3:
			await process_frame
		var safe := Rect2(Vector2.ZERO,Vector2(dimensions)).grow(-16*tray.surface.scale.x)
		var library := hud.inventory.get_node("LibraryPanel") as Panel
		var menu := hud._overlay.get_node("PausePanel") as Panel
		for panel: Control in [library,menu]:
			inside(panel,safe)
			verify(bounds(panel).get_center().distance_to(safe.get_center())<1.6,"off-center panel %s at %s"%[bounds(panel),dimensions])
		for control: Control in hud.inventory.tabs + hud.inventory.wells + hud.inventory.swatches:
			inside(control,bounds(library))
		inside(hud.inventory.search,bounds(library))
		inside(hud.inventory.scroll,bounds(library))
		for button in hud._buttons:
			inside(button,bounds(menu))
		for button: Button in tray.buttons.values():
			inside(button,safe)
		for button in tray.models:
			inside(button,safe)
		inside(tray.status,safe)
		inside(tray.surface.get_node("PartsDock"),safe)
		verify(bounds(tray.buttons[KEY_ENTER]).position.y>bounds(tray.status).end.y,"launch covered")
		verify(bounds(tray.models[0]).end.y<bounds(tray.surface.get_node("PartsDock")).position.y,"class bar overlaps parts")
		verify(bounds(tray.buttons[KEY_B]).end.x>safe.get_center().x,"workshop toolbar off-center")
		verify(bounds(hud.inventory.wells[9]).position.y>bounds(hud.inventory.scroll).end.y,"library hotbar covered")
	viewport.free()
	print("Responsive UI: %d checks, %d failures"%[checks,failures])
	quit(1 if failures else 0)
