extends Node3D

const Grid := preload("res://src/core/grid.gd")
const Stream := preload("res://src/world/stream.gd")
const Player := preload("res://src/player/controller.gd")
const Builder := preload("res://src/building/builder.gd")
const Hud := preload("res://src/ui/hud.gd")

const Archive := preload("res://src/core/archive.gd")
const Terrain := preload("res://src/world/terrain.gd")
var climate := preload("res://src/world/climate.gd").new()
var planets: Dictionary = {}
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

func _ready() -> void:
	_lighting()
	add_child(world)
	add_child(port)
	port.populate(world)
	add_child(skyline)
	add_child(climate)
	add_child(bench)
	add_child(chase)
	chase.far = 245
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
	hud.preset_selected.connect(apply_preset)
	hud.resume_requested.connect(_menu.bind(false))
	hud.reset_requested.connect(_reset)
	hud.sync_requested.connect(_sync)
	hud.reflections.connect(func(enabled: bool) -> void: sky_env.ssr_enabled = enabled)
	hud.restart.connect(_renderer)
	apply_preset(1)
	_menu(false)
	world.advance(player.position)

func _sync(mode: int) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if mode==0 else (DisplayServer.VSYNC_ADAPTIVE if mode==1 else DisplayServer.VSYNC_DISABLED))
	Engine.max_fps = 0 if mode==2 else 60

func _renderer() -> void:
	if DisplayServer.get_name()=="headless":
		return
	if not save_world():
		return
	var method := "mobile" if RenderingServer.get_current_rendering_method()=="forward_plus" else "forward_plus"
	OS.set_restart_on_exit(true,PackedStringArray(["--rendering-method",method,"--path",ProjectSettings.globalize_path("res://")]))
	get_tree().quit()

func _lighting() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("1174eb")
	sky.sky_horizon_color = Color("ffe7c5")
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("7ba8b7")
	sky.sky_curve = 0.25
	sky.sun_angle_max = 6.0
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
	sky_env.glow_intensity = 0.48
	sky_env.glow_bloom = 0.0
	sky_env.glow_hdr_threshold = 1.45
	sky_env.ssao_radius = 0.75
	sky_env.ssao_intensity = 1.2
	sky_env.adjustment_enabled = true
	sky_env.adjustment_saturation = 1.13
	sky_env.fog_light_color = Color("c1e3f8")
	sky_env.fog_sky_affect = 0.15
	var environment := WorldEnvironment.new()
	environment.environment = sky_env
	add_child(environment)
	sun.rotation_degrees = Vector3(-45.0, -34.0, 0.0)
	sun.light_color = Color("fff0d5")
	sun.light_energy = 1.92
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	add_child(sun)

func apply_preset(index: int) -> void:
	var distance := 10 if index == 0 else Grid.RADIUS
	world.configure(distance, [12.0, 30.0, 36.0][index])
	player.camera.far = 240.0
	sky_env.ssao_enabled = index != 0 and RenderingServer.get_current_rendering_method()=="forward_plus"
	sky_env.glow_enabled = index != 0
	world._material.set_shader_parameter("view_distance",float(distance*Grid.CHUNK))
	sun.shadow_enabled = index != 0
	sun.directional_shadow_max_distance = 78.0 if index == 2 else 52.0
	get_viewport().msaa_3d = Viewport.MSAA_2X if index == 2 else Viewport.MSAA_DISABLED
	get_viewport().screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if index == 1 else Viewport.SCREEN_SPACE_AA_DISABLED
	hud.set_preset(index)

func _reset() -> void:
	if aboard:
		dismount()
	if bench.visible:
		workshop(false)
	player.reset()
	_loaded = false
	_menu(false)

func _menu(open: bool) -> void:
	hud.set_menu(open)
	builder.visible = not (open or aboard or bench.visible)
	if craft:
		craft.freeze = open

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_menu(true)

