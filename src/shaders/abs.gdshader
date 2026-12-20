shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "res://src/shaders/weather.gdshaderinc"

uniform bool city_terrain = false;
uniform bool stud_mesh = false;
uniform float view_distance = 192.0;
uniform vec2 stud_range = vec2(12.0, 20.0);
uniform float brick_height = 1.2;

varying vec3 grid;
varying vec3 face;
varying vec3 to_eye;
varying float foot;

void vertex() {
	face = NORMAL;
	foot = 0.0;
	if (stud_mesh) {
		float d = distance(CAMERA_POSITION_WORLD, MODEL_MATRIX[3].xyz);
		float weight = 1.0 - smoothstep(stud_range.x, stud_range.y, d);
		foot = weight * (1.0 - smoothstep(0.0, 0.18, VERTEX.y));
		VERTEX.y *= weight;
		// Collapse the last fraction entirely to avoid a coplanar cap.
		VERTEX.xz *= smoothstep(0.0, 0.08, weight);
	}
	vec3 world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	grid = world / vec3(1.0, brick_height, 1.0);
	to_eye = CAMERA_POSITION_WORLD - world;
}

void fragment() {
	float d = length(to_eye);
	vec3 n = normalize(face);
	float occlusion = 1.0 - 0.23 * foot;
	// Assign each face and all four caps to the same molded brick.
	vec3 pitch = vec3(2.0, 1.0, 2.0);
	vec3 inside = stud_mesh ? grid - vec3(0.0, 0.25, 0.0) : grid - face * 0.001;
	vec3 key = floor(inside / pitch);
	float batch = fract(dot(key, vec3(0.413, 0.693, 0.317)));
	vec3 tint = COLOR.rgb * (0.952 + 0.096 * batch);
	float polish = 0.238 + 0.042 * batch;
	if (!stud_mesh) {
		vec3 cell = fract(grid / pitch) - 0.5;
		vec3 edge = (0.5 - abs(cell)) * pitch + abs(face);
		float seam = min(edge.x, min(edge.y, edge.z));
		// Filter narrow seams separately from studs so the two-stud
		// footprint remains legible even when the caps are subpixel.
		float aa = max(length(dFdx(grid)), length(dFdy(grid)));
		float detail = 1.0 - smoothstep(0.07, 0.39, aa);
		float width = min(aa, 0.18);
		float groove = 1.0 - smoothstep(0.005, 0.025 + width * 0.65, seam);
		vec3 bevel = (1.0 - smoothstep(vec3(0.0), vec3(0.056 + width * 0.3), edge)) * sign(cell);
		n = normalize(n + bevel * (0.78 * detail * u_stud_detail));
		occlusion -= 0.46 * groove * detail * u_stud_detail;
		polish += 0.13 * groove * detail;
		if (face.y > 0.5 && !(city_terrain && grid.x >= 48.0 && grid.x < 1872.0 && abs(grid.z) < 852.0)) {
			float mapped = smoothstep(stud_range.x, stud_range.y, d);
			vec2 uv = fract(grid.xz) - 0.5;
			float r = length(uv);
			float band = 1.0 - smoothstep(0.018, 0.055 + width, abs(r - 0.28));
			float ring = 1.0 - smoothstep(0.0, 0.085 + width, abs(r - 0.31));
			float fade = 1.0 - smoothstep(0.11, 0.28, aa);
			n.xz += uv / max(r, 0.001) * band * mapped * fade * 1.35 * u_stud_detail;
			n = normalize(n);
			occlusion *= 1.0 - ring * 0.42 * fade * u_stud_detail;
			polish += 0.042 * smoothstep(0.26, 0.31, r) * fade;
		} else if (abs(face.y) < 0.5) {
			if(city_terrain && grid.x>=48. && grid.x<1872. && abs(grid.z)<852.){
				vec2 masonry=vec2(abs(face.x)>0.5?grid.z:grid.x,grid.y);
				masonry.x=(masonry.x+mod(floor(masonry.y),2.))/2.;
				vec2 joint=abs(fract(masonry+0.5)-0.5);
				float grout=smoothstep(0.0,0.035,min(joint.x,joint.y));
				tint=mix(vec3(0.19,0.125,0.085),vec3(0.56,0.365,0.205),grout*(0.78+0.12*sin(floor(grid.y)*1.61)));
			}
			occlusion *= 0.82 + 0.18 * smoothstep(0.0, 0.38, cell.y + 0.5);
		}
	}
	// Both page and instance transforms are translations.
	NORMAL = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz);
	float rim = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 4.0);
	ALBEDO = tint * mix(0.24, 1.0, occlusion) + 0.035 * rim;
	BACKLIGHT = tint * vec3(0.09, 0.045, 0.03);
	AO = clamp(occlusion,0.0,1.0);
	ALBEDO = weather_color(ALBEDO,face.y);
	ROUGHNESS = weather_finish(polish,face.y);
	SPECULAR = 0.45 + 0.28*u_wetness;
	CLEARCOAT = 0.24*u_abs_gloss;
	CLEARCOAT_ROUGHNESS = 0.24;
}
