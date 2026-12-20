shader_type spatial;
#include "res://src/shaders/weather.gdshaderinc"
#include "res://assets/shaders/finish.gdshaderinc"
uniform float night = 0.0;
varying float fixture;
void vertex() {
	// Stable lamp-to-lamp variation, shared by every vertex of a lens.
	fixture = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.113,0.041,0.139)));
}
void fragment() {
	vec3 base = swatch(COLOR.rgb);
	ALBEDO = base;
	ROUGHNESS = weather_finish(0.20,0.0);
	SPECULAR = 0.52;
	float power = mix(0.88,1.14,fixture) * max(night,u_night_glow);
	EMISSION = base * (0.08 + 1.65 * power) * u_window_glow;
}
