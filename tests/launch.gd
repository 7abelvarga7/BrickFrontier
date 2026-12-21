extends SceneTree
const Game:=preload("res://src/core/game.gd")

func _initialize()->void:
	call_deferred("_test")

func _test()->void:
	change_scene_to_file("res://main.tscn")
	await scene_changed
	var game:=current_scene as Game
	if not game.launchpad or not game.hud.menu:
		push_error("Missing launch menu")
		quit(1)
		return
	game._menu(true)
	game._menu(false)
	game._embark(false)
	await process_frame
	game._loaded=true
	game._pad_key(KEY_ESCAPE)
	assert(game.hud.menu and game.hud._page_name=="tools")
	game.hud._navigate("world")
	game.hud._ask("new","New world")
	game.hud.menu_back()
	assert(game.hud._page_name=="world")
	game.hud.menu_back()
	game._menu_action("inventory")
	assert(game.hud.inventory.visible and not game.hud.menu)
	game.hud.inventory.close()
	await process_frame
	assert(game.hud.menu)
	game._menu_action("studio")
	await process_frame
	assert(paused and not game.hud.visible)
	game.get_child(-1)._cancel()
	await process_frame
	await process_frame
	assert(game.hud.visible and game.hud.menu and not paused)
	game.hud.menu_back()
	print("Launch menu closed ",not game.hud.menu)
	quit(int(game.hud.menu))
