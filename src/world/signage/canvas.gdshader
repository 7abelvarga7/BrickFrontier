shader_type spatial;
render_mode unshaded;
uniform sampler2D art : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
global uniform float u_window_glow;
uniform bool ticker=false;
void fragment() {
	vec2 uv=UV;
	if(ticker){
		uv.x=UV.x*0.43+TIME*0.042;
	}
	vec3 ink=texture(art,uv).rgb;
	if(ticker){
		vec2 dot_grid=uv*vec2(textureSize(art,0))*0.5;
		float aa=1.0-smoothstep(0.1,0.5,fwidth(dot_grid.x));
		ink*=mix(1.0,1.0-smoothstep(0.39,0.54,length(fract(dot_grid)-0.5)),aa);
	}
	ALBEDO=ink*(0.68+u_window_glow*(ticker?1.12:0.36));
}
