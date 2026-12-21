shader_type spatial;
render_mode world_vertex_coords;
#include "res://src/shaders/weather.gdshaderinc"
uniform float night : hint_range(0.0,1.0) = 0.0;
#include "res://assets/shaders/finish.gdshaderinc"
uniform sampler2D room_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D facade_map : repeat_enable, filter_linear_mipmap;
varying vec3 world_pos;
varying vec3 wall;
varying float up;
void vertex() {
	world_pos = VERTEX;
	up = NORMAL.y;
	wall = abs(normalize(NORMAL));
}
void fragment() {
	vec2 uv = vec2(wall.x > wall.z ? world_pos.z : world_pos.x, world_pos.y) / vec2(2.6,3.6);
	vec2 edge = abs(fract(uv) - vec2(0.5));
	vec2 aa = max(fwidth(uv)*0.45,vec2(0.001));
	vec2 panes = 1.0 - smoothstep(vec2(0.36,0.31)-aa,vec2(0.36,0.31)+aa,edge);
	float glass = panes.x * panes.y * (1.0 - wall.y);
	vec2 cell = floor(uv);
	float face = floor((wall.x > wall.z ? world_pos.x : world_pos.z)*0.5);
	float slot=fract(52.982*fract(dot(cell,vec2(0.06711,0.00584))+face*0.017));
	float occupied=step(0.46,slot);
	// Stabilize subpixel lamps with mean occupancy instead of point flashes.
	float distant=smoothstep(0.09,0.37,max(aa.x,aa.y));
	occupied=mix(occupied,0.54,distant);
	vec2 tile=vec2(mod(floor(slot*4.),2.),floor(slot*2.));
	vec2 local=fract(uv);
	vec2 gradx=dFdx(uv)*0.5;
	vec2 grady=dFdy(uv)*0.5;
	vec2 atlas=(tile+local)*0.5;
	vec3 shell=textureGrad(facade_map,atlas,gradx,grady).rgb;
	vec3 eye=CAMERA_POSITION_WORLD-world_pos;
	vec3 ray=normalize(eye);
	vec2 view_dir=vec2(wall.x>wall.z?ray.z:ray.x,ray.y);
	vec2 room=clamp(local-view_dir*0.21,vec2(0.025),vec2(0.975));
	vec3 decor=textureGrad(room_map,(tile+room)*0.5,gradx,grady).rgb;
	float far_mix=smoothstep(75.,215.,length(eye));
	glass=mix(glass,shell.r*(1.-wall.y),far_mix);
	glass*=COLOR.a;
	float room_light=mix(decor.r,shell.g,far_mix);
	float lamp=decor.g*(1.-far_mix);
	float silhouette=decor.b*(1.-far_mix);
	vec3 bulb=slot>0.88?vec3(0.55,0.84,1.16):(slot>0.71?vec3(1.47,0.98,0.52):vec3(1.3,0.68,0.25));
	ALBEDO = mix(swatch(COLOR.rgb), vec3(0.024,0.079,0.14)*(0.6+0.6*room_light),glass);
	float noon = max(0.0,cos((u_time_of_day-0.5)*6.283185));
	float rim = pow(1.0-clamp(dot(NORMAL,VIEW),0.0,1.0),3.0);
	float daylight = (1.0-u_night_glow)*(0.65+0.35*noon);
	ALBEDO = weather_color(ALBEDO + glass * daylight * vec3(0.08,0.21,0.32)*(0.65+rim),up);
	// Thin mullions, floor lintels and warm/cool interior glass, using
	// the same filtered volume as the parallax atlas.
	float jamb=1.0-smoothstep(0.009,0.018+aa.x,edge.x);
	float lintel=1.0-smoothstep(0.013,0.022+aa.y,abs(edge.y-0.21));
	float frame=max(jamb,lintel*0.55)*(1.0-smoothstep(0.01,0.075,max(aa.x,aa.y)));
	float film=glass*(1.0-0.81*frame);
	vec3 sky_reflection=reflected_band(-ray.y)*smoothstep(-0.35,0.65,-ray.y);
	ALBEDO += film*daylight*sky_reflection*(0.17+rim*0.43);
	ALBEDO *= 1.0-glass*(0.30*frame+0.19*silhouette);
	bulb=mix(bulb,vec3(1.23,0.84,0.58),distant);
	SPECULAR = 0.36 + film*0.42;
	ROUGHNESS = weather_finish(0.30 - film * (0.17-0.10*distant),up);
	// Tenants switch on in staggered groups at dusk. Keep distant panels stable.
	float onset=mix(0.07+0.42*slot,0.28,distant);
	float dusk=smoothstep(onset,onset+0.41,max(night,u_night_glow));
	EMISSION=bulb*dusk*film*occupied*(room_light+1.25*lamp)*u_window_glow;
}
