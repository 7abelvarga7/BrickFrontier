shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float gloss : hint_range(0, 1) = 0.26;
void fragment() {
	float rim = pow(1.0-clamp(dot(normalize(NORMAL), VIEW),0.0,1.0),4.0);
	ALBEDO = COLOR.rgb + vec3(0.026*rim);
	SPECULAR = 0.43;
	ROUGHNESS = gloss;
	CLEARCOAT = 0.21;
	CLEARCOAT_ROUGHNESS = 0.24;
	EMISSION = COLOR.rgb * (1.0 - COLOR.a) * 1.63;
}
