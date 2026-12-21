extends Node3D

const Grid := preload("res://src/core/grid.gd")
const Stream := preload("res://src/world/stream.gd")
const Player := preload("res://src/player/controller.gd")
const Builder := preload("res://src/building/builder.gd")
const Hud := preload("res://src/ui/hud.gd")

const Archive := preload("res://src/core/archive.gd")
const Terrain := preload("res://src/world/terrain.gd")
var climate := preload("res://src/world/climate.gd").new()
const Rail := preload("res://src/vehicles/rail.gd")
var rail := Rail.new()
var expedition := preload("res://src/core/expedition.gd").new()
var sound := preload("res://src/core/sound.gd").new()
var planets: Dictionary = {}
const Profile:=preload("res://foundry/studio_profile.gd")
const Atlas:=preload("res://src/world/map_atlas.gd")
const MapPanel:=preload("res://src/ui/world_map.gd")
const MissionsPanel:=preload("res://src/ui/missions_menu.gd")
const Solar:=preload("res://src/world/solar_system.gd")
var missions:=preload("res://src/core/missions.gd").new()
var atlas:=Atlas.new()
var panel:Control
var solar:Solar
var _transit:=-1.0
var _landing_point:=Vector3.ZERO
var _sample_time:=0.0
var _completed:=0
var survival := false
var ore := 0
var gems := 0
var stock := 10
var message_time := 0.0
var restoring := false
var port := preload("res://src/world/port.gd").new()
var skyline := preload("res://src/world/skyline.gd").new()
var world := Stream.new()
var player := Player.new()
var builder := Builder.new()
var hud := Hud.new()
var sun := DirectionalLight3D.new()
var sky_env := Environment.new()
var _loaded := false
const Migration := preload("res://src/core/migrate_v1.gd")
var bus := preload("res://src/core/event_bus.gd").new()
var landmark_protected := true


const Metro := preload("res://src/world/metropolis.gd")
var city:Metro
var foundation_restore:Dictionary={}
signal quest_warning(text:String)

const Launchpad:=preload("res://src/ui/launchpad.gd")
var launchpad:Launchpad

func _ready() -> void:
	preload("res://src/ui/stud_font.gd").install()
	Input.joy_connection_changed.connect(_pad_connection)
	for id in Input.get_connected_joypads():
		Pad.connect_device(id,true)
	add_child(bus)
	world.bus = bus
	builder.bus = bus
	_lighting()
	add_child(world)
	add_child(port)
	port.populate(world)
	add_child(rail)
	_install_routes()
	add_child(sound)
	expedition.populate(port)
	missions.setup(port,world)
	builder.changed.connect(player.pilot.reach)
	builder.changed.connect(func(placed: bool) -> void: sound.play("snap" if placed else "pop"))
	add_child(skyline)
	add_child(climate)
	add_child(bench)
	add_child(chase)
	chase.far = 1550
	hud.controls = NORMAL
	Engine.max_fps = 60
	player.world = world
	add_child(player)
	builder.world = world
	builder.player = player
	add_child(builder)
	var canvas := CanvasLayer.new()
	add_child(canvas)
	canvas.add_child(hud)
	hud.bind_builder(builder)
	hud.atlas=atlas
	Profile.add_controls(hud._pages.audio,self)
	hud._pages.audio.move_child(hud._pages.audio.get_child(1),-1)
	hud.preset_selected.connect(apply_preset)
	hud.resume_requested.connect(_menu.bind(false))
	hud.menu_action.connect(_menu_action)
	hud.inventory.visibility_changed.connect(func()->void:
		if not hud.inventory.visible:
			_tool_closed.call_deferred("inventory"))
	hud.reset_requested.connect(_reset)
	hud.sync_requested.connect(_sync)
	hud.reflections.connect(func(enabled: bool) -> void: sky_env.ssr_enabled = enabled)
	hud.restart.connect(_renderer)
	apply_preset(1)
	preload("res://foundry/foundry_studio.gd").restore(self)
	# Renderer recovery is a one-shot boot path. A later scene reload must
	# start cleanly even though the process still has its original arguments.
	var tree:=get_tree()
	var next_start:String=tree.get_meta("frontier_start","resume" if "--resume-renderer" in OS.get_cmdline_user_args() else "title")
	if tree.current_scene==self and scene_file_path=="res://main.tscn":
		tree.set_meta("frontier_start","title")
		if next_start=="resume" and not load_world("renderer_resume"):
			next_start="title"
	_menu(false)
	if tree.current_scene==self and scene_file_path=="res://main.tscn" and next_start=="title":
		launchpad=Launchpad.new()
		hud.add_child(launchpad)
		launchpad.embark.connect(_embark)
		launchpad.options.connect(_menu.bind(true))
		_menu(false)
	world.advance(player.position,player.camera.global_position if not aboard else chase.position)

func _pad_connection(id: int, connected: bool) -> void:
	var lost := id==Pad.device and not connected
	Pad.connect_device(id,connected)
	if lost and _loaded and not bench.visible:
		_menu(true)

func _sync(mode: int) -> void:
	set_meta("vsync",mode)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if mode==0 else (DisplayServer.VSYNC_ADAPTIVE if mode==1 else DisplayServer.VSYNC_DISABLED))
	Engine.max_fps = 0 if mode==2 else 60

func _renderer() -> void:
	if DisplayServer.get_name()=="headless":
		return
	if not save_world("renderer_resume"):
		return
	var method := "mobile" if RenderingServer.get_current_rendering_method()=="forward_plus" else "forward_plus"
	OS.set_restart_on_exit(true,PackedStringArray(["--rendering-method",method,"--path",ProjectSettings.globalize_path("res://"),"--","--resume-renderer"]))
	get_tree().quit()

func _lighting() -> void:
	var sky := ShaderMaterial.new()
	sky.shader = preload("res://src/shaders/firmament.gdshader")
	sky_env.background_mode = Environment.BG_SKY
	sky_env.sky = Sky.new()
	sky_env.sky.sky_material = sky
	sky_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	sky_env.ambient_light_energy = 0.68
	sky_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	sky_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	sky_env.tonemap_white = 4.0
	sky_env.sdfgi_enabled = false
	sky_env.volumetric_fog_enabled = false
	sky_env.fog_enabled = false
	sky_env.glow_enabled = true
	sky_env.glow_intensity = 0.16
	sky_env.glow_bloom = 0.0
	sky_env.glow_hdr_threshold = 1.95
	sky_env.ssao_radius = 0.75
	sky_env.ssao_intensity = 0.85
	sky_env.adjustment_enabled = true
	sky_env.adjustment_saturation = 0.91
	sky_env.fog_light_color = Color("c1e3f8")
	sky_env.fog_sky_affect = 0.15
	var environment := WorldEnvironment.new()
	environment.environment = sky_env
	preload("res://foundry/day_night_rig.gd").configure(sky_env)
	add_child(environment)
	sun.rotation_degrees = Vector3(-45.0, -34.0, 0.0)
	sun.light_color = Color("fff0d5")
	sun.light_energy = 1.92
	sun.shadow_bias = 0.095
	sun.directional_shadow_blend_splits = true
	sun.directional_shadow_fade_start = 0.78
	sun.shadow_blur = 1.35
	sun.shadow_normal_bias = 1.45
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)

func apply_preset(index: int) -> void:
	var distance := 10 if index == 0 else Grid.RADIUS
	world.configure(distance, [12.0, 30.0, 36.0][index])
	player.camera.far = 1550.0
	sky_env.ssao_enabled = index != 0 and RenderingServer.get_current_rendering_method()=="forward_plus"
	sky_env.glow_enabled = index != 0
	world._material.set_shader_parameter("view_distance",float(distance*Grid.CHUNK))
	sun.shadow_enabled = index != 0
	sun.directional_shadow_max_distance = 78.0 if index == 2 else 52.0
	get_viewport().msaa_3d = Viewport.MSAA_2X if index == 2 else Viewport.MSAA_DISABLED
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if index == 1 and RenderingServer.get_current_rendering_method()!="gl_compatibility" else Viewport.SCREEN_SPACE_AA_DISABLED
	hud.set_preset(index)

