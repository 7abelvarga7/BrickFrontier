class_name DayNightRig
extends RefCounted

enum Phase { GOLDEN_HOUR, DAYLIGHT, BLUE_HOUR, NIGHT }

static func configure(env:Environment)->void:
	env.tonemap_mode=Environment.TONE_MAPPER_ACES
	env.tonemap_exposure=0.92
	env.tonemap_white=4.5
	env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color=Color("7898d3")
	env.ambient_light_energy=0.53
	env.adjustment_enabled=true
	env.adjustment_saturation=1.055
	env.adjustment_contrast=1.055
	env.fog_mode=Environment.FOG_MODE_DEPTH
	env.fog_depth_begin=290.0
	env.fog_depth_end=2350.0
	env.fog_depth_curve=1.45
	env.fog_sky_affect=0.0
	env.glow_intensity=0.20
	env.glow_hdr_threshold=1.65

static func apply(env:Environment,sun:DirectionalLight3D,elevation:float,day:float,cover:float,lunar:bool)->Phase:
	var gold:=smoothstep(-0.02,0.12,elevation)*(1.0-smoothstep(0.23,0.53,elevation))
	env.ambient_light_energy=lerpf(0.61,0.52,day)+0.1*cover+0.07*gold
	# Reflect more neutral skylight in rain and snow to avoid a double
	# blue cast from overcast illumination and the wet surface highlights.
	var fill:=Color("7188b9").lerp(Color("b0c5e1"),day).lerp(Color("7797ca"),gold*0.53)
	env.ambient_light_color=fill.lerp(Color("bdc8d2"),cover*day*0.68)
	env.fog_light_color=Color("293f61").lerp(Color("96b3d3"),day).lerp(Color("f9ba85"),gold*0.7)
	env.fog_light_energy=lerpf(0.22,0.64,day)
	env.fog_sun_scatter=0.07+0.17*gold
	sun.light_energy=(0.76 if lunar else 1.86+gold*0.23)*smoothstep(0.0,0.28,absf(elevation))*(1.0-cover*0.68)
	sun.light_color=Color("8caeff") if lunar else Color("fff0d9").lerp(Color("ffa459"),gold).lerp(Color("d3def0"),cover)
	if elevation< -0.18: return Phase.NIGHT
	if elevation<0.06: return Phase.BLUE_HOUR
	return Phase.GOLDEN_HOUR if gold>0.2 else Phase.DAYLIGHT
