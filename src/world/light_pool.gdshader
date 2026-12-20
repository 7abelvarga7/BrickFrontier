shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;
uniform float night : hint_range(0.0, 1.0) = 0.0;
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	float pool = max(0.0, 1.0 - dot(p,p));
	ALBEDO = vec3(0.49,0.28,0.098);
	ALPHA = night * pool * pool * pool;
}
