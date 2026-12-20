extends Node3D
const Terrain := preload("res://src/world/terrain.gd")
const Port := preload("res://src/world/port.gd")
const SkyLine := preload("res://src/world/skyline.gd")
const Events:=preload("res://foundry/contracts/world_events.gd")
var events:Events
var ocean := MeshInstance3D.new()
var rain := CPUParticles3D.new()
var time := 0.36
var weather := 0
var tick := 1.0
var moon := MeshInstance3D.new()
var space := 0.0
var night := 0.0

func _ready() -> void:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE * 512
	plane.subdivide_width = 127
	plane.subdivide_depth = 127
	ocean.mesh = plane
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://src/shaders/water.gdshader")
	ocean.material_override = mat
	ocean.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ocean)
	moon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	moon.mesh = SphereMesh.new()
	moon.scale = Vector3.ONE*95
	var glow := StandardMaterial3D.new()
	glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	glow.albedo_color = Color("a0c6ff")
	moon.material_override = glow
	add_child(moon)
	rain.amount = 490
	rain.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	rain.emission_box_extents = Vector3(18,1,18)
	rain.lifetime = 2.2
	rain.local_coords = false
	rain.lifetime_randomness = 0.18
	rain.direction = Vector3(0.12,-1.0,0.05)
	rain.scale_amount_min = 0.58
	rain.scale_amount_max = 1.04
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.emitting = false
	add_child(rain)
	set_weather(0)

func set_weather(index: int) -> void:
	var changed:=index!=weather
	weather = index
	if changed and events: events.weather_changed.emit(weather)
	RenderingServer.global_shader_parameter_set("u_wetness",1.0 if index==1 else 0.0)
	RenderingServer.global_shader_parameter_set("u_snow_cover",1.0 if index==2 else 0.0)
	tick = 1.0
	rain.emitting = index!=0
	var drop := BoxMesh.new()
	drop.size = Vector3(0.033,0.48,0.033) if index==1 else Vector3.ONE*0.115
	rain.mesh = drop
	rain.gravity = Vector3(1,-27 if index==1 else -5,0)
	rain.color = Color("a6cde3") if index==1 else Color("ecf5ff")
	rain.initial_velocity_min = 9.0 if index==1 else 1.0
	rain.initial_velocity_max = 11.0 if index==1 else 2.0
	rain.spread = 5.0 if index==1 else 35.0
	rain.angular_velocity_max = 0.0 if index==1 else 100.0
	rain.restart()
	rain.emitting = index!=0

func step(dt: float, point: Vector3, sun: DirectionalLight3D, env: Environment, sky: SkyLine, port: Port) -> void:
	ocean.visible = port.world.planet==0
	var speed:=clampf(float(get_meta("studio_speed",1.0)),0.0,100.0)
	time = fposmod(time+dt*speed/900.0,1)
	ocean.position = Vector3(snappedf(point.x, 8.0),Terrain.WATER,snappedf(point.z, 8.0))
	rain.position = point+Vector3.UP*(14 if weather==1 else 10)
	sky.clouds.rotate_y(dt * (0.008 if weather else 0.0025))
	space = preload("res://src/core/day_night.gd").space_mix(point.y)
	var sky_weather := weather if port.world.planet == 0 and space<0.25 else 0
	rain.visible = sky_weather != 0
	# Rotate continuously so thin edges do not jump at the weather update rate.
	var angle := (time-0.25)*TAU
	night = 1.0 - smoothstep(-0.15,0.22,sin(angle)) if port.world.planet==0 else 0.0
	RenderingServer.global_shader_parameter_set("u_time_of_day",time)
	RenderingServer.global_shader_parameter_set("u_night_glow",night)
	var solar_pitch := -angle + (PI if sin(angle)<0.0 else 0.0)
	sun.rotation = Vector3(solar_pitch if port.world.planet==0 and space<=0.3 else -0.8,-0.59,0)
	tick += dt
	if tick<0.18:
		return
	tick = 0.0
	if events: events.time_of_day_changed.emit(time)
	# Keep snow and wet plastic on the home planet only, including after travel.
	RenderingServer.global_shader_parameter_set("u_wetness",float(sky_weather==1))
	RenderingServer.global_shader_parameter_set("u_snow_cover",float(sky_weather==2))
	var elevation := sin(angle)
	var daylight := smoothstep(-0.18, 0.36, elevation)
	var twilight := (1.0 - smoothstep(0.0, 0.42, absf(elevation))) * smoothstep(-0.18, 0.0, elevation)
	var cover := 0.78 if sky_weather == 1 else 0.49 if sky_weather == 2 else 0.0
	var water := ocean.material_override as ShaderMaterial
	water.set_shader_parameter("wind", cover)
	water.set_shader_parameter("city_terrain",port.world.generation>=2)
	var sky_mat := env.sky.sky_material as ShaderMaterial
	var zenith := Color("111d42").lerp(Color("2076c9"), daylight)
	zenith=zenith.lerp(Color("445288"),twilight*0.52)
	var band := Color("35456b").lerp(Color("b4d7f0"), daylight).lerp(Color("ffad75"), twilight)
	zenith = zenith.lerp(Color("718498"), cover * daylight)
	band = band.lerp(Color("ccd6e3"), cover * daylight)
	sky_mat.set_shader_parameter("ground",Color("252849").lerp(Color("4a5b74"),daylight))
	var haze:=clampf(float(get_meta("studio_haze",1.0)),0.0,4.0)
	env.fog_enabled = space<0.25 and port.world.planet==0 and haze>0.0
	env.fog_density = (0.00042 + cover * 0.0006)*haze
	# Leave the two artist-controlled depth limits intact.
	env.fog_depth_curve = clampf((1.45-0.44*cover)/maxf(haze,0.04),0.4,6.0)
	# Reuse the same shadow map for cool moonlight after dusk.
	var lunar := elevation < 0 and port.world.planet == 0 and space<0.3
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY if lunar else DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	moon.position = sky.global_position + sun.transform.basis.z * 1360.0
	preload("res://foundry/day_night_rig.gd").apply(env,sun,elevation,daylight,cover,lunar)
	sky.night.visible = daylight<0.5
	moon.visible = lunar
	sky.clouds.visible = daylight>0.25
	port.finish.set_shader_parameter("lamps",2.2-daylight)
	var planet := port.world.planet
	var top: Color = [zenith,Color("090724"),Color("b62f33"),Color("32126d")][planet]
	var horizon: Color = [band,Color("352873"),Color("ffd492"),Color("d356ce")][planet]
	sky_mat.set_shader_parameter("zenith",top.lerp(Color("02041c"),space))
	sky_mat.set_shader_parameter("horizon",horizon.lerp(Color("151344"),space))
	sky.clouds.visible = sky.clouds.visible and planet==0 and space<0.4
	sky.night.visible = sky.night.visible or planet in [1,3] or space>0.3
	moon.visible = moon.visible and planet==0
	sky_mat.set_shader_parameter("planet_scale",1.9 if planet==3 else 1.25 if planet==1 or space>0.4 else 1.0)
	if planet!=0 or space>0.3:
		sun.rotation.x = -0.8
		sun.light_energy = 1.68
		sun.light_color = Color("e0e8ff") if planet!=2 else Color("ffdfb6")
	sun.light_energy*=clampf(float(get_meta("studio_sun",1.0)),0.0,4.0)
	env.ambient_light_energy*=clampf(float(get_meta("studio_fill",1.0)),0.0,4.0)
