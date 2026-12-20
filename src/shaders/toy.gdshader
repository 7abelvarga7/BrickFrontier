shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform float lamps = 1.0;
#include "res://src/shaders/weather.gdshaderinc"
void fragment() {
	float up=(mat3(INV_VIEW_MATRIX)*NORMAL).y;
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = COLOR.rgb + rim * 0.05;
	ALBEDO = weather_color(ALBEDO,up);
	ROUGHNESS = weather_finish(0.255,up);
	CLEARCOAT = u_abs_gloss*0.24;
	CLEARCOAT_ROUGHNESS = 0.23;
	SPECULAR = 0.5;
	EMISSION = COLOR.rgb * (1.0 - COLOR.a) * 2.6 * lamps;
}
