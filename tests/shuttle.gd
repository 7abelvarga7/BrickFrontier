extends SceneTree
const Game := preload("res://src/core/game.gd")
const Main := preload("res://main.tscn")

func _initialize() -> void:
	_run.call_deferred()

func _arrive(game: Game) -> bool:
	var deadline := Time.get_ticks_msec()+30000
	while Time.get_ticks_msec()<deadline:
		await process_frame
		if game._loaded and game.world.is_settled():
			return true
	return false

func _run() -> void:
	var game := Main.instantiate() as Game
	root.add_child(game)
	assert(await _arrive(game))
	game._pad_key(KEY_F7)
	assert(await _arrive(game))
	assert(game.hud.place=="BRICKSBURG" and absf(game.player.position.y-13.2-preload("res://src/world/elevation_map.gd").offset(906,7))<1.6)
	while not game.city.pending.is_empty() or not game.city.queue.is_empty():
		await process_frame
	assert(game.city.active.size()==210)
	print("Streamed blocks ",game.city.active.size()," collision buckets ",game.city.obstacles.size())
	game.world.report_site_budget()
	game._pad_key(KEY_F7)
	assert(await _arrive(game))
	assert(game.hud.place=="CAPE SPACE" and game.player.position.z<20)
	game.free()
	await process_frame
	print("Shuttle round trip passed")
	quit()
