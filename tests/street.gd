extends SceneTree
const Game:=preload("res://src/core/game.gd")
const Audit:=preload("res://src/world/city_qa_audit.gd")

func _initialize() -> void:
	run.call_deferred()

func run() -> void:
	var game:=preload("res://main.tscn").instantiate() as Game
	root.add_child(game)
	game._city_shuttle()
	game.climate.time=0
	for j in 1500:
		await process_frame
		if game._loaded and game.city.active.size()==210 and game.world.is_settled(): break
	var traffic:=game.city.traffic
	print("City audit ",Audit.sample(game.city.crowds)," cars ",traffic.car_count()," billboard materials ",game.city.Boards.cache.size())
	assert(game.city.active.size()==210 and game.city.posters.size()==14)
	assert(game.city.lamps.pools.visible_instance_count>0)
	assert(traffic.candidates.size()>0)
	var car:Dictionary=traffic.candidates.front()
	game.player.position=car.transform.origin
	game.use()
	assert(game.aboard and game.craft.get_meta("street_model")==car.id)
	var start:=game.craft.position
	var key:=InputEventKey.new()
	key.physical_keycode=KEY_W
	key.pressed=true
	Input.parse_input_event(key)
	for j in 64: await physics_frame
	key.pressed=false
	Input.parse_input_event(key)
	print("Street vehicle ",car.id," travelled ",start.distance_to(game.craft.position))
	assert(game.craft.position.distance_to(start)>1)
	var slot:="city_test_"+str(Time.get_ticks_usec())
	assert(game.save_world(slot) and game.load_world(slot))
	assert(game.aboard and game.craft.get_meta("street_model")==car.id)
	DirAccess.remove_absolute("user://saves/"+slot+".sav")
	game.dismount()
	game.free()
	await process_frame
	print("Street test passed")
	quit()