func _riding()->bool:
	return is_instance_valid(city) and city.traffic.skyline.riding()

func _end_ride()->void:
	if _riding():city.traffic.skyline.leave(self)

func _reset() -> void:
	_end_ride()
	if rail.driving:
		_train(false)
	_tools_off()
	if aboard:
		dismount()
	if bench.visible:
		workshop(false)
	player.reset()
	_loaded = false
	_menu(false)

func _embark(resume:bool)->void:
	if resume and not load_world():
		launchpad.hint.text="Save unavailable. Start a new expedition."
		return
	if not resume:
		survival=launchpad.survival
		_mode()
	launchpad.hide()
	launchpad.queue_free()
	launchpad=null
	_menu(false)

var _menu_tool:=""

func _menu_back()->void:
	if hud.menu:
		hud.menu_back()
	else:
		_menu(true)

func _tool_closed(tool:String)->void:
	if _menu_tool==tool:
		_menu_tool=""
		if not hud.menu:
			_menu(true)

func _studio_done()->void:
	hud.configure_menu(_can_build(),sky_env.ssr_enabled)
	hud._resume_btn.grab_focus()

func _can_build()->bool:
	return _loaded and not (aboard or bench.visible or rail.driving or rail.editing or hud.tailoring or hud.book or _riding())

func _menu_action(action:String)->void:
	match action:
		"map","missions":_open_panel(action)
		"fullscreen":
			_pad_key(KEY_F11)
		"studio":
			var studio:=preload("res://foundry/foundry_studio.gd").new()
			studio.tree_exited.connect(_studio_done,CONNECT_DEFERRED|CONNECT_ONE_SHOT)
			add_child(studio)
		"new","title":
			var tree:=get_tree()
			tree.set_meta("frontier_start",action)
			if tree.reload_current_scene()!=OK:
				tree.set_meta("frontier_start","title")
				hud._status.text="Could not restart the expedition."
		"quit":
			get_tree().quit()
		"save":
			if _loaded:
				save_world()
				hud._status.text=hud.notice
			else:
				hud._status.text="Wait for the terrain to finish loading."
		"load":
			if load_world():
				_menu(false)
			else:
				hud._status.text=hud.notice
		"stats","sample":
			_menu(false)
			_pad_key(KEY_F3 if action=="stats" else KEY_F8)
		_:
			if not _can_build():return
			_menu(false)
			if action in ["inventory","workshop","suit","guide","rail"]:
				_menu_tool=action
			if action=="inventory":
				hud.inventory.open(Pad.active)
			else:
				_pad_key({"workshop":KEY_B,"suit":KEY_U,"guide":KEY_M,"rail":KEY_N,
					"shuttle":KEY_F7,"mode":KEY_F6,"weather":KEY_H}.get(action,0))

func _menu(open: bool) -> void:
	if not open and hud.menu and has_meta("studio_defaults"):Profile.persist(self)
	if launchpad:
		hud.set_menu(true)
		builder.visible=false
		launchpad.visible=not open
		hud.title_settings(open)
		hud.configure_menu(false,sky_env.ssr_enabled)
		if not open:launchpad.first.grab_focus()
		return
	if open:
		if hud.menu:return
		_menu_tool=""
		if hud.inventory.visible:hud.inventory.close()
		if bench.visible:workshop(false)
		if rail.editing or hud.tailoring or hud.book:_tools_off()
		hud.configure_menu(_can_build(),sky_env.ssr_enabled)
	if hud.menu!=open:
		sound.play("ui")
	hud.set_menu(open)
	builder.visible = not (open or aboard or bench.visible or rail.driving or rail.editing or hud.tailoring or _riding())
	if craft:
		craft.freeze = open
	sound.pause_mix(open)

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready() and not launchpad and not panel and not solar and _transit<0:
		Pad.triggers=[false,false]
		_menu(true)

func _process(delta: float) -> void:
	if _transit>=0:
		_advance_jump(delta)
		return
	if solar:return
	if _loaded and not launchpad:
		var old:=atlas.tier
		atlas.step(delta if not hud.menu else 0.0,player.position,expedition.beacons.size(),_completed)
		if old!=atlas.tier:tell("Map Survey Upgraded · Tier %d"%atlas.tier)
		if not hud.menu:
			missions.step(delta,player.position,city.editor.delta if is_instance_valid(city) else null)
			hud.refinery=missions.refinery_pct*100
			hud.survival_summary="Fuel %d    ·    Parts %d/6    ·    J Mission %d"%[missions.fuel_refined,missions.parts.size(),missions.active] if survival else ""
			_sample_time-=delta
			if _sample_time<=0:
				_sample_time=0.25
				atlas.rings=missions.search_rings(atlas.tier)
				atlas.track(rail)
				_completed=0
				for card:Dictionary in missions.get_cards():_completed+=int(card.completed)
	world.advance(player.position,player.camera.global_position if not aboard else chase.position)
	var probe := Grid.brick_at(player.position)
	probe.y = 0
	if not _loaded and world.block(probe)!=Grid.UNKNOWN:
		# Spawn on the highest brick if the player built over the start point.
		if not restoring:
			var cell := Grid.plate_at(player.position)
			for y in range(Grid.LAYERS*3-1,-1,-1):
				cell.y = y
				if world.occupied.has(cell) or world.block(Grid.base(cell))>0:
					player.position.y = (y+1)*Grid.PLATE_HEIGHT
					break
		restoring = false
		_loaded = true
		if hud.menu and not launchpad:hud.configure_menu(_can_build(),sky_env.ssr_enabled)
	skyline.position = get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else player.position
	if is_instance_valid(city):
		city.traffic.player_vehicle=craft
		city.traffic.walker=player if not aboard else null
		city.step(delta if not hud.menu else 0.0,skyline.position,climate.night,port.lamps)
	if _loaded and not hud.menu and not hud.book and not hud.inventory.visible:
		if world.planet==0 and world.generation>=2:
			hud.place = "BRICKSBURG" if Rect2(60,-840,1800,1680).has_point(Vector2(player.position.x,player.position.z)) else "CAPE SPACE"
		_pad_step(delta)
		_activities(delta)
		if aboard:
			if craft.orbit and not craft.orbit_dismissed and DisplayServer.get_name()!="headless":
				_open_solar()
				return
			if craft.freeze:
				craft.freeze = false
			_follow(delta)
		if bench.visible:
			hud.notice = bench.caption
			message_time = 1.0
		climate.step(delta,player.position,sun,sky_env,skyline,port)
		if world.get_meta("road_weather",-1)!=climate.weather:
			world.set_meta("road_weather",climate.weather)
		message_time -= delta
		if message_time<=0:
			hud.notice = ""
		var collected := port.animate(player.position,delta)
		hud.gold += collected
		var result := expedition.update(port,hud,player.position)
		if result:
			tell(result)
		if result or collected:
			sound.play("chime")
		if is_instance_valid(city) and not (aboard or bench.visible or rail.driving or rail.editing or hud.tailoring):
			city.traffic.skyline.step(self,delta)
		hud.heading = -chase.global_rotation.y if aboard or rail.driving or _riding() else -player.rotation.y
		hud.point = Vector2(player.position.x,player.position.z)
		if builder.visible:
			hud.piece = builder.label()
			builder.aim()
	hud.building = builder.visible and not hud.book and not hud.inventory.visible
	hud.update_stats(world, builder.slot, player.flying, _loaded, builder.target != null)

