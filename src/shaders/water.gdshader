shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
varying vec2 ocean;
uniform float wind : hint_range(0.0, 1.0) = 0.0;

void vertex() {
	ocean = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
	VERTEX.y += (0.075 + wind * 0.06) * sin(ocean.x * 0.31 + TIME) * cos(ocean.y * 0.36 - TIME);
}

void fragment() {
	// Translucent 4x4 tiles. Fade their rounded lips before they alias.
	vec2 cell = fract(ocean * 0.25) - 0.5;
	vec2 edge = 2.0 - abs(cell) * 4.0;
	vec2 footprint = fwidth(ocean);
	float aa = max(footprint.x, footprint.y);
	float detail = 1.0 - smoothstep(0.05, 0.26, aa);
	vec2 lip = sign(cell) * (1.0 - smoothstep(vec2(0.0), vec2(0.055 + aa), edge)) * detail;
	vec2 ripple = vec2(sin(ocean.x * 1.25 + TIME), cos(ocean.y * 0.63 - TIME));
	vec2 slope = ripple * (0.032 + wind * 0.034) + lip * 0.21;
	vec3 normal = normalize(vec3(slope.x, 1.0, slope.y));
	NORMAL = (VIEW_MATRIX * vec4(normal, 0.0)).xyz * (FRONT_FACING ? 1.0 : -1.0);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 3.0);
	ALBEDO = mix(vec3(0.006, 0.49, 0.55), vec3(0.008, 0.19, 0.53), rim);
	ALBEDO += vec3(0.06, 0.21, 0.23) * dot(lip, lip);
	ROUGHNESS = 0.15 + wind * 0.12;
	SPECULAR = 0.48;
	ALPHA = 0.66 + 0.28 * rim;
}