func _process(delta: float) -> void:
	world.advance(player.position)
	if not _loaded and world.block(Grid.brick_at(player.position)) != Grid.UNKNOWN:
		# Spawn on the highest brick if the player built over the start point.
		if not restoring:
			var cell := Grid.plate_at(player.position)
			for y in range(Grid.LAYERS*3-1,-1,-1):
				cell.y = y
				if world.plate(cell)>0:
					player.position.y = (y+1)*Grid.PLATE_HEIGHT
					break
		restoring = false
		_loaded = true
	skyline.position = get_viewport().get_camera_3d().global_position if get_viewport().get_camera_3d() else player.position
	if _loaded and not hud.menu:
		if aboard:
			if craft.freeze:
				craft.freeze = false
			_follow(delta)
		if bench.visible:
			if message_time<=0:
				hud.notice = bench.caption
				message_time = 0.3
		climate.step(delta,player.position,sun,sky_env,skyline,port)
		message_time -= delta
		if message_time<=0:
			hud.notice = ""
		hud.gold += port.animate(player.position,delta)
		hud.heading = -chase.rotation.y if aboard else -player.rotation.y
		hud.point = Vector2(player.position.x,player.position.z)
		hud.piece = builder.label()
		builder.aim()
	hud.update_stats(world, builder.slot, player.flying, _loaded, builder.target != null)

func _physics_process(delta: float) -> void:
	if _loaded and not hud.menu:
		if aboard or bench.visible:
			return
		var fall := -player.velocity.y
		player.step(delta)
		if survival and player.grounded and fall>24:
			hud.hearts -= 1
			if hud.hearts<=0:
				hud.hearts = 5
				_reset()