func _physics_process(delta: float) -> void:
	if _loaded and not hud.menu and not hud.inventory.visible:
		if aboard or bench.visible or rail.driving or hud.book or hud.tailoring or _riding():
			return
		var fall := -player.velocity.y
		player.step(delta)
		if survival and player.grounded and fall>24:
			hud.hearts -= 1
			if hud.hearts<=0:
				hud.hearts = 5
				_reset()

func _unhandled_input(event: InputEvent) -> void:
	if panel or solar or _transit>=0:return
	if hud.inventory.visible:
		return
	if _loaded and not hud.menu and _tool_input(event):
		return
	if bench.visible and not hud.menu and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE,KEY_B]:
			workshop(false)
			_tool_closed("workshop")
		elif event.keycode==KEY_ENTER:
			if not _workshop_info():
				return
			var pad := Vector3(0,Terrain.GROUND*Grid.HEIGHT+2,-14)
			if bench.choice==2 and world.planet==0:
				pad = Vector3(-76,Terrain.WATER+2,-44)
			if world.block(Grid.brick_at(pad))==Grid.UNKNOWN:
				pad = player.position+Vector3.UP*3
			_menu_tool=""
			workshop(false)
			launch(bench.choice,pad)
		else:
			bench.edit(event,builder)
			_workshop_info()
			hud.notice = bench.caption
			sound.play("ui")
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				_menu_back()
				return
			KEY_F3:
				hud.profiler = not hud.profiler
				hud.queue_redraw()
				return
			KEY_F8:
				hud.begin_sample()
				return
			KEY_F10:
				if hud.menu and not launchpad and hud._page_name!="confirm":
					_menu_action("studio")
				elif _loaded and not hud.menu:
					add_child(preload("res://foundry/foundry_studio.gd").new())
				return
			KEY_F11:
				var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
				DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
				return
	if hud.menu or not _loaded:
		return
	if bench.visible:
		return
	if aboard:
		if event is InputEventMouseMotion:
			manual_look=1.6
			var motion:=_motion(event.relative)
			ship_yaw -= motion.x*0.003
			ship_pitch = clampf(ship_pitch-motion.y*0.003,-1.36,0.52)
		elif event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_E: dismount()
				KEY_DELETE:
					craft.destroy_vehicle()
					dismount()
					craft.queue_free()
					craft = null
					port.rover.show()
					port.skiff.show()
				KEY_V: chase_distance = 8.0 if chase_distance>10 else 14.0
				KEY_O:
					if craft.orbit:
						_open_solar()
						return
					destination = (destination+1)%4
					if destination==world.planet:
						destination = (destination+1)%4
				KEY_ENTER: travel(destination)
				KEY_K:
					var berth := _dock_point()
					if berth.is_finite() and craft.spaceworthy():
						craft.position = berth
						craft.linear_velocity = Vector3.ZERO
						craft.landing = false
				KEY_F5: save_world()
				KEY_F9: load_world()
		return
	if event is InputEventMouseMotion:
		player.look(_motion(event.relative))
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT: _build(false)
			MOUSE_BUTTON_RIGHT: _build(true)
			MOUSE_BUTTON_WHEEL_UP: builder.select(builder.slot - 1)
			MOUSE_BUTTON_WHEEL_DOWN: builder.select(builder.slot + 1)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_O:_open_panel("map")
			KEY_J:_open_panel("missions")
			KEY_F7: _city_shuttle()
			KEY_B: workshop(true)
			KEY_E: use()
			KEY_X:
				var flag:=false
				for side:int in [-1,1]:
					if player.position.distance_to(port.position+Vector3(side*8,0,10))<5:flag=true
				var vein:bool=builder.target!=null and builder.target.id==Terrain.FUEL and Terrain.is_fuel(Grid.base(builder.target.cell),world.planet)
				tell(expedition.scan(port,player.position) if flag else missions.scan_at(player.position,vein))
				sound.play("chime")
			KEY_L: _switch()
			KEY_N: _rail_tool()
			KEY_U:
				hud.tailoring = true
				_customize()
			KEY_M:
				hud.book = true
				sound.play("ui")
			KEY_F:
				if not survival:
					player.toggle_flight()
			KEY_F5: save_world()
			KEY_F9: load_world()
			KEY_F6:
				survival = not survival
				_mode()
			KEY_H:
				climate.set_weather((climate.weather+1)%3)
				tell(["Clear weather","Rain","Snow"][climate.weather])
			KEY_C:
				if event.ctrl_pressed and not survival:
					tell("Copied %d pieces around the cursor" % builder.copy_nearby())
				else:
					craft_parts()
			KEY_V:
				if event.ctrl_pressed and not survival:
					tell("Blueprint built" if builder.paste() else "Aim at a clear surface with a copied blueprint")
				else:
					player.third = not player.third
					player.view()
			KEY_Q: builder.kind = wrapi(builder.kind+(-1 if event.shift_pressed else 1),0,builder.Parts.KINDS.size())
			KEY_TAB: builder.size_id = (builder.size_id+1)%builder.Parts.SIZES.size()
			KEY_R:
				if event.ctrl_pressed and event.shift_pressed and not survival:
					_repair_block()
				else: builder.rotate_part(Vector3.UP)
			KEY_T: builder.rotate_part(Vector3.RIGHT)
			KEY_G: builder.rotate_part(Vector3.BACK)
			KEY_SPACE: player.jump()
			KEY_Z, KEY_Y:
				if event.ctrl_pressed and not survival:
					if not builder.history(event.keycode == KEY_Y or event.shift_pressed):
						tell("No safe edit available. Move clear of the edited cells.")
			KEY_0: builder.select(10)
			_:
				if event.keycode >= KEY_1 and event.keycode <= KEY_9:
					builder.select(event.keycode - KEY_0)

func tell(text: String) -> void:
	hud.notice = text
	message_time = 4
	hud.queue_redraw()

func _mode() -> void:
	world.landmark_protected = survival and landmark_protected
	builder.reset_history()
	hud.mode = "SURVIVAL" if survival else "CREATIVE"
	if survival:
		player.flying = false
	tell(hud.mode+"    ·    "+inventory())

func inventory() -> String:
	return "%d ore     %d crystals     %d parts     C  Craft" % [ore,gems,stock]

func craft_parts() -> void:
	if survival and ore>=2:
		ore -= 2
		stock += 8
	tell(inventory())

func _repair_block()->void:
	if world.planet!=0: return
	builder.aim()
	var point:=player.position
	if builder.target and not builder.target.city.is_empty(): point=builder.target.city.position
	var i:=preload("res://world/bricksburg_plan.gd").index_at(point.x,point.z)
	if is_instance_valid(city) and city.active.has(i):
		if city.editor.restore_block(i):
			builder._record_city(true)
			tell("Block restored")
		else: tell("No damage on this block")
		return
	var restored:=0
	for cell:Vector3i in foundation_restore.keys():
		if player.occupies(cell) or world.block(cell)!=0: continue
		var clear:=true
		for layer in 3:
			if world.occupied.has(Vector3i(cell.x,cell.y*3+layer,cell.z)): clear=false
		if clear and world.edit(cell,foundation_restore[cell]):
			restored+=1
			foundation_restore.erase(cell)
	if restored: builder.reset_history()
	tell("Restored %d foundation bricks"%restored)

