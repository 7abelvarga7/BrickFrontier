extends Node3D
const Terrain := preload("res://src/world/terrain.gd")
const Port := preload("res://src/world/port.gd")
const SkyLine := preload("res://src/world/skyline.gd")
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
	moon.scale = Vector3.ONE*14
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
	rain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	rain.emitting = false
	add_child(rain)
	set_weather(0)

func set_weather(index: int) -> void:
	weather = index
	tick = 1.0
	rain.emitting = index!=0
	var drop := BoxMesh.new()
	drop.size = Vector3(0.033,0.48,0.033) if index==1 else Vector3.ONE*0.115
	rain.mesh = drop
	rain.gravity = Vector3(1,-27 if index==1 else -7,0)
	rain.restart()
	rain.emitting = index!=0

func step(dt: float, point: Vector3, sun: DirectionalLight3D, env: Environment, sky: SkyLine, port: Port) -> void:
	ocean.visible = port.world.planet==0
	time = fposmod(time+dt/900.0,1)
	ocean.position = Vector3(snappedf(point.x, 8.0),Terrain.WATER,snappedf(point.z, 8.0))
	rain.position = point+Vector3.UP*(14 if weather==1 else 10)
	sky.clouds.rotate_y(dt * (0.008 if weather else 0.0025))
	var sky_weather := weather if port.world.planet == 0 and point.y < 55.0 else 0
	rain.visible = sky_weather != 0
	# Rotate continuously so thin edges do not jump at the weather update rate.
	var angle := (time-0.25)*TAU
	night = 1.0 - smoothstep(-0.15,0.22,sin(angle)) if port.world.planet==0 else 0.0
	var solar_pitch := -angle + (PI if sin(angle)<0.0 else 0.0)
	sun.rotation = Vector3(solar_pitch if port.world.planet==0 and space<=0.3 else -0.8,-0.59,0)
	tick += dt
	if tick<0.18:
		return
	tick = 0.0
	var elevation := sin(angle)
	var daylight := smoothstep(-0.18, 0.36, elevation)
	var twilight := (1.0 - smoothstep(0.0, 0.42, absf(elevation))) * smoothstep(-0.18, 0.0, elevation)
	var cover := 0.78 if sky_weather == 1 else 0.49 if sky_weather == 2 else 0.0
	var water := ocean.material_override as ShaderMaterial
	water.set_shader_parameter("wind", cover)
	var sky_mat := env.sky.sky_material as ProceduralSkyMaterial
	var zenith := Color("152653").lerp(Color("1476de"), daylight)
	var band := Color("475d85").lerp(Color("c8f2ff"), daylight).lerp(Color("ff9965"), twilight)
	sky_mat.sky_top_color = zenith.lerp(Color("718498"), cover * daylight)
	sky_mat.sky_horizon_color = band.lerp(Color("ccd6e3"), cover * daylight)
	sky_mat.ground_bottom_color = Color("252849").lerp(Color("94aba8"), daylight)
	env.ambient_light_sky_contribution = lerpf(1.0,0.35,night)
	env.ambient_light_color = Color("99b8ea")
	env.ambient_light_energy = lerpf(0.76,0.95,night) + cover * 0.12
	env.fog_enabled = space<0.25 and port.world.planet==0
	env.fog_density = 0.00042 + cover * 0.0006
	env.fog_light_color = band
	env.fog_light_energy = lerpf(0.28,0.75,daylight)
	# Reuse the same shadow map for cool moonlight after dusk.
	var lunar := elevation < 0 and port.world.planet == 0 and space<0.3
	sun.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY if lunar else DirectionalLight3D.SKY_MODE_LIGHT_AND_SKY
	moon.position = sky.global_position + sun.transform.basis.z * 152.0
	sun.light_energy = (0.87 if lunar else 1.66) * smoothstep(0.0, 0.32, absf(elevation)) * (1.0 - cover * 0.68)
	sun.light_color = Color("9ebdff") if lunar else Color("fff4df").lerp(Color("ff9d59"), twilight)
	sky.night.visible = daylight<0.5
	moon.visible = lunar
	sky.clouds.visible = daylight>0.25
	port.finish.set_shader_parameter("lamps",2.2-daylight)
	var planet := port.world.planet
	space = smoothstep(43,68,point.y)
	var top: Color = [sky_mat.sky_top_color,Color("090724"),Color("b62f33"),Color("32126d")][planet]
	var horizon: Color = [sky_mat.sky_horizon_color,Color("352873"),Color("ffd492"),Color("d356ce")][planet]
	sky_mat.sky_top_color = top.lerp(Color("02041c"),space)
	sky_mat.sky_horizon_color = horizon.lerp(Color("151344"),space)
	sky_mat.ground_horizon_color = sky_mat.sky_horizon_color
	sky.clouds.visible = sky.clouds.visible and planet==0 and space<0.4
	sky.night.visible = sky.night.visible or planet in [1,3] or space>0.3
	moon.visible = moon.visible and planet==0
	sky.ring.scale = Vector3.ONE*(1.9 if planet==3 else 1.25 if planet==1 or space>0.4 else 0.69)
	if planet!=0 or space>0.3:
		sun.rotation.x = -0.8
		sun.light_energy = 1.68
		sun.light_color = Color("e0e8ff") if planet!=2 else Color("ffdfb6")
