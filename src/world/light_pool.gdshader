shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
#include "res://src/shaders/weather.gdshaderinc"
uniform float night : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float pool = max(0.0, 1.0 - dot(p,p));
	ALBEDO = vec3(0.49,0.28,0.098);
	ALPHA = max(night,u_night_glow) * (1.0 + 0.30*u_wetness) * pool * pool * pool;
}