func _build(place: bool) -> void:
	if builder.painting:
		builder.paint()
		return
	if survival and place and stock<1:
		tell("Mine two blocks and press C to craft parts")
		return
	builder.aim()
	if not builder.target:
		return
	var id := builder.target.id
	var foundation:=world.planet==0 and not place and not world.occupied.has(builder.target.cell) and port.foundation(Grid.base(builder.target.cell))
	if survival and foundation:
		tell("Port foundation    ·    Mine the meadow beyond the buildings")
		return
	var placed := world.occupied.has(builder.target.cell)
	var mined:=Grid.base(builder.target.cell)
	var target_point:Vector3=builder.target.city.position if id==255 and not builder.target.city.is_empty() else Vector3(mined)
	if not builder.build(place): return
	atlas.mark_edit(Vector2(target_point.x,target_point.z),Color("fff2ac") if place else Color("b45745"))
	if not place and not placed and id!=255:missions.on_mine(id,false,mined)
	if foundation:
		for cell:Vector3i in builder._undo.back().terrain:
			foundation_restore[cell]=id
		var warning:="Quest area changed. Ctrl+Shift+R restores the port foundation."
		quest_warning.emit(warning)
		tell(warning)
	if survival:
		if place:
			stock -= 1
		elif id==255:
			pass # Salvage comes from the editor drop signal.
		elif placed:
			stock += 1
		else:
			ore += 1
			if id==Terrain.VEINS[world.planet]:
				gems += 1
		tell(inventory())

func capture() -> void:
	var state := world.snapshot()
	var remaining: Array[bool] = []
	for coin in port.coins:
		remaining.append(coin.visible)
	if is_instance_valid(city):
		state.city_layout_version=3
		city.editor.delta.quest_warning=not foundation_restore.is_empty()
		state.world_delta=city.editor.save_data()
	state.coins = remaining
	state.rail = rail.save()
	if rail.visible:
		state.rail_built = true
	planets[world.planet] = state

func save_world(slot := "frontier") -> bool:
	capture()
	var state := {"planet":world.planet,"worlds":planets,"point":player.position,"yaw":player.rotation.y,
		"pitch":player.camera.rotation.x,"flying":player.flying,"time":climate.time,"weather":climate.weather,
		"gold":hud.gold,"hearts":hud.hearts,"flags":hud.flags,"survival":survival,"ore":ore,"gems":gems,
		"missions":expedition.save(),"plans":bench.plans,"garage":bench.save_garage(),"stock":stock,"blueprint":builder.clipboard}
	if craft:
		state.vehicle = {"index":craft.kind,"transform":craft.transform,"pilot":aboard,"landing":craft.landing,"design":craft.design}
	if craft and craft.has_meta("street_model"):
		state.vehicle.street_model = craft.get_meta("street_model")
	if _riding():state.point=city.traffic.skyline.landing
	state.train_driver = rail.driving
	state.foundation_restore=foundation_restore.duplicate()
	state.schema_version = 2
	state.settings=Profile.export_settings(self)
	state.missions_v2=missions.save()
	state.map_state=atlas.save()
	state.city_layout_version=3
	state.hotbar = builder.save_bar()
	state.active_slot = builder.active_slot
	state.landmark_protected = landmark_protected
	var packed := Migration.pack(state)
	var ok := not packed.is_empty() and Archive.write(packed,slot)
	tell("World and blueprint saved" if ok else "Could not save world")
	return ok

func _install_routes() -> void:
	_end_ride()
	if is_instance_valid(city):
		city.free()
	world.city_blocked = Callable()
	world.city_pick=Callable()
	world.city_editor_bridge=null
	climate.events=null
	world.traffic=null
	if world.planet==0 and world.generation>=2:
		city=Metro.new()
		add_child(city)
		world.city_blocked=city.blocked
		world.city_pick=city.pick_ray
		world.city_editor_bridge=city.editor
		climate.events=city.editor.events
		world.traffic=city.traffic
		city.traffic.build_cells=world.occupied
		var state:Dictionary=planets.get(0,{})
		if state.get("city_layout_version",0)==3: city.editor.load_data(state.get("world_delta",{}))
		city.editor.drop.connect(func(_at:Vector3,_material:String)->void:
			missions.on_mine(255,true,Grid.brick_at(_at))
			if survival: stock+=1)
		city.editor.impact.connect(func(at:Vector3,_strength:float)->void:
			atlas.mark_edit(Vector2(at.x,at.z),Color("b45745"))
			if player.position.distance_squared_to(at)<1600: sound.play("pop"))
	world.plan_sites()
	rail.install_routes(world.routes)
	atlas.setup(world,city if is_instance_valid(city) else null)

func visit(id: int) -> void:
	var state: Dictionary = planets.get(id,{})
	var previous := world.planet
	world.restore(state,id)
	world.protected.clear()
	port.free()
	port = preload("res://src/world/port.gd").new()
	add_child(port)
	port.populate(world,id)
	if aboard and craft:
		port.skiff.visible = craft.kind!=3
		port.rover.visible = craft.kind!=0
	expedition.populate(port)
	missions.setup(port,world)
	rail.restore(state.get("rail",{}))
	_install_routes()
	rail.visible = id==0 or state.has("rail_built") or not world.routes.is_empty()
	bus.planet_changed.emit(previous,id)
	if id!=0 and not rail.visible:
		rail.speed = 0
	player.gravity = Terrain.GRAVITY[id]
	climate.tick = 1.0
	hud.place = Terrain.NAMES[id].to_upper()
	destination = (id+1)%4
	builder.reset_history()
	if state.has("coins"):
		for i in port.coins.size():
			port.coins[i].visible = state.coins[i]
	player.reset()
	_loaded = false

func load_world(slot := "frontier") -> bool:
	var state := Migration.upgrade(Archive.read(slot))
	if not state.has("worlds") or not state.has("point"):
		tell("No readable save found")
		return false
	if rail.driving:
		_train(false)
	if aboard:
		dismount()
	if craft:
		craft.free()
		craft = null
	builder.load_bar(state.get("hotbar",[]))
	builder.activate(state.get("active_slot",0))
	landmark_protected = state.get("landmark_protected",true)
	bench.plans = state.get("plans",bench.plans)
	bench.load_garage(state.get("garage",{}))
	expedition.restore(state.get("missions",{}))
	missions.restore(state.get("missions_v2",{}))
	atlas.restore(state.get("map_state",{}))
	if state.has("settings"):Profile.apply_settings(self,state.settings)
	_dress()
	foundation_restore=state.get("foundation_restore",{})
	planets = state.worlds
	visit(state.planet)
	player.position = state.point
	player.rotation.y = state.yaw
	player.camera.rotation.x = state.pitch
	climate.time = state.time
	climate.set_weather(state.weather)
	hud.gold = state.gold
	hud.hearts = state.hearts
	hud.flags = state.flags
	ore = state.ore
	gems = state.gems
	stock = state.stock
	survival = state.survival
	_mode()
	player.flying = state.flying
	if state.has("vehicle"):
		var vehicle: Dictionary = state.vehicle
		var plan: Array = bench.plans[vehicle.index]
		bench.plans[vehicle.index] = vehicle.design
		launch(vehicle.index,vehicle.transform.origin,true)
		bench.plans[vehicle.index] = plan
		craft.transform = vehicle.transform
		craft.landing = vehicle.landing
		if is_instance_valid(city) and vehicle.has("street_model"):
			var id:int=vehicle.street_model
			if id in range(13) and id!=10:
				if not craft.design.is_empty() and craft.design[0].has("fleet"):
					craft.set_meta("street_model",id)
				else:
					StreetCar.fit(craft,id,city.traffic.model(id))
		if not vehicle.pilot:
			dismount()
			player.position = state.point
			player.flying = state.flying
	if state.get("train_driver",false):
		_train(true)
	builder.clipboard = state.blueprint
	restoring = true
	tell("World restored")
	return true

