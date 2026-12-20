shader_type spatial;
render_mode depth_draw_opaque, specular_schlick_ggx;

// Framed catalog windows have a 0.1 m pane, inset between thicker mullions.
uniform bool framed = false;
varying float frame;
void vertex() {
	frame = framed && abs(VERTEX.z) > 0.051 ? 1.0 : 0.0;
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(mix(vec3(0.17,0.32,0.43), COLOR.rgb, 0.42), COLOR.rgb, frame);
	ROUGHNESS = mix(0.095, 0.28, frame);
	SPECULAR = mix(0.82, 0.43, frame);
	ALPHA = mix(0.22 + 0.33 * rim, 1.0, frame);
}
