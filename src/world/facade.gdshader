shader_type spatial;
render_mode world_vertex_coords;
uniform float night : hint_range(0.0,1.0) = 0.0;
varying vec3 world_pos;
varying vec3 wall;
void vertex() {
	world_pos = VERTEX;
	wall = abs(normalize(NORMAL));
}
void fragment() {
	vec2 uv = vec2(wall.x > wall.z ? world_pos.z : world_pos.x, world_pos.y) / vec2(2.6,3.6);
	vec2 edge = abs(fract(uv) - vec2(0.5));
	vec2 aa = max(fwidth(uv)*0.45,vec2(0.001));
	vec2 panes = 1.0 - smoothstep(vec2(0.36,0.31)-aa,vec2(0.36,0.31)+aa,edge);
	float glass = panes.x * panes.y * (1.0 - wall.y);
	vec2 cell = floor(uv);
	float occupied = step(0.51, fract(52.982 * fract(dot(cell,vec2(0.06711,0.00584)))));
	ALBEDO = mix(COLOR.rgb, vec3(0.065,0.14,0.21),glass);
	ROUGHNESS = 0.68 - glass * 0.37;
	EMISSION = vec3(1.05,0.68,0.34) * night * glass * occupied;
}