const Design := preload("res://src/vehicles/design.gd")
const StreetCar := preload("res://src/vehicles/street_car.gd")
const Craft := preload("res://src/vehicles/craft.gd")
const Bench := preload("res://src/vehicles/bench.gd")
const NORMAL := "WASD  Move     E  Use     B  Workshop     I  Inventory     P  Paint     R T G  Rotate     M  Codex"
var bench := Bench.new()
var craft: Craft
var aboard := false
var destination := 1
var chase := Camera3D.new()
var ship_pitch := -0.28
var chase_distance := 12.0
var lead:=Vector3.ZERO
var driver:Player.Pilot
var manual_look:=0.0
var ship_yaw := 0.0

func _workshop_info() -> bool:
	var plan: Array = bench.plans[bench.choice]
	hud.workshop_id = bench.choice
	hud.workshop_cursor = "Anchor   %s      Mirror   %s" % [bench.cursor,"ON" if bench.paired else "OFF"]
	var config := Design.stats(plan)
	bus.plan_changed.emit(bench.choice,bench.bays[bench.choice],config)
	var problem := Design.diagnosis(config)
	var price := ceili(plan.size()/4.0)
	if survival and problem.is_empty() and (stock<price or gems<1):
		problem = "Need %d parts and 1 crystal" % price
	hud.workshop_status = problem if problem else "Ready to launch"
	hud.notice = bench.caption
	hud.queue_redraw()
	return problem.is_empty()

func workshop(open: bool) -> void:
	if open:
		bench.position = player.position+Vector3.UP*320
		bench.show_plan(builder)
		_workshop_info()
	else:
		bench.hide()
		builder.activate(builder.active_slot)
		hud.workshop_id = -1
		hud.context = ""
		player.camera.current = true
		hud.controls = NORMAL
		hud.notice = ""
	builder.visible = not open

func _starter(index: int, at: Vector3) -> void:
	var plan: Array = bench.plans[index]
	bench.plans[index] = Design.starter(index)
	launch(index,at,true)
	bench.plans[index] = plan

func launch(index: int, at: Vector3, free := false) -> bool:
	var plan: Array = bench.plans[index]
	var stats := Design.stats(plan)
	if not free and Design.diagnosis(stats):
		tell(Design.diagnosis(stats))
		return false
	var price := ceili(plan.size()/4.0)
	if survival and not free and (stock<price or gems<1):
		tell("Crafting requires %d parts and one mined crystal" % price)
		return false
	if survival and not free:
		gems -= 1
		stock -= price
	if craft:
		craft.free()
	craft = Craft.new()
	world.craft=craft
	craft.assemble(plan,index,world,player.gravity)
	if not free:missions.on_launch(index,stats,plan!=Design.starter(index))
	craft.position = at
	if index==2:
		craft.rotation.y = PI/2 if at.x<0 else -PI/2
	craft.piloted = true
	add_child(craft)
	bus.vehicle_ready.emit(craft)
	port.rover.visible = index!=0
	port.skiff.visible = index not in [1,3,4] and (at-port.skiff.global_position).length()>6
	aboard = true
	player.hide()
	ship_yaw = 0
	ship_pitch = -0.28
	_vehicle_controls()
	chase.current = true
	builder.hide()
	_follow(1)
	return true

func _seat_driver()->void:
	if is_instance_valid(driver):driver.free()
	if not craft.road_drive:return
	for part:Dictionary in craft.design:
		if part.get("type","") not in ["Seat","Cockpit"]:continue
		var perch:Vector3=part.pos
		var shrink:=0.49
		if part.has("fleet"):
			var id:int=Design.RoadPlan.Road.FLEET[part.fleet]
			if id==2:return
			shrink=0.48
			perch=Vector3(0.36,0.45,Design.RoadPlan.Road.cab_front(id)+0.85)
			if id in [7,8]:
				perch=Vector3(0.69,0.585,-3.84)
				shrink=0.65
			perch*=Design.RoadPlan.Road.VEHICLE_SCALE
		elif part.get("bucket",false):
			shrink=0.65
			perch+=Vector3(-0.49,-0.05,0.08)
		else:
			perch+=Vector3(-0.39,-0.40,0.0)
		driver=Player.Pilot.new()
		craft.chassis.add_child(driver)
		driver.dress(expedition.COLORS[expedition.suit[0]])
		driver.scale*=shrink
		driver.position=perch-Vector3.UP*0.39*shrink
		driver.seated(0)
		return

func _vehicle_controls() -> void:
	lead=Vector3.ZERO
	manual_look=0
	_seat_driver()
	hud.controls = ["W S  Drive    Space  Brake    A D  Steer    Shift  Boost","W  Accelerate    Space / Ctrl  Pitch    A D  Turn","W S  Propeller    A D  Rudder","Space / Ctrl  Rise / land    W S  Thrust    A D  Turn    Shift  Boost","Space / Ctrl  Collective    W S  Fly    A D  Turn"][craft.kind]+"    E  Exit"

func dismount() -> void:
	if is_instance_valid(driver):driver.free()
	aboard = false
	if craft:
		craft.piloted = false
		# Try both doors and the rear before falling back to the roof.
		var bounds:AABB=craft.envelope
		player.position=craft.position+Vector3.UP*(bounds.end.y+0.45)
		for local:Vector3 in [Vector3(bounds.end.x+1,0,0),Vector3(bounds.position.x-1,0,0),Vector3(0,0,bounds.end.z+1)]:
			var exit_point:=craft.transform*local+Vector3.UP*0.45
			if player.can_stand(exit_point):
				player.position=exit_point
				break
		player.velocity = Vector3.ZERO
		player.flying = not survival and (craft.orbit or _dock_point().is_finite())
	player.show()
	player.view()
	player.camera.current = true
	builder.show()
	hud.controls = NORMAL

func _chase_view(pivot: Vector3, goal: Vector3, dt: float) -> void:
	var eye := chase.position.lerp(goal,1.0-exp(-10.0*dt))
	var arm := eye-pivot
	if arm.length_squared()<0.1 or Vector2(arm.x,arm.z).length_squared()<0.001:
		arm = goal-pivot
	if world.city_pick.is_valid() and pivot.x>=46:
		var surface:Dictionary=world.city_pick.call(pivot,arm.normalized(),arm.length())
		if not surface.is_empty():
			arm=arm.limit_length(maxf(0.35,pivot.distance_to(surface.position)-0.35))
	var wall := preload("res://src/building/ray.gd").cast(pivot,arm,arm.length(),world.solid,true)
	if wall and wall.normal!=Vector3i.ZERO:
		var boundary := (Vector3(wall.cell)+Vector3(0.5,0.5,0.5)+Vector3(wall.normal)*0.5)*Grid.UNIT
		var axis := wall.normal.abs().max_axis_index()
		var t := (boundary[axis]-pivot[axis])/arm[axis]
		arm = arm.limit_length(maxf(0.45,arm.length()*t-0.24))
	chase.position = pivot+arm
	chase.look_at(pivot)

func _follow(dt: float) -> void:
	player.position = craft.position
	if craft.road_drive:
		manual_look=maxf(0,manual_look-dt)
		var speed:=craft.linear_velocity.length()
		if manual_look<=0 and speed>4:
			ship_yaw=lerp_angle(ship_yaw,0.0,1.0-exp(-2.2*dt))
		# Predict the bend without steering the camera while the player looks around.
		var ahead:=craft.linear_velocity.rotated(Vector3.UP,craft.yaw_speed*0.34)
		ahead.y=0
		var target:=(ahead*0.085).limit_length(2.8) if manual_look<=0 else Vector3.ZERO
		lead=lead.lerp(target,1.0-exp(-5.4*dt))
		if is_instance_valid(driver):driver.seated(craft.steer_angle*2.35,dt)
	var facing := Basis(Vector3.UP,craft.rotation.y+ship_yaw)*Basis(Vector3.RIGHT,ship_pitch)
	var pivot := craft.position+Vector3.UP*float(craft.get_meta("eye",maxf(1.1,craft.envelope.end.y+0.35)))
	pivot+=lead
	var boom := chase_distance+minf(craft.linear_velocity.length()*0.06,2.4)
	_chase_view(pivot,pivot+Vector3.UP*0.3+facing.z*boom,dt)
	if craft.spaceworthy() and not craft.landing:
		if _dock_point().is_finite():
			tell("Orbital marker   ·   K  Dock above the asteroid    ·    E  Leave skiff")
			return
		if craft.orbit: tell("In orbit    ·    O  Destination    %s    ·    Enter  Approach" % ["Terra Port","Luna - Moth Vale","Pyros - Sun Vault","Aurelia - Vesper"][destination])

