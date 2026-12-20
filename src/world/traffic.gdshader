shader_type spatial;
uniform float night = 0.0;
varying float bar;
varying float brake;
void vertex() {
	brake = VERTEX.z > 1.4 && COLOR.r > COLOR.b && COLOR.a < 0.1 ? INSTANCE_CUSTOM.r : 0.0;
	bar = VERTEX.y > 2.45 && VERTEX.y < 2.8 && COLOR.a < 0.1 ? 1.0 : 0.0;
}
void fragment() {
	ALBEDO = COLOR.rgb;
	ROUGHNESS = 0.31;
	float pulse = step(0.0,sin(TIME*19.0)*(COLOR.r-COLOR.b));
	EMISSION = COLOR.rgb * (1.0-COLOR.a) * mix(0.52+night*2.8,0.15+pulse*4.0,bar);
	EMISSION += vec3(3.0,0.05,0.02)*brake;
}
