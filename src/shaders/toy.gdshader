shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float lamps = 1.0;
void fragment() {
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = COLOR.rgb + rim * 0.05;
	ROUGHNESS = 0.255;
	CLEARCOAT = 0.24;
	CLEARCOAT_ROUGHNESS = 0.23;
	SPECULAR = 0.5;
	EMISSION = COLOR.rgb * (1.0 - COLOR.a) * 2.6 * lamps;
}