func _dock_point() -> Vector3:
	for point: Vector3 in port.DOCKS:
		if craft.position.distance_to(point)<14:
			return point+Vector3.UP*(craft.clearance+0.25)
	return Vector3.INF

func travel(id:int,animate:=true)->bool:
	if id<0 or id>=Terrain.NAMES.size() or not aboard or not craft.spaceworthy() or not craft.orbit or id==world.planet:
		return false
	if _transit>=0:return false
	if survival and id!=0 and not missions.consume_fuel(1):
		var message:="Refine one Star-Fuel at Repairs before departure"
		if solar:
			solar.warning=message
			solar._card()
		else:tell(message)
		return false
	if animate and DisplayServer.get_name()!="headless":
		if not solar:_open_solar()
		destination=id
		solar.select(id)
		_transit=0
		solar.journey=0
		sound.play("chime")
		return true
	if solar:_close_solar()
	return _transfer(id)

func _transfer(id:int)->bool:
	capture()
	craft.freeze = true
	visit(id)
	craft.last_safe = Vector3.INF
	craft.position = Vector3(0,68,-14)
	if world.generation>=2 and id in [1,3]:
		craft.position=Vector3(-56 if id==1 else 56,45,0)
	if world.generation>=2 and id==2: craft.position=Vector3(18,55,-60)
	player.position = craft.position
	craft.linear_velocity = Vector3.ZERO
	craft.gravity = player.gravity
	craft.landing = true
	craft.orbit = false
	restoring = true
	_follow(1)
	return true

func use() -> void:
	if is_instance_valid(city) and city.traffic.skyline.use(self):return
	var p := player.position
	if builder.target and world.toggle_door(builder.target.cell,player):
		sound.play("snap")
		return
	var speech:=missions.use_at(p,port)
	if speech.is_empty():speech=expedition.talk(port,p,hud)
	if speech:
		sound.play("chime")
		tell(speech)
		return
	if rail.visible and rail.vehicles[0].position.distance_to(p)<6.5:
		_train(true)
		return
	if craft and craft.position.distance_to(p)<7:
		aboard = true
		craft.piloted = true
		_vehicle_controls()
		player.hide()
		chase.current = true
		builder.hide()
		_follow(1)
	elif port.skiff.visible and p.distance_to(port.skiff.global_position)<7:
		_starter(3,port.skiff.global_position+Vector3.UP*2)
	elif port.rover.visible and p.distance_to(port.rover.global_position)<6:
		_starter(0,port.rover.global_position+Vector3.UP*2)
	elif is_instance_valid(city) and p.x>48:
		var car:Dictionary=city.traffic.promote(p)
		if car.is_empty():
			tell("Move within 6 m of a street vehicle    ·    E / Y  Drive")
			return
		var pose:Transform3D=car.transform
		# Promote the same fleet recipe that appears in the road model picker.
		# Keep the current workshop bay intact.
		var stored:Array=bench.plans[0]
		bench.plans[0]=Design.RoadPlan.new().plan(Design.RoadPlan.Road.FLEET.find(car.id))
		launch(0,pose.origin+Vector3.UP*2,true)
		bench.plans[0]=stored
		craft.set_meta("street_model",car.id)
		pose.origin.y+=craft.clearance
		craft.transform=pose
		_follow(1)
	else:
		tell("B  Vehicle workshop    ·    E  Board at the rover or launchpad")

func _activities(dt: float) -> void:
	var engine := ""
	var speed := player.velocity.length()
	if rail.visible:
		rail.step(dt,clampf(player._axis(KEY_W,KEY_S)+Pad.drive(),-1,1) if rail.driving else 0.0)
	if rail.driving:
		var cab := rail.vehicles[0]
		player.position = cab.position
		_chase_view(cab.position+Vector3.UP*2,cab.position+cab.basis.z.rotated(Vector3.UP,ship_yaw)*11+Vector3.UP*clampf(4-ship_pitch*10,2,15),dt*0.6)
		speed = rail.speed
	elif aboard:
		speed = craft.linear_velocity.length()
		engine = ["rover","prop","rover","jet","prop"][craft.kind]
	var driving:=aboard and craft.road_drive
	sound.step(dt,engine,speed,player.grounded and not aboard and not rail.driving and not _riding(),rail.driving)
	sound.mix_world(dt,craft if driving else null,climate.weather if world.planet==0 else 0,
		is_instance_valid(city) and player.position.x>60 and player.position.y<110,_riding())

func _train(enter: bool) -> void:
	rail.driving = enter
	player.visible = not enter
	builder.visible = not enter
	if enter:
		ship_yaw = 0.0
		ship_pitch = -0.3
		chase.current = true
		chase.position = rail.vehicles[0].position+Vector3.UP*7+rail.vehicles[0].basis.z*11
		hud.controls = "W  Drive     S  Brake     H  Whistle     L  Switch     E  Leave train"
	else:
		player.position = rail.vehicles[0].position+rail.vehicles[0].basis.x*3+Vector3.UP
		player.velocity = Vector3.ZERO
		player.camera.current = true
		hud.controls = NORMAL

func _switch() -> void:
	tell("Points switched   ·   Gold marks the active route" if rail.switch_near(player.position) else "Move closer to a junction")
	sound.play("snap")

func _dress() -> void:
	var s := expedition.suit
	player.pilot.dress(expedition.COLORS[s[0]],s[1],s[2],s[3],s[4])

func _customize() -> void:
	_dress()
	builder.hide()
	player.pilot.show()
	chase.current = true
	chase.position = player.position-player.basis.z*5+Vector3.UP*2.2
	chase.look_at(player.position+Vector3.UP*1.7)
	hud.controls = "1   Suit     2   Hair / helmet     3   Visor     4   Badge     5   Jetpack     U   Done"
	hud.context = "Pilot outfitter    ·    Changes are included in F5 saves"

func _tools_off() -> void:
	rail.editing = false
	rail.cursor_model.hide()
	hud.context = ""
	hud.controls = NORMAL
	hud.tailoring = false
	hud.book = false
	player.camera.current = true
	builder.show()
	player.view()

func _rail_tool() -> void:
	rail.visible = true
	rail.editing = true
	builder.hide()
	rail.cursor_model.show()
	builder.aim()
	if builder.target:
		rail.snap_cursor(builder.target.cell+builder.target.normal)
	hud.controls = "Q  Segment    R  Turn    Space  Lay    F  Aim start    K  Train    L  Switch    N  Done"
	_rail_label()

func _rail_label() -> void:
	hud.context = "%s    ·    %s   →   %s     1–4  Cargo / Seats / Tank / Logs    Del  Remove    C  Paint    Z  Undo    %d cars" % [Rail.PIECES[rail.piece],rail.cursor,rail.heading,rail.consist.size()]

