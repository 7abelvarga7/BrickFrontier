shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never;
uniform vec3 tint : source_color = vec3(0.12, 0.92, 1.0);
uniform vec3 dims;
varying vec3 p;

void vertex() {
	p = VERTEX / dims - 0.5;
}

void fragment() {
	vec3 edge = smoothstep(vec3(0.458), vec3(0.49), abs(p));
	float outline = clamp(edge.x + edge.y + edge.z - 1.0, 0.0, 1.0);
	ALBEDO = mix(tint, vec3(1.0), outline * 0.65);
	ALPHA = 0.18 + 0.76 * outline;
}
