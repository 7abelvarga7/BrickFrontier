extends Node3D

const Grid := preload("res://src/core/grid.gd")
const Stream := preload("res://src/world/stream.gd")
const Player := preload("res://src/player/controller.gd")
const Builder := preload("res://src/building/builder.gd")
const Hud := preload("res://src/ui/hud.gd")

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
	player.reset()
	_loaded = false
	_menu(false)

func _menu(open: bool) -> void:
	hud.set_menu(open)
	builder.visible = not open

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_menu(true)

func _process(delta: float) -> void:
	world.advance(player.position)
	if not _loaded and world.block(Grid.brick_at(player.position)) != Grid.UNKNOWN:
		# Spawn on the highest brick if the player built over the start point.
		var cell := Grid.brick_at(player.position)
		for y in range(Grid.LAYERS - 1, -1, -1):
			cell.y = y
			if world.block(cell) > 0:
				player.position.y = (y + 1) * Grid.HEIGHT
				break
		_loaded = true
	skyline.position = player.camera.global_position
	if _loaded and not hud.menu:
		hud.gold += port.animate(player.position,delta)
		hud.heading = -player.rotation.y
		hud.point = Vector2(player.position.x,player.position.z)
		hud.piece = builder.label()
		builder.aim()
	hud.update_stats(world, builder.slot, player.flying, _loaded, builder.target != null)

func _physics_process(delta: float) -> void:
	if _loaded and not hud.menu:
		player.step(delta)

func _unhandled_input(event: InputEvent) -> void:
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
	if event is InputEventMouseMotion:
		player.look(event.relative)
	elif event is InputEventMouseButton and event.pressed:
		match event.button_index:
			MOUSE_BUTTON_LEFT: builder.build(false)
			MOUSE_BUTTON_RIGHT: builder.build(true)
			MOUSE_BUTTON_WHEEL_UP: builder.select(builder.slot - 1)
			MOUSE_BUTTON_WHEEL_DOWN: builder.select(builder.slot + 1)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_F: player.toggle_flight()
			KEY_V:
				player.third = not player.third
				player.view()
			KEY_Q: builder.kind = wrapi(builder.kind+(-1 if event.shift_pressed else 1),0,builder.Parts.KINDS.size())
			KEY_TAB: builder.size_id = (builder.size_id+1)%8
			KEY_R: builder.rotate_part(Vector3.UP)
			KEY_T: builder.rotate_part(Vector3.RIGHT)
			KEY_G: builder.rotate_part(Vector3.BACK)
			KEY_SPACE: player.jump()
			KEY_Z, KEY_Y:
				if event.ctrl_pressed:
					builder.history(event.keycode == KEY_Y or event.shift_pressed)
			KEY_0: builder.select(10)
			_:
				if event.keycode >= KEY_1 and event.keycode <= KEY_9:
					builder.select(event.keycode - KEY_0)