func _tool_input(event: InputEvent) -> bool:
	if not (rail.driving or rail.editing or hud.tailoring or hud.book or _riding()):
		return false
	if (rail.driving or _riding()) and event is InputEventMouseMotion:
		var motion:=_motion(event.relative)
		ship_yaw -= motion.x*0.003
		ship_pitch = clampf(ship_pitch-motion.y*0.003,-1.1,0.2)
		return true
	if rail.editing and event is InputEventMouseMotion:
		return false
	if not (event is InputEventKey and event.pressed and not event.echo):
		return true
	var key: Key = event.keycode
	if hud.book:
		if key in [KEY_M,KEY_ESCAPE]:
			hud.book = false
			_tool_closed("guide")
		return true
	if _riding():
		match key:
			KEY_E:use()
			KEY_ESCAPE:_menu(true)
			KEY_F5:save_world()
			KEY_F9:load_world()
		return true
	if rail.driving:
		match key:
			KEY_E: _train(false)
			KEY_H: sound.play("whistle")
			KEY_L: _switch()
			KEY_ESCAPE: _menu(true)
			KEY_F5: save_world()
		return true
	if key==KEY_ESCAPE or (key==KEY_N and rail.editing) or (key==KEY_U and hud.tailoring):
		var tool:="suit" if hud.tailoring else "rail"
		_tools_off()
		_tool_closed(tool)
		return true
	if hud.tailoring:
		if key>=KEY_1 and key<=KEY_5:
			var i := key-KEY_1
			var suit := expedition.suit
			suit[i] = (suit[0]+1)%expedition.COLORS.size() if i==0 else not suit[i]
			_customize()
			sound.play("ui")
		return true
	match key:
		KEY_Q: rail.piece = (rail.piece+1)%Rail.PIECES.size()
		KEY_R: rail.heading = Vector3i(rail.heading.z,0,-rail.heading.x)
		KEY_F: _rail_tool()
		KEY_SPACE:
			if survival and stock<=0:
				tell("Craft parts with C before laying track")
			elif rail.extend(rail.piece):
				stock -= 1 if survival else 0
				sound.play("snap")
			else:
				tell("Use an open endpoint or a matching track direction")
		KEY_L: _switch()
		KEY_K:
			var nearest := Vector3i.MAX
			var best := INF
			for node: Vector3i in rail.links:
				var d := Vector3(node-rail.cursor).length()
				if d<best:
					best = d
					nearest = node
			rail.deploy(nearest)
			tell("Train deployed at the nearest rail joint")
		KEY_1,KEY_2,KEY_3,KEY_4:
			if not rail.couple(key-KEY_0):
				tell("Maximum train length reached")
		KEY_DELETE: rail.uncouple()
		KEY_C: rail.cycle_paint()
		KEY_Z:
			if not rail.undo_track():
				tell("No unused track to undo")
	_rail_label()
	return true

const Pad := preload("res://src/core/pad.gd")
var pad_repeat := 0.0
var pad_direction := Vector2i.ZERO

func _pad_key(key: int, shift := false, ctrl := false) -> void:
	if key==0:
		return
	var action := InputEventKey.new()
	action.pressed = true
	action.keycode = key as Key
	action.shift_pressed = shift
	action.ctrl_pressed = ctrl
	_unhandled_input(action)

func _input(event: InputEvent) -> void:
	if _transit>=0 or solar or panel:
		_modal_input(event)
		return
	# Keep releases even when a menu consumes the rest of the input.
	if event is InputEventJoypadButton or event is InputEventJoypadMotion:
		if event is InputEventJoypadButton and event.pressed and event.device!=Pad.device:
			Pad.select_device(event.device)
		if event.device!=Pad.device: return
		if event is InputEventJoypadButton and event.pressed: Pad.active=true
		if event is InputEventJoypadMotion and event.axis in [JOY_AXIS_TRIGGER_LEFT,JOY_AXIS_TRIGGER_RIGHT]:
			if event.axis_value<0.24 or hud.inventory.visible or hud.menu or not _loaded:
				Pad.edge(int(event.axis==JOY_AXIS_TRIGGER_RIGHT),event.axis_value)
				return
	if _loaded and not hud.menu and ((builder.visible and not hud.book) or hud.inventory.visible):
		if hud.build_input(event):
			get_viewport().set_input_as_handled()
			return
		if hud.inventory.visible:
			return
	if event is InputEventKey or event is InputEventMouseButton:
		Pad.active = false
	if not (event is InputEventJoypadMotion or event is InputEventJoypadButton):
		return
	if event.device!=Pad.device:
		return
	if event is InputEventJoypadMotion:
		if absf(event.axis_value)>0.32:
			Pad.active = true
		if event.axis!=JOY_AXIS_TRIGGER_LEFT and event.axis!=JOY_AXIS_TRIGGER_RIGHT:
			return
		var right: bool = event.axis==JOY_AXIS_TRIGGER_RIGHT
		if not Pad.edge(int(right),event.axis_value) or not _loaded or hud.menu:
			return
		if bench.visible:
			_pad_key(KEY_PAGEUP if right else KEY_PAGEDOWN)
		elif rail.editing:
			_pad_key(KEY_L if right else KEY_F)
		elif builder.visible and not (hud.book or hud.tailoring or aboard or rail.driving):
			_build(right)
		return
	if not event.pressed:
		return
	Pad.active = true
	var button: int = event.button_index
	if hud.menu:
		if button==JOY_BUTTON_START and launchpad and launchpad.visible:
			var focus:=get_viewport().gui_get_focus_owner()
			if focus is Button and launchpad.is_ancestor_of(focus):focus.pressed.emit()
			else:launchpad.first.grab_focus()
			get_viewport().set_input_as_handled()
		elif button in [JOY_BUTTON_START,JOY_BUTTON_B]:
			_menu_back()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if not _loaded:
		return
	if bench.visible:
		if Pad.held(JOY_BUTTON_LEFT_SHOULDER) and button!=JOY_BUTTON_LEFT_SHOULDER:
			match button:
				JOY_BUTTON_A: _pad_key(KEY_Q)
				JOY_BUTTON_B: _pad_key(KEY_TAB)
				JOY_BUTTON_X: _pad_key(KEY_R)
				JOY_BUTTON_Y: _pad_key(KEY_C)
				JOY_BUTTON_BACK: _pad_key(KEY_BACKSPACE,true)
				JOY_BUTTON_RIGHT_SHOULDER: _pad_key(KEY_L)
				JOY_BUTTON_DPAD_UP: _pad_key(KEY_W)
				JOY_BUTTON_DPAD_DOWN: _pad_key(KEY_S)
				JOY_BUTTON_DPAD_LEFT: _pad_key(KEY_A)
				JOY_BUTTON_DPAD_RIGHT: _pad_key(KEY_D)
				JOY_BUTTON_LEFT_STICK: _pad_key(KEY_I)
				JOY_BUTTON_RIGHT_STICK: _pad_key(KEY_X)
		elif button!=JOY_BUTTON_LEFT_SHOULDER:
			_pad_key(Pad.GARAGE.get(button,0))
	elif hud.book or hud.tailoring:
		if button in [JOY_BUTTON_BACK,JOY_BUTTON_START,JOY_BUTTON_B]:
			_pad_key(KEY_ESCAPE)
		elif hud.tailoring:
			_pad_key({JOY_BUTTON_A:KEY_1,JOY_BUTTON_X:KEY_2,JOY_BUTTON_Y:KEY_3,JOY_BUTTON_LEFT_SHOULDER:KEY_4,JOY_BUTTON_RIGHT_SHOULDER:KEY_5}.get(button,0))
	elif button==JOY_BUTTON_START:
		_pad_key(KEY_F10 if Pad.held(JOY_BUTTON_BACK) else KEY_ESCAPE)
	elif rail.editing:
		_pad_key(Pad.TRACK.get(button,0))
	elif rail.driving or _riding():
		_pad_key({JOY_BUTTON_Y:KEY_E,JOY_BUTTON_X:KEY_H,JOY_BUTTON_A:KEY_L,JOY_BUTTON_BACK:KEY_F5}.get(button,0))
	elif aboard:
		if button==JOY_BUTTON_RIGHT_STICK:
			ship_yaw = 0.0
			ship_pitch = -0.28
		_pad_key({JOY_BUTTON_Y:KEY_E,JOY_BUTTON_RIGHT_SHOULDER:KEY_V,JOY_BUTTON_DPAD_UP:KEY_O,JOY_BUTTON_DPAD_RIGHT:KEY_ENTER,JOY_BUTTON_DPAD_DOWN:KEY_K,JOY_BUTTON_BACK:KEY_F5}.get(button,0))
	elif button==JOY_BUTTON_BACK:
		return
	elif Pad.held(JOY_BUTTON_BACK):
		_pad_key({JOY_BUTTON_RIGHT_STICK:KEY_F7,JOY_BUTTON_A:KEY_X,JOY_BUTTON_B:KEY_V,JOY_BUTTON_X:KEY_C,JOY_BUTTON_Y:KEY_U,JOY_BUTTON_DPAD_UP:KEY_F5,JOY_BUTTON_DPAD_DOWN:KEY_F9,JOY_BUTTON_DPAD_RIGHT:KEY_O,JOY_BUTTON_DPAD_LEFT:KEY_L}.get(button,0))
	elif button in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
		builder.activate(builder.active_slot+(1 if button==JOY_BUTTON_RIGHT_SHOULDER else -1))
	elif button==JOY_BUTTON_B and not player.flying:
		_pad_key(KEY_Z,false,true)
	elif button!=JOY_BUTTON_B:
		_pad_key(Pad.FOOT.get(button,0))

