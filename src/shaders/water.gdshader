shader_type spatial;
render_mode cull_disabled, depth_prepass_alpha;
varying vec2 ocean;
void vertex(){
	ocean = (MODEL_MATRIX * vec4(VERTEX,1.0)).xz;
	VERTEX.y += 0.07*sin(ocean.x*0.4+TIME)*cos(ocean.y*0.5-TIME);
}
void fragment(){
	NORMAL = normalize(NORMAL + vec3(sin(ocean.x*1.25+TIME),0.0,cos(ocean.y*0.63-TIME))*0.053);
	ALBEDO = vec3(0.008,0.32,0.6);
	METALLIC = 0.31;
	ROUGHNESS = 0.115;
	ALPHA = 0.78;
}
