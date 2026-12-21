extends RefCounted

# Graphics preferences are local to the display. Weather and clock position
# belong to frontier.sav and are deliberately excluded from this file.
const FILE := "user://foundry_studio.cfg"
const SHADERS := {
	"gloss":"u_abs_gloss", "studs":"u_stud_detail", "windows":"u_window_glow",
	"haze":"u_atmosphere", "sun":"u_sun_strength"
}
const SKY := {"clouds":1.0,"wind":1.0,"stars":1.0,"halo":1.0,"warmth":0.0,"bearing":-34.0}
const RANGES := {
	"clouds":[0,2],"wind":[0,4],"stars":[0,3],"halo":[0,2],"warmth":[-1,1],"bearing":[-180,180],
	"glow_strength":[0,2],"glow_hdr_scale":[0,4],"fog_aerial_perspective":[0,1],
	"speed":[0.05,8.0],"haze":[0,2],"sun":[0,2],"fill":[0,2],
	"gloss":[0,2],"studs":[0,2],"windows":[0,3],
	"fov":[45,95],"chase":[45,95],"near":[8,48],
	"scale":[0.5,1.25],"distance":[15,150],"softness":[0,3],
	"tonemap_exposure":[0.2,3],"tonemap_white":[1,12],
	"adjustment_contrast":[0.4,1.8],"adjustment_brightness":[0.4,1.6],
	"adjustment_saturation":[0,2],"glow_intensity":[0,1.5],
	"glow_bloom":[0,0.5],"glow_hdr_threshold":[0.2,5],
	"ssao_intensity":[0,4],"ssao_radius":[0.1,3],
	"fog_depth_begin":[0,800],"fog_depth_end":[850,4000]
}
const ENV_KEYS := [
	"tonemap_exposure","tonemap_white","tonemap_mode","adjustment_contrast",
	"adjustment_brightness","adjustment_saturation","glow_enabled","glow_intensity",
	"glow_bloom","glow_hdr_threshold","ssao_enabled","ssao_intensity","ssao_radius",
	"glow_strength","glow_hdr_scale","fog_aerial_perspective","ssr_enabled","fog_depth_begin","fog_depth_end"
]

static func read(game: Node) -> Dictionary:
	var view := game.get_viewport()
	var values := {
		"fov":game.player.camera.fov,"chase":game.chase.fov,"near":game.world.stud_end,
		"quality":game.hud.preset,"scale":view.scaling_3d_scale,
		"msaa":int(view.msaa_3d),"fxaa":view.screen_space_aa==Viewport.SCREEN_SPACE_AA_FXAA,
		"shadow":game.sun.shadow_enabled,"distance":game.sun.directional_shadow_max_distance,
		"softness":game.sun.shadow_blur,"freeze":game.climate.get_meta("studio_freeze",false),
		"speed":game.climate.get_meta("studio_rate",1.0)
	}
	for key:String in SKY: values[key]=game.climate.get_meta("studio_"+key,SKY[key])
	for key:String in ENV_KEYS: values[key]=game.sky_env.get(key)
	for key:String in ["gloss","studs","windows","sun","fill","haze"]:
		values[key]=game.climate.get_meta("studio_"+key,1.0)
	return values

static func apply(game:Node, values:Dictionary) -> void:
	var view:=game.get_viewport()
	var forward:=RenderingServer.get_current_rendering_method()=="forward_plus"
	if game.hud.preset!=values.quality: game.apply_preset(values.quality)
	for key:String in ENV_KEYS:
		if key in ["ssao_enabled","ssr_enabled"] and not forward: continue
		game.sky_env.set(key,values[key])
	game.player.camera.fov=values.fov
	game.chase.fov=values.chase
	if not is_equal_approx(game.world.stud_end,values.near):
		game.world.configure(game.world.radius,values.near)
	game.sun.shadow_enabled=values.shadow
	game.sun.directional_shadow_max_distance=values.distance
	game.sun.shadow_blur=values.softness
	view.scaling_3d_scale=values.scale
	view.msaa_3d=values.msaa as Viewport.MSAA
	view.screen_space_aa=Viewport.SCREEN_SPACE_AA_FXAA if values.fxaa and RenderingServer.get_current_rendering_method()!="gl_compatibility" else Viewport.SCREEN_SPACE_AA_DISABLED
	game.climate.set_meta("studio_freeze",values.freeze)
	game.climate.set_meta("studio_rate",values.speed)
	game.climate.set_meta("studio_speed",0.0 if values.freeze else values.speed)
	game.climate.set_meta("studio_fill",values.fill)
	for key:String in SHADERS:
		game.climate.set_meta("studio_"+key,values[key])
		RenderingServer.global_shader_parameter_set(SHADERS[key],values[key])
	for key:String in SKY: game.climate.set_meta("studio_"+key,values[key])
	game.climate.tick=1.0

static func restore(game:Node) -> void:
	var defaults:=read(game)
	game.set_meta("studio_defaults",defaults.duplicate())
	var file:=ConfigFile.new()
	if file.load(FILE)!=OK: return
	for key:String in defaults:
		var value:Variant=file.get_value("display",key,defaults[key])
		if typeof(value)!=typeof(defaults[key]): continue
		if RANGES.has(key):
			if not is_finite(value): continue
			value=clampf(value,RANGES[key][0],RANGES[key][1])
		elif key in ["quality","msaa","tonemap_mode"]:
			value=clampi(value,0,2 if key=="quality" else 3)
		defaults[key]=value
	apply(game,defaults)

static func save(values:Dictionary) -> Error:
	var file:=ConfigFile.new()
	for key:String in values: file.set_value("display",key,values[key])
	return file.save(FILE)
