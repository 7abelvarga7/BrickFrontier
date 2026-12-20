extends SceneTree
const HUD := preload("res://src/ui/hud.gd")
const Builder := preload("res://src/building/builder.gd")
const Lights := preload("res://src/world/city_lights.gd")
const Catalog := preload("res://src/core/brick_catalog.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var hud := HUD.new()
	var builder := Builder.new()
	root.add_child(builder)
	root.add_child(hud)
	hud.bind_builder(builder)
	var lib := hud.inventory
	lib.open(false)
	await process_frame
	assert(not lib.empty.visible)
	for card in lib.cards:
		assert(card.visible and card.icon)
	for i in Catalog.CATEGORIES.size():
		lib._category(i)
		var total := 0
		for card in lib.cards:
			if card.visible:
				total += 1
		assert(total==Catalog.ids(i).size())
	lib.search.text = "asdfghj"
	lib._query(lib.search.text)
	assert(lib.empty.visible)
	lib._category(-1)
	assert(not lib.empty.visible)
	lib.cards[43].pressed.emit()
	assert(builder.slots[0].part_id==44)
	lib.wells[7]._drop_data(Vector2.ZERO,lib.cards[40].entry)
	assert(builder.slots[7].part_id==41)
	var lights := Lights.new()
	root.add_child(lights)
	var sources := []
	for i in range(32,0,-1):
		sources.append(Vector3(i,17,0))
	sources.append(Vector4(80,21,0,20))
	lights.step(Vector3(0,17,0),1.0,sources)
	assert(lights.bulbs.size()==8)
	assert(lights.pools.visible_instance_count==33)
	for lamp in lights.bulbs:
		assert(lamp.visible and lamp.position.x<=8.0 and not lamp.shadow_enabled)
	lights.step(Vector3.ZERO,0,sources)
	assert(not lights.visible)
	print("Inventory All + 8 category counts, search clear, click and drop, light pooling passed")
	quit()