func _pad_step(dt: float) -> void:
	hud.pad_hint = ""
	if Pad.device<0 or hud.book or hud.tailoring:
		return
	if bench.visible:
		var stick := Pad.move()
		var dir := Vector2i.ZERO
		if absf(stick.x)>0.6:
			dir.x = int(signf(stick.x))
		elif absf(stick.y)>0.6:
			dir.y = int(signf(stick.y))
		pad_repeat -= dt
		if dir!=Vector2i.ZERO and (pad_direction!=dir or pad_repeat<=0):
			pad_repeat = 0.34 if pad_direction!=dir else 0.16
			if dir.x:
				_pad_key(KEY_1+wrapi(bench.choice+dir.x,0,5))
			else:
				_pad_key(KEY_J,dir.y<0)
		pad_direction = dir
		return
	var look := Pad.look()*minf(dt,0.05)
	if builder.visible and not aboard and not rail.driving and Pad.held(JOY_BUTTON_BACK):
		look*=0.35
	if aboard or rail.driving or _riding():
		if look!=Vector2.ZERO:manual_look=1.6
		ship_yaw -= look.x*3.1
		ship_pitch = clampf(ship_pitch-look.y*2.35,-1.36,0.52)
	elif look!=Vector2.ZERO:
		player.look(look*Vector2(1270,940))
	if not Pad.active or _riding():
		return
	if builder.visible and Pad.held(JOY_BUTTON_BACK):
		hud.pad_hint = "A  Scan    B  View    X  Craft    Y  Outfit    RS  Fine aim   Start  Studio   D-pad  Switch / Save / Load / Map"
	elif rail.driving:
		hud.pad_hint = "RT  Drive    LT  Brake    X  Whistle    A  Switch    Y  Exit"
	elif rail.editing:
		hud.pad_hint = "RB  Segment    X  Turn    A  Lay    Y  Train    D-pad  Cars    LB  Remove    B  Done"
	elif aboard:
		hud.pad_hint = "RT / LT  Drive    LS  Steer    X  Boost    A  Brake    Y  Exit" if craft.kind==0 else "RT / LT  Thrust    LS  Turn    A / B  Lift    Y  Exit"
	else:
		hud.pad_hint = "A Jump   Y Use   LT/RT Break/Place   X Rotate   LB/RB Slots   ↑ Parts   ↓ Paint   B Undo"

func _city_shuttle() -> void:
	_end_ride()
	if world.planet!=0 or world.generation<2:
		tell("Bricksburg shuttle runs on new Terra Port worlds")
		return
	var inbound := player.position.x<60
	player.reset()
	if inbound:
		player.position = Vector3(906,14+preload("res://src/world/elevation_map.gd").offset(906,7),7)
		player.rotation.y = PI
		player.camera.rotation.x = -0.08
	player.view()
	_loaded = false
	world.advance(player.position,player.camera.global_position)
	tell("Bricksburg   ·   M1 lift 38 m west, under station   ·   F7 return" if inbound else "Cape Space   ·   F7 to visit Bricksburg")

func _motion(v:Vector2)->Vector2:
	return v*float(get_meta("sensitivity",1.0))*Vector2(1,-1 if get_meta("invert_y",false) else 1)

func _open_panel(action:String)->void:
	if not _can_build() or panel:return
	if action=="map":
		var map:=MapPanel.new()
		map.atlas=atlas
		map.player=Vector2(player.position.x,player.position.z)
		map.center=map.player
		map.goal=hud.markers[0]
		map.can_jump=not survival or expedition.beacons.has(0)
		map.jump.connect(_pad_travel)
		panel=map
	else:
		var menu:=MissionsPanel.new()
		menu.missions=missions
		panel=menu
	_menu(true)
	hud._overlay.hide()
	hud.get_parent().add_child(panel)

func _close_panel()->void:
	panel.hide()
	panel.queue_free()
	panel=null
	_menu(false)

func _pad_travel(p:Vector2)->void:
	_close_panel()
	player.reset()
	player.position=Vector3(p.x,13.2+preload("res://world/bricksburg_plan.gd").sample_height(p.x,p.y),p.y)
	player.view()
	_loaded=false
	world.advance(player.position,player.camera.global_position)

func _open_solar()->void:
	if solar:return
	solar=Solar.new()
	solar.origin=world.planet
	solar.relays=expedition.beacons
	solar.survival=survival
	solar.fuel=missions.fuel_refined
	solar.select(destination)
	add_child(solar)
	craft.freeze=true
	hud.hide()
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _close_solar()->void:
	solar.queue_free()
	solar=null
	chase.current=true
	craft.orbit_dismissed=true
	craft.freeze=false
	hud.show()
	Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _modal_input(event:InputEvent)->void:
	var key:=int(event.keycode) if event is InputEventKey and event.pressed and not event.echo else -1
	var joy:=int(event.button_index) if event is InputEventJoypadButton and event.pressed else -1
	var close:=key==KEY_ESCAPE or joy in [JOY_BUTTON_B,JOY_BUTTON_START]
	if _transit>=0:
		if key==KEY_SPACE:_advance_jump(4)
	elif solar:
		if close:_close_solar()
		elif key==KEY_ENTER or joy==JOY_BUTTON_A:travel(solar.selected)
		elif key in [KEY_A,KEY_D,KEY_O] or joy in [JOY_BUTTON_LEFT_SHOULDER,JOY_BUTTON_RIGHT_SHOULDER]:
			solar.cycle(-1 if key==KEY_A or joy==JOY_BUTTON_LEFT_SHOULDER else 1)
	elif close or key in [KEY_O,KEY_J]:_close_panel()
	elif panel is MapPanel:panel.handle(event)
	else:return
	get_viewport().set_input_as_handled()

func _advance_jump(dt:float)->void:
	_transit+=dt
	if solar:
		solar.journey=_transit
		if _transit<2.5:return
		_close_solar()
		_transfer(destination)
		_landing_point=craft.position
	var t:=smoothstep(2.5,3.5,_transit)
	craft.position=_landing_point+Vector3.UP*(1-t)*89
	_follow(1)
	world.advance(craft.position,chase.position)
	if _transit>=3.5:_transit=-1.0
