shader_type spatial;
render_mode world_vertex_coords;
uniform float night : hint_range(0.0,1.0) = 0.0;
#include "res://assets/shaders/finish.gdshaderinc"
uniform sampler2D room_map : repeat_enable, filter_linear_mipmap;
uniform sampler2D facade_map : repeat_enable, filter_linear_mipmap;
varying vec3 world_pos;
varying vec3 wall;
void vertex() {
	world_pos = VERTEX;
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
	float occupied=step(0.50,slot);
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
	float decor=textureGrad(room_map,(tile+room)*0.5,gradx,grady).r;
	float far_mix=smoothstep(75.,215.,length(eye));
	glass=mix(glass,shell.r*(1.-wall.y),far_mix);
	glass*=COLOR.a;
	float room_light=mix(decor,shell.g,far_mix);
	vec3 bulb=slot>0.88?vec3(0.55,0.84,1.16):(slot>0.71?vec3(1.47,0.98,0.52):vec3(1.3,0.68,0.25));
	ALBEDO = mix(swatch(COLOR.rgb), vec3(0.024,0.079,0.14)*(0.6+0.6*room_light),glass);
	ROUGHNESS = 0.30 - glass * 0.07;
	EMISSION = bulb * smoothstep(0.04,0.93,night) * glass * occupied * room_light;
}
