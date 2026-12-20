shader_type spatial;
#include "res://src/shaders/weather.gdshaderinc"
uniform float night = 0.0;
varying float bar;
varying float brake;
void vertex() {
	brake = VERTEX.z > 1.4 && COLOR.r > COLOR.b && COLOR.a < 0.1 ? INSTANCE_CUSTOM.r : 0.0;
	bar = VERTEX.y > 2.45 && VERTEX.y < 2.8 && COLOR.a < 0.1 ? 1.0 : 0.0;
}
void fragment() {
	float up = (mat3(INV_VIEW_MATRIX)*NORMAL).y;
	ALBEDO = weather_color(COLOR.rgb,up);
	ROUGHNESS = weather_finish(0.28,up);
	CLEARCOAT = 0.24*u_abs_gloss;
	CLEARCOAT_ROUGHNESS = 0.21;
	float pulse = step(0.0,sin(TIME*19.0)*(COLOR.r-COLOR.b));
	EMISSION = COLOR.rgb * (1.0-COLOR.a) * mix(0.52+max(night,u_night_glow)*2.8,0.15+pulse*4.0,bar);
	EMISSION += vec3(3.0,0.05,0.02)*brake;
}
