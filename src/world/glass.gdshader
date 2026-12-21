shader_type spatial;
render_mode depth_draw_opaque, specular_schlick_ggx;
#include "res://src/shaders/weather.gdshaderinc"

// Framed catalog windows have a 0.1 m pane, inset between thicker mullions.
uniform bool framed = false;
varying float frame;
varying float up;
void vertex() {
	up = normalize(MODEL_NORMAL_MATRIX*NORMAL).y;
	frame = framed && abs(VERTEX.z) > 0.051 ? 1.0 : 0.0;
}
void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(mix(vec3(0.17,0.32,0.43), COLOR.rgb, 0.42), COLOR.rgb, frame);
	ALBEDO = weather_color(ALBEDO + rim * vec3(0.15,0.27,0.38)*(1.0-u_night_glow),up);
	ROUGHNESS = weather_finish(mix(0.095, 0.28, frame),up);
	SPECULAR = mix(0.82, 0.43, frame);
	vec3 reflection=mat3(INV_VIEW_MATRIX)*reflect(-VIEW,normalize(NORMAL));
	float horizon=1.0-smoothstep(0.0,0.22,abs(reflection.y));
	vec3 glaze=reflected_band(reflection.y)+vec3(0.53,0.27,0.09)*u_night_glow;
	EMISSION=glaze*(1.0-frame)*horizon*(0.075+0.09*rim);
	ALPHA = mix(0.26 + 0.33 * rim, 1.0, frame);
}
