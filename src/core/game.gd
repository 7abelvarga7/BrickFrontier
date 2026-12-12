extends Node3D

const Grid := preload("res://src/core/grid.gd")
const Stream := preload("res://src/world/stream.gd")
const Player := preload("res://src/player/controller.gd")
const Builder := preload("res://src/building/builder.gd")
const Hud := preload("res://src/ui/hud.gd")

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
	apply_preset(1)
	_menu(false)
	world.advance(player.position)

func _lighting() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color("3389db")
	sky.sky_horizon_color = Color("cce9ff")
	sky.ground_horizon_color = sky.sky_horizon_color
	sky.ground_bottom_color = Color("7ba8b7")
	sky.sky_curve = 0.25
	sky.sun_angle_max = 6.0
	sky_env.background_mode = Environment.BG_SKY
	sky_env.sky = Sky.new()
	sky_env.sky.sky_material = sky
	sky_env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	sky_env.ambient_light_energy = 0.73
	sky_env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	sky_env.tonemap_mode = Environment.TONE_MAPPER_ACES
	sky_env.tonemap_white = 4.0
	sky_env.sdfgi_enabled = false
	sky_env.volumetric_fog_enabled = false
	sky_env.fog_enabled = true
	sky_env.fog_light_color = Color("c1e3f8")
	sky_env.fog_sky_affect = 0.15
	var environment := WorldEnvironment.new()
	environment.environment = sky_env
	add_child(environment)
	sun.rotation_degrees = Vector3(-48.0, -34.0, 0.0)
	sun.light_color = Color("fff0d5")
	sun.light_energy = 1.46
	sun.shadow_bias = 0.06
	sun.shadow_normal_bias = 1.1
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	add_child(sun)

func apply_preset(index: int) -> void:
	var distance := 10 if index == 0 else Grid.RADIUS
	world.configure(distance, [12.0, 20.0, 28.0][index])
	player.camera.far = distance * Grid.CHUNK + 16
	sky_env.fog_density = 0.61 / (distance * Grid.CHUNK)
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

func _process(_delta: float) -> void:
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
	if _loaded and not hud.menu:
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
			KEY_SPACE: player.jump()
			KEY_Z, KEY_Y:
				if event.ctrl_pressed:
					builder.history(event.keycode == KEY_Y or event.shift_pressed)
			KEY_0: builder.select(10)
			_:
				if event.keycode >= KEY_1 and event.keycode <= KEY_9:
					builder.select(event.keycode - KEY_0)