func _unhandled_input(event: InputEvent) -> void:
	if bench.visible and not hud.menu and event is InputEventKey and event.pressed and not event.echo:
		if event.keycode in [KEY_ESCAPE,KEY_B]:
			workshop(false)
		elif event.keycode==KEY_ENTER:
			var pad := Vector3(0,Terrain.GROUND*Grid.HEIGHT+2,-14)
			if bench.choice==2 and world.planet==0:
				pad = Vector3(76,Terrain.WATER+2,-13)
			if world.block(Grid.brick_at(pad))==Grid.UNKNOWN:
				pad = player.position+Vector3.UP*3
			workshop(false)
			launch(bench.choice,pad)
		else:
			bench.edit(event,builder)
			hud.notice = bench.caption
		return
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE:
				_menu(not hud.menu)
				return
			KEY_F3:
				hud.profiler = not hud.profiler
				hud.queue_redraw()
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
			ship_yaw -= event.relative.x*0.003
			ship_pitch = clampf(ship_pitch-event.relative.y*0.003,-1.36,0.52)
		elif event is InputEventKey and event.pressed and not event.echo:
			match event.keycode:
				KEY_E: dismount()
				KEY_O:
					destination = (destination+1)%4
					if destination==world.planet:
						destination = (destination+1)%4
				KEY_ENTER: travel(destination)
				KEY_F5: save_world()
				KEY_F9: load_world()
		return
	if event is InputEventMouseMotion:
		player.look(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT: _build(false)
			MOUSE_BUTTON_RIGHT: _build(true)
			MOUSE_BUTTON_WHEEL_UP: builder.select(builder.slot - 1)
			MOUSE_BUTTON_WHEEL_DOWN: builder.select(builder.slot + 1)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_B: workshop(true)
			KEY_E: use()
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
			KEY_TAB: builder.size_id = (builder.size_id+1)%8
			KEY_R: builder.rotate_part(Vector3.UP)
			KEY_T: builder.rotate_part(Vector3.RIGHT)
			KEY_G: builder.rotate_part(Vector3.BACK)
			KEY_SPACE: player.jump()
			KEY_Z, KEY_Y:
				if event.ctrl_pressed and not survival:
					builder.history(event.keycode == KEY_Y or event.shift_pressed)
			KEY_0: builder.select(10)
			_:
				if event.keycode >= KEY_1 and event.keycode <= KEY_9:
					builder.select(event.keycode - KEY_0)

func tell(text: String) -> void:
	hud.notice = text
	message_time = 4
	hud.queue_redraw()

func _mode() -> void:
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

func _build(place: bool) -> void:
	if survival and place and stock<1:
		tell("Mine two blocks and press C to craft parts")
		return
	builder.aim()
	if not builder.target:
		return
	var id := builder.target.id
	var placed := world.occupied.has(builder.target.cell)
	if builder.build(place) and survival:
		if place:
			stock -= 1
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
	state.coins = remaining
	planets[world.planet] = state

func save_world(slot := "frontier") -> bool:
	capture()
	var state := {"planet":world.planet,"worlds":planets,"point":player.position,"yaw":player.rotation.y,
		"pitch":player.camera.rotation.x,"flying":player.flying,"time":climate.time,"weather":climate.weather,
		"gold":hud.gold,"hearts":hud.hearts,"flags":hud.flags,"survival":survival,"ore":ore,"gems":gems,
		"plans":bench.plans,"stock":stock,"blueprint":builder.clipboard}
	var ok := Archive.write(state,slot)
	tell("World and blueprint saved" if ok else "Could not save world")
	return ok

func visit(id: int) -> void:
	var state: Dictionary = planets.get(id,{})
	world.restore(state,id)
	world.protected.clear()
	port.free()
	port = preload("res://src/world/port.gd").new()
	add_child(port)
	port.populate(world,id)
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
	var state := Archive.read(slot)
	if not state.has("worlds") or not state.has("point"):
		tell("No readable save found")
		return false
	if aboard:
		dismount()
	if craft:
		craft.free()
		craft = null
	bench.plans = state.get("plans",bench.plans)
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
	builder.clipboard = state.blueprint
	restoring = true
	tell("World restored")
	return true

const Design := preload("res://src/vehicles/design.gd")
const Craft := preload("res://src/vehicles/craft.gd")
const Bench := preload("res://src/vehicles/bench.gd")
const NORMAL := "WASD  Move     E  Use     B  Workshop     Q  Part     Tab  Size     R T G  Rotate     M  Codex"
var bench := Bench.new()
var craft: Craft
var aboard := false
var destination := 1
var chase := Camera3D.new()
var ship_pitch := -0.28
var ship_yaw := 0.0

func workshop(open: bool) -> void:
	if open:
		bench.position = player.position+Vector3.UP*25
		bench.show_plan(builder)
		hud.controls = "1–5  Hull    J  Module    Space  Add    Del  Remove    P  Paste    Enter  Launch    B  Exit"
	else:
		bench.hide()
		player.camera.current = true
		hud.controls = NORMAL
		hud.notice = ""
	builder.visible = not open

func launch(index: int, at: Vector3, free := false) -> bool:
	var plan: Array = bench.plans[index]
	var stats := Design.stats(plan)
	if stats.modules.Seat<1 or stats.thrust==0:
		tell("Install a seat and a motor first")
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
	craft.assemble(plan,index,world,player.gravity)
	craft.position = at
	craft.piloted = true
	add_child(craft)
	port.rover.visible = index!=0
	port.rocket.visible = index!=3
	aboard = true
	player.hide()
	ship_yaw = 0
	ship_pitch = -0.28
	hud.controls = ["W S  Drive    A D  Steer    Shift  Boost","W  Accelerate    Space / Ctrl  Pitch    A D  Turn","W S  Propeller    A D  Rudder","Space / Ctrl  Rise / land    W S  Thrust    A D  Turn    Shift  Boost","Space / Ctrl  Collective    W S  Fly    A D  Turn"][index]+"    E  Exit"
	chase.current = true
	builder.hide()
	_follow(1)
	return true

func dismount() -> void:
	aboard = false
	if craft:
		craft.piloted = false
		player.position = craft.position+craft.basis.x*3.7+Vector3.UP*1.4
		player.velocity = Vector3.ZERO
		player.flying = not survival and craft.orbit
	player.show()
	player.view()
	player.camera.current = true
	builder.show()
	hud.controls = NORMAL

func _follow(dt: float) -> void:
	player.position = craft.position
	var facing := Basis(Vector3.UP,craft.rotation.y+ship_yaw)*Basis(Vector3.RIGHT,ship_pitch)
	var goal := craft.position+Vector3.UP*1.4+facing.z*12
	chase.position = chase.position.lerp(goal,1-exp(-10*dt))
	chase.look_at(craft.position+Vector3.UP*1.1)
	if craft.orbit:
		tell("In orbit    ·    O  Destination    %s    ·    Enter  Approach" % Terrain.NAMES[destination])

func travel(id: int) -> bool:
	if not aboard or not craft.spaceworthy() or not craft.orbit or id==world.planet:
		return false
	capture()
	craft.freeze = true
	visit(id)
	craft.position = Vector3(0,68,-14)
	player.position = craft.position
	craft.linear_velocity = Vector3.ZERO
	craft.gravity = player.gravity
	craft.landing = true
	craft.orbit = false
	restoring = true
	_follow(1)
	return true

func use() -> void:
	var p := player.position
	if craft and craft.position.distance_to(p)<7:
		aboard = true
		craft.piloted = true
		player.hide()
		chase.current = true
		builder.hide()
		_follow(1)
	elif p.distance_to(port.rocket.global_position)<7:
		launch(3,port.rocket.global_position+Vector3.UP*2,true)
	elif p.distance_to(port.rover.global_position)<6:
		launch(0,port.rover.global_position+Vector3.UP*2,true)
	else:
		tell("B  Vehicle workshop    ·    E  Board at the rover or launchpad")
