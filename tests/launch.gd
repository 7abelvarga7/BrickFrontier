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
	print("Launch menu closed ",not game.hud.menu)
	quit(int(game.hud.menu))
