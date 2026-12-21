extends SceneTree
const Game:=preload("res://src/core/game.gd")
const Line:=preload("res://src/world/skyline_line.gd")

func _initialize()->void:
	_run.call_deferred()

func _run()->void:
	var line:=Line.new()
	var seen:Dictionary={}
	for tick in ceili(Line.PERIOD*4):
		line.update(tick*0.25)
		for id:int in [0,4]:
			var train:=line.trains[id]
			if train.time>=Line.DWELL:continue
			var index:=line._platform(train,train.origin)
			assert(line._waiting(index)==id)
			var pose:=line.coach(id,1)
			var lobby:=line.platforms[index]
			assert(absf(pose.origin.x-lobby.x)<5.51)
			assert(absf(absf(pose.origin.z-lobby.z)-3.5)<0.01)
			assert(line._lift(line._street(lobby))==index)
			seen[index]=true
	assert(seen.size()==16)
	var game:=Game.new()
	root.add_child(game)
	line=game.city.traffic.skyline
	line.update(1)
	game.player.position=line.platforms[2]+Vector3.RIGHT*4
	game.use()
	assert(game._riding() and not game.builder.visible and game.chase.current)
	line.update(12)
	line.step(game,0.1)
	assert(game.player.position.x>900)
	game.use()
	assert(line.requested and game._riding())
	line.update(22)
	line.step(game,0.1)
	assert(not game._riding() and game.player.visible and game.player.camera.current)
	assert(line._nearest(game.player.position)==4)
	game.free()
	print("M1 both directions, 16 platforms and player ride passed")
	quit()
