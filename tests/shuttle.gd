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
	assert(game.hud.place=="MERIDIAN CITY" and game.player.position.y<15)
	assert(game.world.site_audit["Meridian City"].conflicts==0)
	assert(game.port.walkers.size()==12)
	print("City at arrival ",game.world.site_audit["Meridian City"])
	game.world.report_site_budget()
	game._pad_key(KEY_F7)
	assert(await _arrive(game))
	assert(game.hud.place=="TERRA PORT" and game.player.position.z<20)
	game.free()
	await process_frame
	print("Shuttle round trip passed")
	quit()
