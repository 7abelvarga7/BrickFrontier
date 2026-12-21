extends SceneTree
const Game:=preload("res://src/core/game.gd")
const Studio:=preload("res://foundry/foundry_studio.gd")
var failures:=0

func _initialize()->void:
	_run.call_deferred()

func check(ok:bool,label:String)->void:
	if not ok:
		failures+=1
		push_error(label)

func _run()->void:
	var game:=preload("res://main.tscn").instantiate() as Game
	root.add_child(game)
	if DisplayServer.get_name()!="headless":
		# Exercise city surfaces under the actual compatibility shader compiler.
		game.apply_preset(0)
		game._city_shuttle()
		game.set_physics_process(false)
		for frame in 100:
			await process_frame
			if game.city.active.has(Vector2i(7,7)): break
		check(game.city.active.has(Vector2i(7,7)),"render city lot")
		await RenderingServer.frame_post_draw
	var initial:=Studio.Profile.read(game)
	var before:=game.climate.time
	game._loaded=true
	game._pad_key(KEY_F10)
	await process_frame
	var studio:=game.get_child(-1) as Studio
	check(paused and studio!=null and not game.hud.visible,"F10 captures input")
	if not studio:
		quit(1)
		return
	for page in 4:
		studio._page(page)
		await process_frame
		check(studio.content.get_child_count()>4,"live page %d"%page)
	studio._look(1)
	await process_frame
	check(game.climate.get_meta("studio_warmth")==0.62,"Amber grade")
	studio._change("clouds",0.0)
	studio._change("bearing",75.0)
	studio._page(0)
	studio._time(0.5)
	studio._weather(2)
	studio._change("freeze",true)
	studio._change("tonemap_exposure",1.33)
	studio._change("gloss",0.7)
	studio._change("fov",65.0)
	await process_frame
	await process_frame
	check(is_equal_approx(game.climate.time,0.5) and game.climate.weather==2,"noon and snow")
	check(is_equal_approx(game.sky_env.tonemap_exposure,1.33) and is_equal_approx(game.player.camera.fov,65.0),"live exposure and FOV")
	check(game.climate.get_meta("studio_gloss")==0.7 and game.climate.get_meta("studio_speed")==0.0,"finish and freeze")
	check(not game.skyline.clouds.visible and is_equal_approx(game.sun.rotation.y,deg_to_rad(75.0)),"cloud and solar controls")
	studio._cancel()
	await process_frame
	check(is_equal_approx(Studio.Profile.read(game).warmth,initial.warmth),"grade restored")
	check(not paused and game.hud.visible,"resume after cancel")
	check(is_equal_approx(game.sky_env.tonemap_exposure,initial.tonemap_exposure) and absf(game.climate.time-before)<0.01,"cancel reverts preview")
	game.free()
	await process_frame
	print("Studio failures ",failures)
	quit(int(failures>0))
