shader_type spatial;
render_mode unshaded;
uniform sampler2D art : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
global uniform float u_window_glow;
uniform bool ticker=false;
uniform sampler2D second : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float offset_seconds=0.;
void fragment() {
	vec2 uv=UV;
	if(ticker){
		uv.x=UV.x*0.23+TIME*0.022;
	} else {
		// Hop the pictogram while the lettering stays perfectly still.
		vec2 local=(uv-vec2(0.245,0.462))*vec2(1.84,1.);
		float mask=1.-smoothstep(0.37,0.413,length(local));
		uv.y+=mask*0.018*sin(TIME*3.+offset_seconds);
	}
	vec3 ink=texture(art,uv).rgb;
	if(ticker){
		vec2 dot_grid=uv*vec2(textureSize(art,0))*0.5;
		float aa=1.0-smoothstep(0.1,0.5,fwidth(dot_grid.x));
		ink*=mix(1.0,1.0-smoothstep(0.39,0.54,length(fract(dot_grid)-0.5)),aa);
	}
	if(!ticker){
		float row=floor(UV.y*10.);
		float phase=mod(TIME+offset_seconds,16.);
		float delay=row*0.045+UV.x*0.34;
		float wipe=smoothstep(0.,0.07,phase-delay)-smoothstep(8.,8.07,phase-delay);
		ink=mix(ink,texture(second,uv).rgb,wipe);
	}
	ALBEDO=ink*(0.68+u_window_glow*(ticker?1.12:0.36));
}
