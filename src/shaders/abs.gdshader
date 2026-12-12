shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

uniform bool stud_mesh = false;
uniform float view_distance = 192.0;
uniform vec2 stud_range = vec2(12.0, 20.0);
uniform float brick_height = 1.2;

varying vec3 grid;
varying vec3 face;
varying vec3 to_eye;

void vertex() {
	face = NORMAL;
	if (stud_mesh) {
		float d = distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz);
		float weight = 1.0 - smoothstep(stud_range.x, stud_range.y, d);
		VERTEX.y *= weight;
		// Collapse the last fraction entirely to avoid a coplanar cap.
		VERTEX.xz *= smoothstep(0.0, 0.08, weight);
	}
	grid = VERTEX / vec3(1.0, brick_height, 1.0);
	to_eye = CAMERA_POSITION_WORLD - (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = length(to_eye);
	vec3 n = normalize(face);
	float occlusion = 1.0;
	vec3 tint = COLOR.rgb;
	// A little variation in polish, without a noise texture or extra pass.
	float grain = fract(52.982 * fract(dot(FRAGCOORD.xy, vec2(0.06711, 0.00584))));
	float polish = 0.172 + 0.014 * grain;
	if (!stud_mesh) {
		vec3 cell = fract(grid / vec3(4.0, 1.0, 4.0)) - 0.5;
		vec3 edge = (0.5 - abs(cell)) * vec3(4.0, 1.0, 4.0) + abs(face);
		float seam = min(edge.x, min(edge.y, edge.z));
		float aa = clamp(max(length(dFdx(grid)), length(dFdy(grid))), 0.001, 0.22);
		float detail = 1.0 - smoothstep(0.055, 0.21, aa);
		vec3 bevel = (1.0 - smoothstep(vec3(0.0), vec3(0.043 + aa * 0.4), edge)) * sign(cell);
		n = normalize(n + bevel * (0.62 * detail));
		occlusion -= 0.36 * (1.0 - smoothstep(0.002, 0.022 + aa, seam)) * detail;
		if (face.y > 0.5) {
			// Analytic normal and contact ring take over as real studs flatten.
			float mapped = smoothstep(stud_range.x, stud_range.y, d);
			vec2 uv = fract(grid.xz) - 0.5;
			float r = length(uv);
			float band = 1.0 - smoothstep(0.018, 0.055 + aa, abs(r - 0.28));
			float ring = 1.0 - smoothstep(0.0, 0.065 + aa, abs(r - 0.309));
			float fade = 1.0 - smoothstep(0.11, 0.22, aa);
			n.xz += uv / max(r, 0.001) * band * mapped * fade * 1.35;
			n = normalize(n);
			occlusion -= ring * 0.29 * fade;
			polish += 0.035 * smoothstep(0.26, 0.31, r);
		} else {
			occlusion *= 0.82 + 0.18 * smoothstep(0.0, 0.38, cell.y + 0.5);
		}
	}
	// Both page and instance transforms are translations.
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float rim = pow(1.0 - max(0.0,dot(NORMAL, VIEW)), 4.0);
	ALBEDO = tint * mix(0.24, 1.0, occlusion) + 0.035 * rim;
	BACKLIGHT = tint * vec3(0.09, 0.045, 0.03);
	AO = occlusion;
	ALBEDO = mix(ALBEDO, vec3(0.48,0.72,0.91), smoothstep(view_distance*0.8,view_distance,d)*0.19);
	ROUGHNESS = polish;
	SPECULAR = 0.52;
	CLEARCOAT = 0.24;
	CLEARCOAT_ROUGHNESS = 0.18;
}
