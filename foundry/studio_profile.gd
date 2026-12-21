extends RefCounted

# Graphics preferences are local to the display. Weather and clock position
# belong to frontier.sav and are deliberately excluded from this file.
const FILE := "user://settings.cfg"
const LEGACY := "user://foundry_studio.cfg"
const INPUT_DEFAULTS:={"master":1.0,"sfx":1.0,"sensitivity":1.0,"invert_y":false,"vsync":0}
const SHADERS := {
	"gloss":"u_abs_gloss", "studs":"u_stud_detail", "windows":"u_window_glow",
	"haze":"u_atmosphere", "sun":"u_sun_strength"
}
const SKY := {"clouds":1.0,"wind":1.0,"stars":1.0,"halo":1.0,"warmth":0.0,"bearing":-34.0}
const RANGES := {
	"master":[0,1],"sfx":[0,1],"sensitivity":[0.25,3],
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
	for key:String in INPUT_DEFAULTS:values[key]=game.get_meta(key,INPUT_DEFAULTS[key])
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
	_controls(game,values)

static func _controls(game:Node,values:Dictionary)->void:
	for key:String in INPUT_DEFAULTS:
		game.set_meta(key,values.get(key,game.get_meta(key,INPUT_DEFAULTS[key])))
	var mode:int=game.get_meta("vsync")
	game._sync(mode)
	if game.hud.has_meta("vsync_button"):
		var sync:Button=game.hud.get_meta("vsync_button")
		sync.set_meta("choice",mode)
		sync.text="VSync   ·   "+["On [Default]","Adaptive","Off"][mode]
	var bus:=AudioServer.get_bus_index("SFX")
	if bus<0:
		AudioServer.add_bus()
		bus=AudioServer.bus_count-1
		AudioServer.set_bus_name(bus,"SFX")
	for child:Node in game.sound.find_children("*","",true,false):
		if child is AudioStreamPlayer or child is AudioStreamPlayer3D or child is AudioStreamPlayer2D:
			child.bus="SFX"
	for index:int in [0,bus]:
		var gain:float=game.get_meta("master" if index==0 else "sfx")
		AudioServer.set_bus_mute(index,gain<=0)
		AudioServer.set_bus_volume_db(index,linear_to_db(maxf(gain,0.0001)))
	for key:String in ["master","sfx","sensitivity","invert_y"]:
		if game.has_meta("button_"+key):_caption(game,key)

static func _caption(game:Node,key:String)->void:
	var button:Button=game.get_meta("button_"+key)
	var value:Variant=game.get_meta(key,INPUT_DEFAULTS[key])
	var caption:String={"master":"Master volume","sfx":"Sound effects","sensitivity":"Mouse sensitivity","invert_y":"Invert Y"}[key]
	button.text=caption+"   ·   "+(("On" if value else "Off") if key=="invert_y" else "%d%%"%roundi(value*100))

static func add_controls(stack:VBoxContainer,game:Node)->void:
	if not game or not game.get("hud"):return
	for key:String in ["master","sfx","sensitivity","invert_y"]:
		var button:Button=game.hud._button(stack,"")
		game.set_meta("button_"+key,button)
		_caption(game,key)
		button.pressed.connect(func()->void:
			var values:=export_settings(game)
			if key=="invert_y":
				values[key]=not values[key]
			else:
				var step:=0.25 if key=="sensitivity" else 0.1
				var next:=float(values[key])+step
				values[key]=RANGES[key][0] if next>float(RANGES[key][1])+0.0001 else minf(next,RANGES[key][1])
			_controls(game,values)
			save(values))

static func export_settings(game:Node)->Dictionary:
	return read(game)

static func apply_settings(game:Node,data:Dictionary)->void:
	var values:=read(game)
	for key:String in values:
		var value:Variant=data.get(key,values[key])
		if typeof(value)!=typeof(values[key]):continue
		if RANGES.has(key):
			if not is_finite(value):continue
			value=clampf(value,RANGES[key][0],RANGES[key][1])
		elif key in ["quality","msaa","tonemap_mode","vsync"]:
			value=clampi(value,0,2 if key in ["quality","vsync"] else 3)
		values[key]=value
	apply(game,values)

static func restore(game:Node)->void:
	var defaults:=read(game)
	game.set_meta("studio_defaults",defaults.duplicate())
	var file:=ConfigFile.new()
	if file.load(FILE)!=OK and file.load(LEGACY)!=OK:
		_controls(game,defaults)
		return
	for key:String in defaults:defaults[key]=file.get_value("display",key,defaults[key])
	apply_settings(game,defaults)

static func persist(game:Node)->Error:
	return save(export_settings(game))

static func save(values:Dictionary) -> Error:
	var file:=ConfigFile.new()
	for key:String in values:file.set_value("display",key,values[key])
	return file.save(FILE)
