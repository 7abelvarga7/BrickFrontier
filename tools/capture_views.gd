extends SceneTree
# Without a display use xvfb-run -a godot --rendering-method gl_compatibility -s tools/capture_views.gd
const Game:=preload("res://src/core/game.gd")
const VIEWS:=[
	["Day",0.48,Vector3(913,54,104),Vector3(904,35,0)],
	["Golden",0.715,Vector3(1090,78,180),Vector3(914,37,35)],
	["Night",0.91,Vector3(936,46,16),Vector3(896,38,96)],
	["Overhead",0.43,Vector3(970,480,100),Vector3(950,0,90)],
	["Close-Up",0.35,Vector3(903,20,10),Vector3(923,22,18)]
]

func _initialize()->void:
	_capture.call_deferred()

func _capture()->void:
	if DisplayServer.get_name()=="headless":
		printerr("Capture requires a display or xvfb-run")
		quit(1)
		return
	root.size=Vector2i(1920,1080)
	var game:=preload("res://main.tscn").instantiate() as Game
	root.add_child(game)
	game._city_shuttle()
	game.hud.hide()
	var cam:=Camera3D.new()
	cam.far=1550
	root.add_child(cam)
	var sheet:=Image.create(1920,720,false,Image.FORMAT_RGB8)
	var i:=0
	var label:=Label.new()
	label.position=Vector2(42,40)
	label.add_theme_font_size_override("font_size",48)
	label.add_theme_color_override("font_shadow_color",Color.BLACK)
	root.add_child(label)
	for view:Array in VIEWS:
		game.climate.time=view[1]
		game.climate.tick=1
		label.text=view[0]
		cam.make_current()
		cam.global_position=view[2]
		cam.look_at(view[3])
		for frame in 1000:
			await process_frame
			if frame>6 and game._loaded and game.city.queue.is_empty() and game.city.pending.is_empty() and game.world.is_settled(): break
		await RenderingServer.frame_post_draw
		var img:=root.get_texture().get_image()
		print(JSON.stringify({"view":view[0],"draw_calls":Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),"primitives":Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME),"active":game.city.active.size()}))
		img.convert(Image.FORMAT_RGB8)
		img.resize(640,360)
		sheet.blit_rect(img,Rect2i(0,0,640,360),Vector2i(i%3*640,360 if i>=3 else 0))
		i+=1
	game.free()
	quit(sheet.save_png("user://foundry.png"))
