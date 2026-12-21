shader_type spatial;
#include "res://src/shaders/weather.gdshaderinc"
uniform float night = 0.0;
varying float bar;
varying float brake;
varying float indicator;
void vertex() {
	// UV stores the driver door hinge. Other traffic meshes use zero travel.
	if (INSTANCE_CUSTOM.a > 0.0 && UV.x > 0.9) {
		float angle = INSTANCE_CUSTOM.a * 1.14;
		float c = cos(angle), s = sin(angle);
		mat2 hinge = mat2(vec2(c,-s),vec2(s,c));
		VERTEX.xz = UV + hinge*(VERTEX.xz-UV);
		NORMAL.xz = hinge*NORMAL.xz;
	}
	brake = VERTEX.z > 1.4 && COLOR.r > COLOR.b && COLOR.a < 0.1 ? INSTANCE_CUSTOM.r : 0.0;
	indicator = VERTEX.x * INSTANCE_CUSTOM.g > 0.63 && abs(VERTEX.z) > 1.4 && VERTEX.y < 1.6 && COLOR.a < 0.1
		? step(0.5,fract(TIME*1.45+INSTANCE_CUSTOM.b)) : 0.0;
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
	EMISSION = mix(EMISSION,vec3(4.0,1.3,0.015),indicator);
}
