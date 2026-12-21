shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
varying vec2 ocean;
varying float swell;
varying float gust;
#include "res://src/shaders/weather.gdshaderinc"
uniform bool open_sea=false;
uniform bool river=false;
uniform bool city_terrain=false;
uniform float wind : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	// Preserve a four-stud grid near the player. Fan the outer rings beyond
	// the camera clip sphere without increasing vertex count.
	if (open_sea) {
		vec2 r=max(abs(VERTEX.xz)-128.0,vec2(0.0))/128.0;
		VERTEX.xz+=sign(VERTEX.xz)*r*r*1440.0;
	}
	// The river and recentered ocean meet at the city boundary. Their
	// deformation must use the same weather even on separate materials.
	gust=max(wind,0.78*u_wetness+0.49*u_snow_cover);
	ocean = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	// World-space swells stay fixed when the camera recentres the ocean mesh.
	swell = sin(dot(ocean, vec2(0.13,0.09)) + TIME * 0.79)
		* cos(dot(ocean, vec2(-0.027,0.095)) - TIME * 0.45);
	VERTEX.y += (0.075 + gust * 0.06) * sin(ocean.x * 0.31 + TIME) * cos(ocean.y * 0.36 - TIME);
	VERTEX.y += swell * (0.048 + gust * 0.075);
}

void fragment() {
	// Translucent 4x4 tiles. Fade their rounded lips before they alias.
	vec2 cell = fract(ocean * 0.25) - 0.5;
	vec2 edge = 2.0 - abs(cell) * 4.0;
	vec2 footprint = fwidth(ocean);
	float aa = max(footprint.x, footprint.y);
	float detail = 1.0 - smoothstep(0.05, 0.26, aa);
	vec2 lip = sign(cell) * (1.0 - smoothstep(vec2(0.0), vec2(0.055 + aa), edge)) * detail;
	vec2 ripple = vec2(sin(ocean.x * 1.25 + TIME), cos(ocean.y * 0.63 - TIME));
	vec2 slope = ripple * (0.032 + gust * 0.034) + lip * 0.21;
	if (u_wetness>0. && detail>0.) {
		// Expanding rings are anchored to the water, independent of camera motion.
		vec2 site=ocean*1.17;
		float seed=fract(52.982*fract(dot(floor(site),vec2(0.06711,0.00584))));
		vec2 at=fract(site)-0.5+(vec2(seed,fract(seed*37.))-0.5)*0.28;
		float phase=fract(TIME*1.54+seed);
		float ring=1.-smoothstep(0.,0.035+aa,abs(length(at)-0.34*phase));
		slope+=at*(0.68*ring*detail*(1.-phase)*u_wetness);
	}
	vec3 normal = normalize(vec3(slope.x, 1.0, slope.y));
	NORMAL = (VIEW_MATRIX * vec4(normal, 0.0)).xyz * (FRONT_FACING ? 1.0 : -1.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	if(city_terrain && !river && abs(ocean.x-1200.)<60. && abs(ocean.y)<840.) discard;
	float width=25.+18.*(1.-smoothstep(70.,126.,abs(ocean.y-120.)));
	float bank=width-abs(ocean.x-1200.-15.*sin(ocean.y*0.01308997));
	float deep=river?smoothstep(0.,10.,bank):0.68+0.14*swell;
	// Continue the river tint across both ends of the city mesh.
	if (!river && city_terrain) {
		float mouth=(1.-smoothstep(840.,922.,abs(ocean.y)))*(1.-smoothstep(28.,60.,abs(ocean.x-1200.)));
		deep=mix(deep,smoothstep(0.,10.,bank),mouth);
	}
	vec3 tint=mix(vec3(0.038,0.29,0.28),vec3(0.009,0.094,0.176),deep);
	float foam=river?1.-smoothstep(0.1,1.7,abs(bank-2.+ripple.x*0.32)):0.;
	ALBEDO = mix(tint,vec3(0.03,0.105,0.2),rim)+0.23*foam;
	ALBEDO += vec3(0.04,0.13,0.14)*dot(lip,lip);
	// Tinted Fresnel on clear tiles, with broader highlights in rain.
	ROUGHNESS=clamp(0.24+gust*0.16+(1.-detail)*0.11+(1.-u_abs_gloss)*0.12,0.1,0.8);
	CLEARCOAT=0.26*u_abs_gloss;
	CLEARCOAT_ROUGHNESS=0.21+gust*0.07;
	SPECULAR=0.43;
	float elevation=(mat3(INV_VIEW_MATRIX)*reflect(-VIEW,NORMAL)).y;
	ALBEDO+=reflected_band(elevation)*(0.035+0.31*rim);
	ALPHA=(0.79+0.18*rim)*(1.0-smoothstep(840.0,1480.0,length(VERTEX)));
}
